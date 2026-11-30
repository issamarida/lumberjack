# Room server

This is the small server that runs Chop Chop Home's online rooms. It is a Cloudflare Worker
with one Durable Object per room.

## How it works

1. The host opens a room. The game picks a five-letter code and connects to
   `wss://…/room/CODE?role=host` over a WebSocket.
2. A friend types the code. Their game connects to the same room with `role=join`.
3. The room passes game packets between the host and each friend. It reads only the
   address on each packet. It never reads the game data.
4. When the host leaves, the room tells every friend and closes.

Everything goes over normal HTTPS ports. Routers and firewalls let it through, so nobody
opens a port. The browser build can use it too.

The game side is [`scripts/net/relay_peer.gd`](../scripts/net/relay_peer.gd). It sends
packets in batches 30 times a second to keep the message count low.

## Safety

The server protects your account and your players:

- **No surprise bills.** On Cloudflare's free plan, nothing costs money. If someone floods
  the server, requests fail until the daily limit resets. Then the game opens Wi-Fi rooms
  until the server works again. Before you move to a paid plan, set up a spending alert in
  the Cloudflare dashboard.
- **Connection limit.** One IP address (or one IPv6 /64 block) can connect 20 times a
  minute. More tries get "429 Too many tries". This also stops anyone from guessing room
  codes. There are 24^5 codes, about 8 million.
- **Message limit.** Each player can send 100 frames and 1 MB a second, plus a short burst.
  A player who sends more is disconnected. A frame is 256 KB at most.
- **Room size.** A room takes 8 connections at most. The game itself lets in 4 players.
- **Room life.** A room closes 12 hours after it opens.
- **No fake senders.** The server stamps who sent each packet. Only the host can remove a
  player.
- **Hidden addresses.** Players see Cloudflare's address only. Their home IPs stay hidden.
- **Nothing open at home.** When the server works, the host's computer opens no ports. If
  the server can't be reached, the game opens a Wi-Fi room on port 7777. It does not ask
  the router to open that port to the internet.

Cloudflare blocks big network floods before they reach the Worker. On a `workers.dev`
address you can't add your own firewall rules. A very large flood can still use up the
free daily limit for that day. To block that too, move the Worker to your own domain and
add a WAF rate limiting rule there.

The game checks every message again on its side (`Net._admit` in
`scripts/autoload/net.gd`). Bad messages are dropped, and a player who keeps sending them is
removed.

## Cost

Cloudflare's free plan covers it for a group of friends. The free plan has a daily limit on
Durable Object requests. A busy room with two players uses roughly 10,000 requests an hour.
A room with four players uses about twice that. Check Cloudflare's pricing page for the
current limits.

If the day's limit runs out, new rooms can't open until the limit resets. The game then
opens rooms on the host's computer for friends on the same Wi-Fi. The Workers Paid plan
raises the limit if you need more.

## Run your own

You need Node.js and a free Cloudflare account.

```
cd relay
npm install
npx wrangler login
npx wrangler deploy
```

`wrangler deploy` prints the address, for example
`https://chop-chop-home-relay.your-name.workers.dev`. Put it in `RELAY_URL` in
[`scripts/autoload/net.gd`](../scripts/autoload/net.gd), with `wss://` in front in place
of `https://`.

## Test on your computer

```
cd relay
npx wrangler dev --port 8787
```

Then start the game with `HB_RELAY=ws://127.0.0.1:8787`. `HB_RELAY=off` turns the room
server off, so rooms open on your computer only.
