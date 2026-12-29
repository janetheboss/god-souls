class_name WireLink
extends Link
## By address: one listens, the others call; he passes on what they have for each other. Every packet begins with to whom and from whom.

const PORT := 47480
const HEAD := 16
var _peer := ENetMultiplayerPeer.new()
var _them: Array[int] = []
var _came: Array = []
var _open: bool = true           ## (host) others may still come
var _host: bool = false

static func listen(port: int = PORT, most: int = 3) -> WireLink:
	var l := WireLink.new()
	l._host = true
	if l._peer.create_server(port, most, 2) != OK: return null
	l.me = 1
	l._peer.peer_connected.connect(l._in)
	l._peer.peer_disconnected.connect(l._out)
	return l

static func dial(address: String, port: int = PORT) -> WireLink:
	var l := WireLink.new()
	if l._peer.create_client(address, port, 2) != OK: return null
	l._peer.peer_connected.connect(func(_id: int) -> void: l.me = l._peer.get_unique_id())
	l._peer.peer_disconnected.connect(func(_id: int) -> void: l.shut.emit("The connection is gone."))
	return l

func first() -> int: return 1
func others() -> Array[int]: return _them
func let_in(on: bool) -> void:
	_open = on
	_peer.refuse_new_connections = not on

func _in(id: int) -> void:
	for o in _them:      # they learn of each other through him
		_note(o, id, true)
		_note(id, o, true)
	_note(id, 1, true)
	_them.append(id)
	came.emit(id)

func _out(id: int) -> void:
	_them.erase(id)
	for o in _them: _note(o, id, false)
	gone.emit(id)

## The host's own word about who is there: from 0.
func _note(to: int, about: int, here: bool) -> void: _put(to, to, 0, var_to_bytes([about, here]), true)

func _put(via: int, to: int, from: int, data: PackedByteArray, sure: bool) -> void:
	if _peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED: return
	var b := PackedByteArray()
	b.resize(HEAD)
	b.encode_s64(0, to)
	b.encode_s64(8, from)
	b.append_array(data)
	_peer.set_target_peer(via)
	_peer.transfer_mode = MultiplayerPeer.TRANSFER_MODE_RELIABLE if sure else MultiplayerPeer.TRANSFER_MODE_UNRELIABLE_ORDERED
	_peer.transfer_channel = 0 if sure else 1
	_peer.put_packet(b)

func send(to: int, data: PackedByteArray, sure: bool = true) -> void:
	if _them.has(to): _put(to if _host else 1, to, me, data, sure)

func poll() -> Array:
	var out: Array = []
	_peer.poll()
	while _peer.get_available_packet_count() > 0:
		var by := _peer.get_packet_peer()
		var b := _peer.get_packet()
		var sure := _peer.get_packet_mode() == MultiplayerPeer.TRANSFER_MODE_RELIABLE
		if b.size() < HEAD or b.size() > LARGEST + HEAD: continue
		var to := b.decode_s64(0)
		var from := b.decode_s64(8) if not _host else by      # nobody speaks in another's name
		var data := b.slice(HEAD)
		if _host and to != me:
			if _them.has(to): _put(to, to, from, data, sure)
			continue
		if from == 0:
			var note: Variant = bytes_to_var(data)
			if note is Array and note.size() == 2 and note[0] is int:
				if note[1] and not _them.has(note[0]):
					_them.append(note[0])
					came.emit(note[0])
				elif not note[1] and _them.has(note[0]):
					_them.erase(note[0])
					gone.emit(note[0])
			continue
		out.append([from, data])
	return out

func close() -> void:
	_peer.poll()
	_peer.close()
