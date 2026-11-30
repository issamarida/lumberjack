// The room server for Chop Chop Home.
//
// A room is a Durable Object named after its code (five letters). The host
// opens it, friends join it, and the room passes game messages between them
// over WebSockets. It never reads the game messages. It only reads who each
// one is for.
//
//   GET /room/ABCDE?role=host&id=1        the host opens room ABCDE
//   GET /room/ABCDE?role=join&id=123456   a friend joins it with peer id 123456
//
// Text frames are small JSON notes:
//   to everyone:  {"t":"ready"}  you are in
//                 {"t":"error","why":"taken"|"no_room"|"full"|"id_taken"|"bad"}
//   to the host:  {"t":"join","id":N}  {"t":"leave","id":N}
//   to friends:   {"t":"closed"}  the host left, so the room is gone
//   from the host: {"t":"kick","id":N}
//
// Safety. On Cloudflare's free plan nothing here can cost money: past the
// daily limit, requests just fail until the limit resets. These limits keep
// one bad visitor from using up that limit or spoiling a room:
//   - each IP address (or IPv6 /64 block) may connect 20 times a minute,
//     which also makes guessing room codes hopeless (24^5 codes). Cloudflare's
//     rate limit binding (CONNECTS) turns big floods away cheaply but lets
//     bursts through, so a Gate object per address keeps the count exact.
//   - a room takes 8 sockets at most
//   - each socket may send 100 frames and 1 MB a second, with a short burst
//     on top; a socket past that is closed
//   - a frame is 256 KB at most
//   - a room closes 12 hours after it opens
//   - friends cannot pretend to be someone else: the room stamps who sent each
//     packet, and only the host may kick
// Cloudflare stops floods before they reach the Worker. Players only ever
// see Cloudflare's address, never each other's.
//
// Binary frames carry game packets, each one [u8 channel][u8 mode][u32 length]
// [payload], little-endian. The host puts [i32 target] in front of every packet:
// 0 is everyone, N is friend N and -N is everyone but friend N. A friend's
// packets always go to the host, who gets them with [i32 sender] in front of
// the whole frame.

import { DurableObject } from "cloudflare:workers";

const CODE = /^[A-Z]{5}$/;
const MAX_SOCKETS = 8;
const MAX_FRAME = 256 * 1024;
// Frames a second each socket may send, and how far it may run ahead.
const FRAME_RATE = 100;
const FRAME_BURST = 300;
// Bytes a second each socket may send, and how far it may run ahead.
const BYTE_RATE = 1024 * 1024;
const BYTE_BURST = 2 * 1024 * 1024;
// A room's whole life.
const ROOM_LIFE_MS = 12 * 60 * 60 * 1000;
// Connections one address may open in a minute.
const CONNECTS_PER_MINUTE = 20;

// Who is knocking: the IPv4 address, or the /64 block of an IPv6 one (one
// home gets a whole block, so single IPv6 addresses are cheap to change).
function address(ip) {
	if (!ip.includes(":")) return ip;
	return ip.split(":").slice(0, 4).join(":") + "::/64";
}

// Counts one address's connections over the last minute, exactly.
export class Gate extends DurableObject {
	constructor(ctx, env) {
		super(ctx, env);
		this.times = [];
	}

	async allow(limit) {
		const now = Date.now();
		this.times = this.times.filter((t) => now - t < 60000);
		if (this.times.length >= limit) return false;
		this.times.push(now);
		return true;
	}
}

export default {
	async fetch(request, env) {
		const url = new URL(request.url);
		const parts = url.pathname.split("/").filter(Boolean);
		if (parts.length === 0) {
			return new Response("Chop Chop Home room server\n");
		}
		if (parts.length !== 2 || parts[0] !== "room" || !CODE.test(parts[1])) {
			return new Response("Not found\n", { status: 404 });
		}
		if (request.method !== "GET" || request.headers.get("Upgrade") !== "websocket") {
			return new Response("This address takes WebSockets only\n", { status: 426 });
		}
		// One address may connect 20 times a minute.
		const who = address(request.headers.get("CF-Connecting-IP") || "unknown");
		const busy = () => new Response("Too many tries. Wait a minute.\n", { status: 429 });
		if (env.CONNECTS) {
			const { success } = await env.CONNECTS.limit({ key: who });
			if (!success) return busy();
		}
		if (!(await env.GATES.get(env.GATES.idFromName(who)).allow(CONNECTS_PER_MINUTE))) return busy();
		const room = env.ROOMS.get(env.ROOMS.idFromName(parts[1]));
		return room.fetch(request);
	},
};

export class Room extends DurableObject {
	constructor(ctx, env) {
		super(ctx, env);
		// Each socket's allowance: [frames left, bytes left, last refill time].
		// It lives in memory only, so it starts full again after the room sleeps.
		this.buckets = new Map();
	}

	async fetch(request) {
		const url = new URL(request.url);
		const role = url.searchParams.get("role");
		const id = Number(url.searchParams.get("id"));
		const pair = new WebSocketPair();
		const [client, server] = Object.values(pair);
		this.ctx.acceptWebSocket(server, [role === "host" ? "host" : "peer"]);

		const refuse = (why) => {
			server.serializeAttachment({ id: 0, role: "gone" });
			server.send(JSON.stringify({ t: "error", why }));
			server.close(4000, why);
			return new Response(null, { status: 101, webSocket: client });
		};
		const host = this.host(server);
		const others = this.ctx.getWebSockets().filter((w) => w !== server && this.info(w).id > 0);
		if (role === "host") {
			if (id !== 1) return refuse("bad");
			if (host) return refuse("taken");
		} else if (role === "join") {
			if (!Number.isInteger(id) || id < 2 || id > 0x7fffffff) return refuse("bad");
			if (!host) return refuse("no_room");
			if (others.length >= MAX_SOCKETS) return refuse("full");
			if (others.some((w) => this.info(w).id === id)) return refuse("id_taken");
		} else {
			return refuse("bad");
		}
		server.serializeAttachment({ id, role });
		server.send(JSON.stringify({ t: "ready" }));
		if (role === "host") {
			await this.ctx.storage.setAlarm(Date.now() + ROOM_LIFE_MS);
		}
		if (role === "join") {
			this.tell(host, { t: "join", id });
		}
		return new Response(null, { status: 101, webSocket: client });
	}

	async webSocketMessage(ws, message) {
		const me = this.info(ws);
		if (me.id <= 0) return;
		const size = typeof message === "string" ? message.length : message.byteLength;
		if (size > MAX_FRAME || !this.spend(ws, size)) {
			// Too much, too fast: that socket goes (a host takes the room with it).
			if (me.role === "host") this.gone(ws, me);
			else this.drop(ws, 4008, "too fast");
			return;
		}
		if (typeof message === "string") {
			if (me.role !== "host") return;
			let note;
			try {
				note = JSON.parse(message);
			} catch {
				return;
			}
			if (note && note.t === "kick") {
				const peer = this.peer(note.id);
				if (peer) this.drop(peer, 4001, "kicked");
			}
			return;
		}
		const data = new Uint8Array(message);
		if (me.role === "host") {
			this.fromHost(data);
		} else {
			const host = this.host();
			if (!host) return;
			const out = new Uint8Array(4 + data.byteLength);
			new DataView(out.buffer).setInt32(0, me.id, true);
			out.set(data, 4);
			host.send(out);
		}
	}

	async webSocketClose(ws) {
		this.gone(ws);
	}

	async webSocketError(ws) {
		this.gone(ws);
	}

	// The room's time is up: everyone goes.
	async alarm() {
		for (const w of this.ctx.getWebSockets()) {
			if (this.info(w).id > 0) {
				this.tell(w, { t: "error", why: "time" });
				w.serializeAttachment({ id: 0, role: "gone" });
				try {
					w.close(4003, "time");
				} catch {}
			}
		}
	}

	// Takes one frame of `size` bytes from this socket's allowance. False when
	// the socket has sent too much, too fast.
	spend(ws, size) {
		const now = Date.now();
		let b = this.buckets.get(ws);
		if (!b) {
			b = [FRAME_BURST, BYTE_BURST, now];
			this.buckets.set(ws, b);
		}
		const dt = (now - b[2]) / 1000;
		b[0] = Math.min(FRAME_BURST, b[0] + dt * FRAME_RATE) - 1;
		b[1] = Math.min(BYTE_BURST, b[1] + dt * BYTE_RATE) - size;
		b[2] = now;
		return b[0] >= 0 && b[1] >= 0;
	}

	// The host's frame, cut into packets and sorted by who each one is for.
	fromHost(data) {
		const view = new DataView(data.buffer, data.byteOffset, data.byteLength);
		const peers = this.ctx.getWebSockets("peer").filter((w) => this.info(w).id > 0);
		const outs = new Map(peers.map((w) => [w, []]));
		let at = 0;
		while (at + 10 <= data.byteLength) {
			const target = view.getInt32(at, true);
			const length = view.getUint32(at + 6, true);
			const end = at + 10 + length;
			if (end > data.byteLength) break;
			const packet = data.subarray(at + 4, end);
			for (const w of peers) {
				const id = this.info(w).id;
				if (target === 0 || target === id || (target < 0 && -target !== id)) outs.get(w).push(packet);
			}
			at = end;
		}
		for (const [w, packets] of outs) {
			if (packets.length === 0) continue;
			const size = packets.reduce((n, p) => n + p.byteLength, 0);
			const out = new Uint8Array(size);
			let o = 0;
			for (const p of packets) {
				out.set(p, o);
				o += p.byteLength;
			}
			try {
				w.send(out);
			} catch {}
		}
	}

	// Someone's line closed. A friend leaving is news for the host. The host
	// leaving ends the room for everyone.
	gone(ws, me = this.info(ws)) {
		this.buckets.delete(ws);
		if (me.id <= 0) return;
		ws.serializeAttachment({ id: 0, role: "gone" });
		try {
			ws.close(1000, "bye");
		} catch {}
		if (me.role === "host") {
			for (const w of this.ctx.getWebSockets("peer")) {
				if (this.info(w).id > 0) {
					this.tell(w, { t: "closed" });
					this.drop(w, 4002, "closed");
				}
			}
		} else {
			this.tell(this.host(), { t: "leave", id: me.id });
		}
	}

	drop(ws, code, reason) {
		const me = this.info(ws);
		this.buckets.delete(ws);
		ws.serializeAttachment({ id: 0, role: "gone" });
		try {
			ws.close(code, reason);
		} catch {}
		if (me.role === "peer" || me.role === "join") {
			this.tell(this.host(), { t: "leave", id: me.id });
		}
	}

	host(except) {
		return this.ctx.getWebSockets("host").find((w) => w !== except && this.info(w).id === 1);
	}

	peer(id) {
		return this.ctx.getWebSockets("peer").find((w) => this.info(w).id === id);
	}

	info(ws) {
		return ws.deserializeAttachment() || { id: -1, role: "" };
	}

	tell(ws, note) {
		if (!ws) return;
		try {
			ws.send(JSON.stringify(note));
		} catch {}
	}
}
