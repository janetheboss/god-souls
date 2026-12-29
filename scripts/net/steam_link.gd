class_name SteamLink
extends Link
## Over Steam: a lobby for friends holds who is there, and messages go straight from one to the other. The add-on (GodotSteam, addons/godotsteam) is loaded only when
## somebody wants to play together, so that the game runs without Steam. Until it has a number of its own it calls itself Spacewar, Valve's test game (480), which
## everybody shares: TAG tells our lobbies from all others.

const APP := 480
const TAG := "demons_wager"
const MOST := 4
const FRIENDS_ONLY := 1
const EVERY_FRIEND := 4          ## (k_EFriendFlagImmediate)
const SURE := 8 | 32             ## reliable; and a broken session is begun anew
const QUICK := 0 | 32
const CHANNEL := 0

static var api: Object = null    ## Steam itself, once it answers
static var _why: String = ""
static var _me: SteamLink = null ## the one lobby there can be

var lobby: int = 0
var _them: Array[int] = []

## Steam, or "" and what is wrong.
static func wake() -> String:
	if api != null: return ""
	if DisplayServer.get_name() == "headless": return "No Steam without a screen."      # (tests)
	if not Engine.has_singleton("Steam"):
		var at := "res://addons/godotsteam/godotsteam.gdextension" if not OS.has_feature("template") else OS.get_executable_path().get_base_dir().path_join("steam/godotsteam.gdextension")      # (a download has it beside the game)
		if not FileAccess.file_exists(at): return "This copy of the game has no Steam in it."
		GDExtensionManager.load_extension(at)
	if not Engine.has_singleton("Steam"): return "Steam could not be loaded."
	OS.set_environment("SteamAppId", str(APP))
	OS.set_environment("SteamGameId", str(APP))
	var s := Engine.get_singleton("Steam")
	var got: Dictionary = s.call("steamInitEx", APP, false)
	if int(got.get("status", 1)) != 0:
		return "Start Steam first, then try again." if not s.call("isSteamRunning") else str(got.get("verbal", "Steam does not answer."))
	api = s
	s.call("initRelayNetworkAccess")
	return ""

static func tick() -> void:
	if api != null: api.call("run_callbacks")

static func friends() -> Array:      ## [{id, name, on, here}], who plays this first, then who is online
	var out: Array = []
	if api == null: return out
	for i in api.call("getFriendCount", EVERY_FRIEND) as int:
		var id: int = api.call("getFriendByIndex", i, EVERY_FRIEND)
		var on: int = api.call("getFriendPersonaState", id)
		if on == 0: continue
		var game: Dictionary = api.call("getFriendGamePlayed", id)
		out.append({"id": id, "name": str(api.call("getFriendPersonaName", id)), "here": int(game.get("id", 0)) == APP})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.here and not b.here or a.here == b.here and (a.name as String).naturalnocasecmp_to(b.name) < 0)
	return out

static func my_name() -> String: return str(api.call("getPersonaName")) if api != null else ""
static func name_of(id: int) -> String: return str(api.call("getFriendPersonaName", id)) if api != null else str(id)

func _init() -> void:
	me = api.call("getSteamID")
	api.connect("lobby_chat_update", _changed)
	api.connect("network_messages_session_request", _asked)

func _asked(id: int) -> void:
	if _them.has(id): api.call("acceptSessionWithUser", id)      # nobody from outside the lobby is listened to

func _changed(at: int, id: int, _by: int, how: int) -> void:
	if at != lobby or id == me: return
	if how & 1:
		if not _them.has(id):
			_them.append(id)
			came.emit(id)
	elif _them.has(id):
		_them.erase(id)
		api.call("closeSessionWithUser", id)
		gone.emit(id)

## In that lobby: who else is there already.
func enter(at: int) -> void:
	lobby = at
	for i in api.call("getNumLobbyMembers", at) as int:
		var id: int = api.call("getLobbyMemberByIndex", at, i)
		if id != me and not _them.has(id):
			_them.append(id)
			came.emit(id)

func others() -> Array[int]: return _them
func first() -> int: return api.call("getLobbyOwner", lobby) if lobby != 0 else me
func let_in(on: bool) -> void: if lobby != 0 and first() == me: api.call("setLobbyJoinable", lobby, on)
func send(to: int, data: PackedByteArray, sure: bool = true) -> void:
	if _them.has(to): api.call("sendMessageToUser", to, data, SURE if sure else QUICK, CHANNEL)

func poll() -> Array:
	var out: Array = []
	for m: Dictionary in api.call("receiveMessagesOnChannel", CHANNEL, 256):
		var from := int(m.get("remote_steam_id", m.get("identity", 0)))
		var data: Variant = m.get("payload")
		if data is PackedByteArray and data.size() <= LARGEST and _them.has(from): out.append([from, data])
	return out

func close() -> void:
	api.disconnect("lobby_chat_update", _changed)
	api.disconnect("network_messages_session_request", _asked)
	for id in _them: api.call("closeSessionWithUser", id)
	if lobby != 0: api.call("leaveLobby", lobby)
	lobby = 0
