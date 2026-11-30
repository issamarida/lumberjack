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
// Binary frames carry game packets, each one [u8 channel][u8 mode][u32 length]
// [payload], little-endian. The host puts [i32 target] in front of every packet:
// 0 is everyone, N is friend N and -N is everyone but friend N. A friend's
// packets always go to the host, who gets them with [i32 sender] in front of
// the whole frame.

import { DurableObject } from "cloudflare:workers";

const CODE = /^[A-Z]{5}$/;
const MAX_SOCKETS = 8;
const MAX_FRAME = 1 << 20;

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
		if (request.headers.get("Upgrade") !== "websocket") {
			return new Response("This address takes WebSockets only\n", { status: 426 });
		}
		const room = env.ROOMS.get(env.ROOMS.idFromName(parts[1]));
		return room.fetch(request);
	},
};

export class Room extends DurableObject {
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
		if (role === "join") {
			this.tell(host, { t: "join", id });
		}
		return new Response(null, { status: 101, webSocket: client });
	}

	async webSocketMessage(ws, message) {
		const me = this.info(ws);
		if (me.id <= 0) return;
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
		if (data.byteLength > MAX_FRAME) return;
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
	gone(ws) {
		const me = this.info(ws);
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
