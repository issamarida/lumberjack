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
