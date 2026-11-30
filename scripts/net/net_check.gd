class_name NetCheck
extends Node
## The network check: a battery of real tests of the rooms framework (Net),
## run from inside the game. It opens a real room on the game's own port and
## fills it with real copies of the Net script, each under its own
## SceneMultiplayer, so they talk over real ENet sockets exactly as separate
## computers would. Then a second copy of the game, started headless, joins
## that room from its own process (NetProbe), which proves two programs talk.
##
## Three ways in:
## - Command line: `godot --headless --path . -- --net-check`, or an exported
##   game with `--headless -- --net-check`. Prints a report and quits with 0 if
##   every required check passed, 1 if any failed. The release script runs it
##   before a build is packaged.
## - NETWORK CHECK on the Join Room screen runs the same battery live.
## - A room checks itself as it opens (Net.room_check), with one probe knock.
##
## Required checks must pass. Warnings depend on the network the game runs on
## (no internet, a firewall dropping broadcasts, no router that speaks UPnP)
## and only come with a hint for the player. ROOM SERVER opens a real room on
## the room server and sends one packet through it.

signal changed
signal finished(ok: bool)

const NET := preload("res://scripts/autoload/net.gd")

const PASS := "pass"
const WARN := "warn"
const FAIL := "fail"
const WAIT := "wait"
const RUN := "run"

## id, label (pixel-font capitals), required.
const TESTS := [
	["relay", "ROOM SERVER", false],
	["addresses", "ADDRESSES", true],
	["parser", "ADDRESS PARSER", true],
	["lookup", "NAME LOOKUP", true],
	["ports", "PORTS FREE", true],
	["open", "OPEN A ROOM", true],
	["join_ip", "JOIN BY 127.0.0.1", true],
	["join_lan", "JOIN BY WI-FI", true],
	["join_name", "JOIN BY NAME", true],
	["roster", "CREW LIST SHARED", true],
	["reliable", "MESSAGES BOTH WAYS", true],
	["unreliable", "QUICK MESSAGES", true],
	["clock", "SHARED CLOCK", true],
	["full", "FULL ROOM SAYS FULL", true],
	["version", "OTHER VERSIONS TOLD", true],
	["bad", "BAD MESSAGES DROPPED", true],
	["kick", "REMOVE A PLAYER", true],
	["leave", "LEAVING NOTICED", true],
	["process", "TWO GAMES TALK", true],
	["close", "HOST CLOSING NOTICED", true],
	["lost", "LOST HOST NOTICED", true],
	["discovery", "LAN DISCOVERY", false],
	["upnp", "ROUTER (UPNP)", false],
]

## What the parser must make of what players type (port 0: the default).
const PARSER_CASES := [
	["192.168.1.20", ["192.168.1.20", 0]],
	["192.168.1.20:7777", ["192.168.1.20", 7777]],
	["  10.0.0.5:8000 ", ["10.0.0.5", 8000]],
	["localhost", ["localhost", 0]],
	["MyHouse.Example.NET:7777", ["myhouse.example.net", 7777]],
	["[::1]:7777", ["::1", 7777]],
	["::1", ["::1", 0]],
	["", []],
	["192.168.1.20:", []],
	["192.168.1.20:99999", []],
	["192.168.1.20:77A", []],
	["192.168.1.300", []],
	["BAD HOST!", []],
	["-NOPE.NET", []],
	["A..B", []],
	["[::1", []],
]

## Probe exit codes (NetProbe) as a player would read them.
const PROBE_EXITS := {2: "IT COULD NOT GET IN", 3: "THE ROOM SAID NO", 4: "IT RAN OUT OF TIME", 5: "IT GOT NO ADDRESS"}

## One row per test: {"id", "label", "required", "status", "detail", "hint",
## "note"}. The detail fits the in-game column; the note is for the report.
var results: Array[Dictionary] = []
var running := false
var ok := false
var seconds := 0.0

var _port := NET.DEFAULT_PORT
var _discovery := NET.DEFAULT_DISCOVERY_PORT
var _cancelled := false
var _branches: Array[Node] = []
## Net copy -> {"joined", "left", "inbox": [[kind, args, sender]]}
var _state := {}
var _host: NET
var _ears: NET
var _ears_ok := false
var _clients: Array[NET] = []
var _pid := -1
var _pipes := {}
var _router: Thread
var _router_result := {}
var _frozen: MultiplayerAPI
var _printed := {}


func _init() -> void:
	name = "NetCheck"
	process_mode = Node.PROCESS_MODE_ALWAYS
	for t: Array in TESTS:
		results.append({"id": t[0], "label": t[1], "required": t[2], "status": WAIT, "detail": "", "hint": "", "note": ""})


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _router:
		_router.wait_to_finish()


## Runs every check once, in order. Await it, or watch `changed`/`finished`.
func run() -> void:
	running = true
	_cancelled = false
	var started := Time.get_ticks_msec()
	_port = Net.PORT
	_discovery = Net.DISCOVERY_PORT
	if OS.has_feature("web"):
		for r in results:
			r["status"] = FAIL if r["required"] else WARN
			r["detail"] = "WEB"
			r["hint"] = NET.SAY_WEB
	else:
		_start_router()
		for r in results:
			if _cancelled:
				break
			await _step(r)
		await _until(func() -> bool: return _router == null, 20.0)
	_cleanup()
	seconds = (Time.get_ticks_msec() - started) / 1000.0
	ok = not _cancelled
	for r in results:
		ok = ok and not (r["required"] and r["status"] != PASS and r["status"] != WARN)
	running = false
	changed.emit()
	finished.emit(ok)
	if _cancelled:
		queue_free()


## Stops after the current check; the node frees itself once it has tidied up.
func cancel() -> void:
	_cancelled = true
	if not running:
		queue_free()


func counts() -> Dictionary:
	var out := {PASS: 0, WARN: 0, FAIL: 0}
	for r in results:
		if out.has(r["status"]):
			out[r["status"]] += 1
	return out


func _step(r: Dictionary) -> void:
	r["status"] = RUN
	changed.emit()
	var outcome: Array = await Callable(self, "_t_" + str(r["id"])).call()
	if _cancelled:
		r["status"] = WAIT
		return
	r["status"] = outcome[0]
	r["detail"] = outcome[1] if outcome.size() > 1 else ""
	r["hint"] = outcome[2] if outcome.size() > 2 else ""
	r["note"] = outcome[3] if outcome.size() > 3 else ""
	changed.emit()


# --- the checks -------------------------------------------------------------------

func _t_relay() -> Array:
	var url := NET.relay_url()
	if url == "":
		return [WARN, "OFF", "ROOMS STAY ON THIS COMPUTER (HB_RELAY=OFF)"]
	var no_net := "CANNOT REACH THE ROOM SERVER. FRIENDS ON YOUR WI-FI CAN STILL JOIN"
	var code := NET.new_code()
	var host := RelayPeer.new()
	var friend := RelayPeer.new()
	var heard := []
	host.peer_connected.connect(func(id: int) -> void: heard.append(id))
	var t := Time.get_ticks_msec()
	host.create_host(url, code)
	var up := await _until(func() -> bool:
		host.poll()
		return host.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTING, 8.0)
	if not up or host.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		host.close()
		return [WARN, "NO ANSWER", no_net, "error: %s" % host.error]
	friend.create_client(url, code)
	var got := await _until(func() -> bool:
		host.poll()
		friend.poll()
		if friend.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED and friend.get_available_packet_count() == 0 and heard.size() > 0:
			friend.put_packet(PackedByteArray([1, 2, 3]))
			friend.flush()
		return host.get_available_packet_count() > 0, 8.0)
	var ms := Time.get_ticks_msec() - t
	host.close()
	friend.close()
	if not got:
		return [WARN, "NO ANSWER", no_net, "friend error: %s" % friend.error]
	return [PASS, "%d MS" % ms]


func _t_addresses() -> Array:
	var all := IP.get_local_addresses()
	var best := NET.best_address()
	if all.is_empty():
		return [FAIL, "NONE", "THIS COMPUTER HAS NO NETWORK AT ALL"]
	if best.begins_with("127."):
		return [WARN, "THIS ONE ONLY", "NO NETWORK FOUND: ROOMS WORK ONLY ON THIS COMPUTER"]
	return [PASS, best]


func _t_parser() -> Array:
	var good := 0
	var wrong := ""
	for case: Array in PARSER_CASES:
		var want: Array = (case[1] as Array).duplicate()
		if not want.is_empty() and want[1] == 0:
			want[1] = NET.DEFAULT_PORT
		var got := NET.split_address(case[0], NET.DEFAULT_PORT)
		if got == want:
			good += 1
		elif wrong == "":
			wrong = "%s GAVE %s" % [str(case[0]).strip_edges().to_upper(), str(got).to_upper()]
	if wrong != "":
		return [FAIL, "%d/%d" % [good, PARSER_CASES.size()], wrong]
	return [PASS, "%d/%d" % [good, PARSER_CASES.size()]]


func _t_lookup() -> Array:
	var id := IP.resolve_hostname_queue_item("localhost", IP.TYPE_ANY)
	await _until(func() -> bool: return IP.get_resolve_item_status(id) != IP.RESOLVER_STATUS_WAITING, 3.0)
	var done := IP.get_resolve_item_status(id) == IP.RESOLVER_STATUS_DONE
	var found: Array = IP.get_resolve_item_addresses(id) if done else []
	IP.erase_resolve_item(id)
	for a: String in found:
		if not a.contains(":"):
			return [PASS, a]
	if not found.is_empty():
		return [PASS, "::1"]
	return [FAIL, "NO ANSWER", "THIS COMPUTER CANNOT LOOK UP NAMES (LOCALHOST)"]


func _t_ports() -> Array:
	if not NET.port_free(_port):
		return [FAIL, "%d BUSY" % _port, "PORT %d IS IN USE: CLOSE THE OTHER ROOM OR PROGRAM" % _port]
	if not NET.port_free(_discovery):
		return [WARN, "%d BUSY" % _discovery, "PORT %d IS IN USE: THE LAN ROOM LIST MAY STAY EMPTY" % _discovery]
	return [PASS, "%d + %d" % [_port, _discovery]]


func _t_open() -> Array:
	_host = _net("Host")
	var err := _host.host_room("CHECK")
	if err != "":
		return [FAIL, "NO", err]
	_ears = _net("Ears")
	_ears_ok = _ears.listen(true)
	return [PASS, "PORT %d" % _port]


func _t_join_ip() -> Array:
	return await _join_check("127.0.0.1", "127.0.0.1")


func _t_join_lan() -> Array:
	var lan := NET.best_address()
	if lan.begins_with("127."):
		return [WARN, "NO WI-FI", "NO NETWORK ADDRESS TO KNOCK ON"]
	return await _join_check(lan, lan)


func _t_join_name() -> Array:
	return await _join_check("localhost", "LOCALHOST")


func _join_check(address: String, detail: String) -> Array:
	if not _room():
		return _no_room()
	var c := _net("C%d" % (_clients.size() + 1))
	var t := Time.get_ticks_msec()
	var why: String = await _join(c, address)
	if why != "":
		_drop(c)
		return [FAIL, "REFUSED", why]
	_clients.append(c)
	if detail == "127.0.0.1":
		detail = "%d MS" % (Time.get_ticks_msec() - t)
	return [PASS, detail]


func _t_roster() -> Array:
	if not _room():
		return _no_room()
	var want := 1 + _clients.size()
	var same := await _until(func() -> bool:
		if _host.roster.size() != want:
			return false
		for c in _clients:
			if not _same_roster(c.roster, _host.roster):
				return false
		return true, 3.0)
	if not same:
		return [FAIL, "DIFFERENT", "THE ROOM AND ITS PLAYERS DISAGREE ON WHO IS THERE"]
	return [PASS, "%d OF %d" % [want, NET.MAX_PLAYERS]]


func _t_reliable() -> Array:
	if not _room() or _clients.is_empty():
		return _no_room()
	var c := _clients[0]
	var token := randi()
	var t := Time.get_ticks_usec()
	c.to_host("nc_echo", [token])
	var echoed := await _until(func() -> bool: return _has(c, "nc_echo_back", token), 2.0)
	var rtt := (Time.get_ticks_usec() - t) / 1000.0
	_host.broadcast("nc_all", [token])
	var everyone := await _until(func() -> bool:
		for other in _clients:
			if not _has(other, "nc_all", token):
				return false
		return true, 2.0)
	if not echoed:
		return [FAIL, "NO ECHO", "A MESSAGE TO THE HOST GOT NO ANSWER"]
	if not everyone:
		return [FAIL, "SOME MISSED", "NOT EVERY PLAYER HEARD THE HOST"]
	return [PASS, "%.1f MS" % rtt]


func _t_unreliable() -> Array:
	if not _room() or _clients.is_empty():
		return _no_room()
	var c := _clients[0]
	for i in 10:
		_host.broadcast_fast("nc_fast", [i])
		c.broadcast_fast("nc_fast_up", [i])
	await _until(func() -> bool: return _count(c, "nc_fast") >= 10 and _count(_host, "nc_fast_up") >= 10, 1.0)
	var down := _count(c, "nc_fast")
	var up := _count(_host, "nc_fast_up")
	var detail := "%d+%d OF 20" % [down, up]
	if down == 0 or up == 0:
		return [FAIL, detail, "QUICK MESSAGES DID NOT GET THROUGH"]
	if down < 5 or up < 5:
		return [WARN, detail, "MANY QUICK MESSAGES WERE LOST ON THIS COMPUTER"]
	return [PASS, detail]


func _t_clock() -> Array:
	if not _room() or _clients.is_empty():
		return _no_room()
	var c := _clients[0]
	await _until(func() -> bool: return c.clock_samples() >= 6, 4.0)
	# Same computer, same clock: the estimate should land on the host's own.
	var off := absf(c.clock() - _host.clock()) * 1000.0
	var bound := maxf(5.0, c.best_round_trip() * 500.0 + 1.0)
	if c.clock_samples() == 0 or off > bound:
		return [FAIL, "%.1f MS OFF" % off, "THE SHARED CLOCK IS OFF BY MORE THAN %.0f MS" % bound]
	return [PASS, "%.1f MS" % off]


func _t_full() -> Array:
	if not _room():
		return _no_room()
	var fillers: Array[NET] = []
	while _host.roster.size() < NET.MAX_PLAYERS:
		var f := _net("Fill%d" % fillers.size())
		if await _join(f, "127.0.0.1") != "":
			_drop(f)
			return [FAIL, "COULD NOT FILL", "THE ROOM TURNED A PLAYER AWAY BEFORE IT WAS FULL"]
		fillers.append(f)
	var fifth := _net("Fifth")
	var why: String = await _join(fifth, "127.0.0.1")
	_drop(fifth)
	for f in fillers:
		_drop(f)
	if why == NET.SAY_FULL:
		return [PASS, "SAID SO"]
	return [FAIL, "LET IN" if why == "" else "WRONG WORDS", why if why != "" else "A FIFTH PLAYER GOT INTO A FULL ROOM"]


func _t_version() -> Array:
	if not _room():
		return _no_room()
	var old := _net("Old")
	old.hello_version = "homeward-0"
	var why: String = await _join(old, "127.0.0.1")
	_drop(old)
	if why == NET.SAY_NEWER:
		return [PASS, "SAID SO"]
	return [FAIL, "LET IN" if why == "" else "WRONG WORDS", why if why != "" else "AN OLD VERSION GOT INTO THE ROOM"]


func _t_bad() -> Array:
	if not _room():
		return _no_room()
	var rogue := await _take_client("Rogue")
	if rogue == null:
		return [FAIL, "NO PLAYER", "COULD NOT JOIN A PLAYER TO TEST WITH"]
	var before := _host.rejected
	var deep: Variant = [1]
	for i in 12:
		deep = [deep]
	rogue.send_raw(1, 42, "NOT A LIST")
	rogue.send_raw(1, "load", [1, 1, {}, ""])
	rogue.send_raw(1, "e", [0, 0, "queue_free", []])
	rogue.send_raw(1, "nc_big", ["X".repeat(5000)])
	rogue.send_raw(1, "nc_deep", deep)
	rogue.send_raw(1, "nc_fine", [1])
	await _until(func() -> bool: return _has(_host, "nc_fine", 1), 2.0)
	var dropped := _host.rejected - before
	for m: Array in _state[_host]["inbox"]:
		if m[0] in ["load", "e", "nc_big", "nc_deep"]:
			return [FAIL, "LET THROUGH", "A BAD MESSAGE REACHED THE GAME: " + str(m[0]).to_upper()]
	if dropped != 5 or not _has(_host, "nc_fine", 1):
		return [FAIL, "%d/5" % dropped, "THE ROOM DID NOT DROP EXACTLY THE FIVE BAD MESSAGES"]
	# A flood far beyond any player's pace: dropped, and the sender sent away,
	# while the room keeps answering everyone else.
	for i in 3000:
		rogue.send_raw(1, "nc_spam", [i])
	var t := Time.get_ticks_msec()
	var sent_away := await _until(func() -> bool: return _state[rogue]["left"] != "", 4.0)
	var flood_s := (Time.get_ticks_msec() - t) / 1000.0
	var said: String = _state[rogue]["left"]
	_drop(rogue)
	var still := await _echo(_clients[0], 1.0) if not _clients.is_empty() else true
	if not sent_away or said != NET.SAY_SPAM:
		return [FAIL, "FLOOD STAYED", "A PLAYER FLOODING THE ROOM WAS NOT SENT AWAY"]
	if not still:
		return [FAIL, "ROOM STUCK", "THE ROOM STOPPED ANSWERING AFTER A FLOOD"]
	return [PASS, "5/5 +FLOOD", "", "flood of 3000 sent away in %.2f s" % flood_s]


func _t_kick() -> Array:
	if not _room():
		return _no_room()
	var c := await _take_client("Kicked")
	if c == null:
		return [FAIL, "NO PLAYER", "COULD NOT JOIN A PLAYER TO TEST WITH"]
	_host.kick(c.my_id())
	await _until(func() -> bool: return _state[c]["left"] != "", 3.0)
	var said: String = _state[c]["left"]
	_drop(c)
	if said == NET.SAY_KICKED:
		return [PASS, "TOLD SO"]
	return [FAIL, "STILL IN" if said == "" else "WRONG WORDS", said if said != "" else "THE HOST COULD NOT REMOVE A PLAYER"]


func _t_leave() -> Array:
	if not _room() or _clients.is_empty():
		return _no_room()
	var c: NET = _clients.pop_front()
	var id := c.my_id()
	var t := Time.get_ticks_msec()
	c.leave("")
	var noticed := await _until(func() -> bool: return not _host.roster.has(id), 3.0)
	_drop(c)
	if not noticed:
		return [FAIL, "NOT NOTICED", "THE HOST DID NOT NOTICE A PLAYER LEAVING"]
	return [PASS, "%.1f S" % ((Time.get_ticks_msec() - t) / 1000.0)]


## A second copy of the game, its own process, joins this room and talks.
func _t_process() -> Array:
	if not _room():
		return _no_room()
	var args := PackedStringArray(["--headless", "--quiet"])
	if not OS.has_feature("template"):
		args.append_array(["--path", ProjectSettings.globalize_path("res://")])
	args.append_array(["--", "--net-probe=127.0.0.1:%d" % _port])
	var t := Time.get_ticks_msec()
	# Its output comes back through pipes (kept out of the report, and read
	# for the reason if it fails).
	_pipes = OS.execute_with_pipe(OS.get_executable_path(), args, false)
	_pid = int(_pipes.get("pid", -1))
	if _pid <= 0:
		return [FAIL, "NOT STARTED", "THE GAME COULD NOT START A SECOND COPY OF ITSELF"]
	var knocked := await _until(func() -> bool: return _first(_host, "nc_hi").size() > 0 or not OS.is_process_running(_pid), NetProbe.LIMIT)
	if not knocked or _first(_host, "nc_hi").is_empty():
		return _probe_failed("NO KNOCK")
	var peer: int = _first(_host, "nc_hi")[2]
	var join_s := (Time.get_ticks_msec() - t) / 1000.0
	var token := randi()
	_host.to_peer(peer, "nc_echo", [token])
	for i in 5:
		_host.broadcast_fast("nc_fast", [i])
	var talked := await _until(func() -> bool: return _has(_host, "nc_echo_back", token) and _count(_host, "nc_fast_back") > 0, 3.0)
	if not talked:
		return _probe_failed("NO REPLY")
	# Its clock against ours, through the wall clock both computers share.
	await _wait(1.6)
	_host.to_peer(peer, "nc_time", [])
	await _until(func() -> bool: return _first(_host, "nc_time_back").size() > 0, 2.0)
	var off := -1.0
	var times := _first(_host, "nc_time_back")
	if times.size() > 0 and (times[1] as Array).size() == 2:
		var expected := _host.clock() - (Time.get_unix_time_from_system() - float(times[1][1]))
		off = absf(float(times[1][0]) - expected) * 1000.0
	_host.to_peer(peer, "nc_bye", [])
	var gone := await _until(func() -> bool: return not _host.roster.has(peer), 3.0)
	await _until(func() -> bool: return not OS.is_process_running(_pid), 5.0)
	var code := OS.get_process_exit_code(_pid) if not OS.is_process_running(_pid) else -1
	_pid = -1
	_close_pipes()
	if not gone or code != 0:
		return [FAIL, "EXIT %d" % code, "THE SECOND COPY DID NOT LEAVE CLEANLY"]
	if off < 0.0 or off > 50.0:
		return [FAIL, "CLOCK %.0f MS" % off, "THE SECOND COPY'S SHARED CLOCK IS WRONG"]
	return [PASS, "CLOCK %.1f MS" % off, "", "joined in %.1f s, exit code 0" % join_s]


func _t_close() -> Array:
	if not _room():
		return _no_room()
	var c := await _spare("Stayer")
	if c == null:
		return [FAIL, "NO PLAYER", "COULD NOT JOIN A PLAYER TO TEST WITH"]
	var t := Time.get_ticks_msec()
	_host.leave("")
	await _until(func() -> bool: return _state[c]["left"] != "", NET.TIMEOUT_MAX / 1000.0 + 2.0)
	var said: String = _state[c]["left"]
	_drop(c)
	if said != NET.SAY_CLOSED:
		return [FAIL, "NOT TOLD", said if said != "" else "PLAYERS DID NOT NOTICE THE ROOM CLOSING"]
	return [PASS, "%.1f S" % ((Time.get_ticks_msec() - t) / 1000.0)]


## The host vanishes without a word (frozen, unplugged): its players must
## notice within the tuned timeout, not half a minute later.
func _t_lost() -> Array:
	if _host == null:
		return _no_room()
	var err := _host.host_room("CHECK")
	if err != "":
		return [FAIL, "NO ROOM", err]
	var c := await _spare("Waiter")
	if c == null:
		return [FAIL, "NO PLAYER", "COULD NOT JOIN A PLAYER TO TEST WITH"]
	# A fresh multiplayer on the host's branch: nobody reads the old socket any
	# more, and no goodbye is ever sent.
	var path := _host.get_parent().get_path()
	_frozen = get_tree().get_multiplayer(path)
	get_tree().set_multiplayer(SceneMultiplayer.new(), path)
	var t := Time.get_ticks_msec()
	var limit := NET.TIMEOUT_MAX / 1000.0
	await _until(func() -> bool: return _state[c]["left"] != "", limit + 4.0)
	var took := (Time.get_ticks_msec() - t) / 1000.0
	var said: String = _state[c]["left"]
	_drop(c)
	_unfreeze()
	if said != NET.SAY_LOST:
		return [FAIL, "NOT NOTICED", said if said != "" else "PLAYERS DID NOT NOTICE THE HOST VANISHING"]
	if took > limit + 1.0:
		return [FAIL, "%.1f S" % took, "A VANISHED HOST TOOK TOO LONG TO NOTICE"]
	return [PASS, "%.1f S" % took]


func _t_discovery() -> Array:
	if _ears == null:
		return [WARN, "NOT TRIED", "THE CHECK'S ROOM DID NOT OPEN"]
	if not _ears_ok:
		return [WARN, "%d BUSY" % _discovery, "CANNOT LISTEN FOR ROOMS: FRIENDS CAN STILL TYPE YOUR ADDRESS"]
	var on_lan := false
	var here := false
	for ip: String in _ears.heard_from:
		if ip.begins_with("127.") or ip == "::1" or ip == "0:0:0:0:0:0:0:1":
			here = true
		else:
			on_lan = true
	if on_lan:
		return [PASS, "HEARD"]
	if here:
		return [WARN, "THIS ONE ONLY", "LAN DISCOVERY BLOCKED: FRIENDS CAN STILL TYPE YOUR ADDRESS"]
	return [WARN, "NOT HEARD", "ROOMS ARE NOT ANNOUNCED: FRIENDS CAN STILL TYPE YOUR ADDRESS"]


func _t_upnp() -> Array:
	await _until(func() -> bool: return _router == null, 20.0)
	var forward := "FOR FRIENDS ONLINE, FORWARD UDP %d BY HAND" % _port
	var note := "router said: %s" % _router_result.get("state", "nothing")
	match str(_router_result.get("state", "")):
		"off":
			return [WARN, "NOT ASKED", "ROUTER NOT ASKED: " + forward, "HB_NO_UPNP=1"]
		"opened":
			var ip := str(_router_result.get("ip", ""))
			if NET.is_private(ip):
				return [WARN, "BEHIND ANOTHER", "YOUR ROUTER SITS BEHIND ANOTHER: FRIENDS ONLINE MAY NOT GET IN", note]
			return [PASS, ip if ip != "" else "PORT OPENS", "", "port %d opened for a minute and closed again" % _port]
		"found":
			return [PASS, str(_router_result.get("ip", "FOUND")), "", "port busy, so not opened"]
		"refused":
			return [WARN, "SAID NO", "THE ROUTER SAID NO: " + forward, note]
	return [WARN, "NO ROUTER", "NO UPNP ROUTER: " + forward, "no UPnP gateway answered"]


# --- helpers ------------------------------------------------------------------

## A private Net under its own branch and SceneMultiplayer, on the check's ports.
func _net(label: String) -> NET:
	var branch := Node.new()
	branch.name = label
	add_child(branch)
	get_tree().set_multiplayer(SceneMultiplayer.new(), branch.get_path())
	var net: NET = NET.new()
	net.name = "Net"  # the same relative path as the real autoload (/root/Net)
	net.isolated = true
	branch.add_child(net)
	net.PORT = _port
	net.DISCOVERY_PORT = _discovery
	_state[net] = {"joined": false, "left": "", "inbox": []}
	net.joined.connect(func() -> void:
		if _state.has(net):
			_state[net]["joined"] = true)
	net.left.connect(func(reason: String) -> void:
		if _state.has(net):
			_state[net]["left"] = reason)
	net.message.connect(_on_message.bind(net))
	_branches.append(branch)
	return net


## Out of the tree first, then its multiplayer (so it never sees another one).
func _drop(net: NET) -> void:
	if net == null or not is_instance_valid(net):
		return
	_state.erase(net)
	_clients.erase(net)
	var branch := net.get_parent()
	_branches.erase(branch)
	var path := branch.get_path()
	branch.free()
	get_tree().set_multiplayer(null, path)


## Has `net` knock on the check's room; "" once it is in, else what it was told.
func _join(net: NET, address: String) -> String:
	_state[net]["joined"] = false
	_state[net]["left"] = ""
	var err := net.join_room(address, _port, "CHECK")
	if err != "":
		return err
	await _until(func() -> bool: return _state[net]["joined"] or _state[net]["left"] != "", NET.JOIN_TIMEOUT + 2.0)
	if _state[net]["joined"]:
		return ""
	return _state[net]["left"] if _state[net]["left"] != "" else "NO ANSWER IN TIME"


## A fresh player in the room for a check that sends one away.
func _spare(label: String) -> NET:
	var c := _net(label)
	if await _join(c, "127.0.0.1") != "":
		_drop(c)
		return null
	return c


## A player already in the room to send away, keeping the first for "leave"
## (or a fresh one if there is no other).
func _take_client(label: String) -> NET:
	if _clients.size() > 1:
		return _clients.pop_back()
	return await _spare(label)


func _echo(c: NET, seconds_left: float) -> bool:
	var token := randi()
	c.to_host("nc_echo", [token])
	return await _until(func() -> bool: return _has(c, "nc_echo_back", token), seconds_left)


func _on_message(kind: String, args: Array, net: NET) -> void:
	if not _state.has(net):
		return
	_state[net]["inbox"].append([kind, args, net.sender])
	if kind == "nc_echo":
		net.to_peer(net.sender, "nc_echo_back", args)


func _has(net: NET, kind: String, token: Variant) -> bool:
	for m: Array in _state.get(net, {}).get("inbox", []):
		if m[0] == kind and not (m[1] as Array).is_empty() and m[1][0] == token:
			return true
	return false


func _count(net: NET, kind: String) -> int:
	var n := 0
	for m: Array in _state.get(net, {}).get("inbox", []):
		n += 1 if m[0] == kind else 0
	return n


func _first(net: NET, kind: String) -> Array:
	for m: Array in _state.get(net, {}).get("inbox", []):
		if m[0] == kind:
			return m
	return []


func _same_roster(a: Dictionary, b: Dictionary) -> bool:
	if a.size() != b.size():
		return false
	for peer: int in b:
		if not a.has(peer) or a[peer]["name"] != b[peer]["name"] or a[peer]["jack"] != b[peer]["jack"]:
			return false
	return true


func _room() -> bool:
	return _host != null and _host.online and not _cancelled


func _no_room() -> Array:
	return [FAIL, "NO ROOM", "THE CHECK'S ROOM IS NOT OPEN"]


func _probe_failed(detail: String) -> Array:
	var code := -1
	if _pid > 0 and not OS.is_process_running(_pid):
		code = OS.get_process_exit_code(_pid)
	elif _pid > 0:
		OS.kill(_pid)
	_pid = -1
	var why: String = PROBE_EXITS.get(code, "IT DID NOT ANSWER")
	var said := _probe_said()
	_close_pipes()
	return [FAIL, detail, "THE SECOND COPY: " + (said if said != "" else why), "probe exit code %d" % code]


## The probe's own last words ("NET PROBE: ROOM IS FULL"), if it left any.
func _probe_said() -> String:
	var err: FileAccess = _pipes.get("stderr")
	if err == null:
		return ""
	var text := err.get_as_text()
	var at := text.rfind("NET PROBE: ")
	return text.substr(at + 11).get_slice("\n", 0).strip_edges().left(60) if at >= 0 else ""


func _close_pipes() -> void:
	for key: String in ["stdio", "stderr"]:
		var f: FileAccess = _pipes.get(key)
		if f:
			f.close()
	_pipes = {}


func _until(cond: Callable, limit: float) -> bool:
	var end := Time.get_ticks_msec() + int(limit * 1000.0)
	while not cond.call():
		if _cancelled or Time.get_ticks_msec() > end:
			return false
		await get_tree().process_frame
	return true


func _wait(limit: float) -> void:
	await get_tree().create_timer(limit, true, false, true).timeout


func _unfreeze() -> void:
	if _frozen:
		var peer := _frozen.multiplayer_peer
		if peer:
			peer.close()
		_frozen = null


func _cleanup() -> void:
	if _pid > 0 and OS.is_process_running(_pid):
		OS.kill(_pid)
	_pid = -1
	_close_pipes()
	_unfreeze()
	for branch in _branches.duplicate():
		var net := branch.get_node_or_null("Net") as NET
		if net:
			_drop(net)
	_host = null
	_ears = null
	_clients.clear()


# --- the router, in a background thread -----------------------------------------

func _start_router() -> void:
	_router_result = {}
	if OS.get_environment("HB_NO_UPNP") == "1" or not ClassDB.class_exists("UPNP"):
		_router_result = {"state": "off"}
		return
	_router = Thread.new()
	_router.start(_router_trial.bind(_port, NET.port_free(_port)))
	_poll_router()


func _poll_router() -> void:
	while _router and _router.is_alive():
		await get_tree().process_frame
	if _router:
		_router_result = _router.wait_to_finish()
		_router = null


## In the thread: is there a router, what is our internet address, and will
## it open the game's port for a minute (closed again at once)?
static func _router_trial(port: int, try_port: bool) -> Dictionary:
	var out := {"state": "none", "ip": ""}
	var u := UPNP.new()
	if u.discover(1500, 2, "InternetGatewayDevice") != UPNP.UPNP_RESULT_SUCCESS or u.get_device_count() == 0:
		return out
	var gateway := u.get_gateway()
	if gateway == null or not gateway.is_valid_gateway():
		return out
	out["ip"] = u.query_external_address()
	if not try_port:
		out["state"] = "found"
		return out
	if u.add_port_mapping(port, port, "Homeward Bough check", "UDP", 60) != UPNP.UPNP_RESULT_SUCCESS:
		out["state"] = "refused"
		return out
	u.delete_port_mapping(port, "UDP")
	out["state"] = "opened"
	return out


# --- the command line ---------------------------------------------------------

## `--net-check` or `--net-probe=ADDRESS` on the command line (after `--`, or
## anywhere for an exported game): runs that instead of the game, under
## `host`, and returns true.
static func from_command_line(host: Node) -> bool:
	var args := OS.get_cmdline_user_args() + OS.get_cmdline_args()
	var version := ""
	for a: String in args:
		if a.begins_with("--net-version="):
			version = a.trim_prefix("--net-version=")
	for a: String in args:
		if a == "--net-check":
			var check := NetCheck.new()
			host.add_child(check)
			check.run_cli()
			return true
		if a.begins_with("--net-probe="):
			host.add_child(NetProbe.new(a.trim_prefix("--net-probe="), version))
			return true
	return false


## Runs everything, prints a report as it goes, and quits: 0 if every
## required check passed, 1 if not.
func run_cli() -> void:
	print("")
	print("HOMEWARD BOUGH NETWORK CHECK  (%s, ports %d/%d, %s, Godot %s)" % [NET.VERSION, Net.PORT, Net.DISCOVERY_PORT, OS.get_name(), Engine.get_version_info()["string"]])
	print("-".repeat(78))
	changed.connect(_print_rows)
	await run()
	print("-".repeat(78))
	var n := counts()
	var verdict := "PASS" if ok else "FAIL"
	print("RESULT: %s  %d passed, %d warnings, %d failed, in %.1f s  (exit code %d)" % [verdict, n[PASS], n[WARN], n[FAIL], seconds, 0 if ok else 1])
	print("")
	get_tree().quit(0 if ok else 1)


func _print_rows() -> void:
	for r in results:
		if _printed.has(r["id"]) or r["status"] in [WAIT, RUN]:
			continue
		_printed[r["id"]] = true
		var tag := str(r["status"]).to_upper()
		if not r["required"] and r["status"] == WARN:
			tag = "WARN"
		var note := "  (%s)" % r["note"] if str(r["note"]) != "" else ""
		print("  %-4s  %-24s %s%s" % [tag, r["label"], r["detail"], note])
		if r["hint"] != "":
			print("        > " + str(r["hint"]))
