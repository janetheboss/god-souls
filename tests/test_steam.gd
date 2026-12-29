extends SceneTree
## Inviting and joining over Steam, against a stand-in that answers as Steam does (the real one needs two accounts on two computers).
class Fake extends RefCounted:
	signal lobby_created(connect: int, lobby_id: int)
	signal lobby_joined(lobby: int, permissions: int, locked: bool, response: int)
	signal lobby_invite(inviter: int, lobby: int, game: int)
	signal join_requested(lobby: int, who: int)
	signal lobby_chat_update(lobby: int, who: int, by: int, how: int)
	signal network_messages_session_request(who: int)
	var data := {}
	var members := {}
	var owner := {}
	var sent: Array = []
	var invited: Array = []
	var left: Array = []
	var accepted: Array = []
	var inbox: Array = []
	func getSteamID() -> int: return 76561198000000001
	func getPersonaName() -> String: return "Me"
	func getFriendPersonaName(id: int) -> String: return "Friend %d" % (id % 10)
	func getFriendCount(_f: int) -> int: return 2
	func getFriendByIndex(i: int, _f: int) -> int: return 76561198000000002 + i
	func getFriendPersonaState(id: int) -> int: return 1 if id % 10 == 2 else 0
	func getFriendGamePlayed(_id: int) -> Dictionary: return {"id": 480}
	func createLobby(_type: int, _most: int) -> void: pass
	func setLobbyData(l: int, k: String, v: String) -> bool:
		data["%d %s" % [l, k]] = v
		return true
	func getLobbyData(l: int, k: String) -> String: return data.get("%d %s" % [l, k], "")
	func inviteUserToLobby(l: int, id: int) -> bool:
		invited.append([l, id])
		return true
	func joinLobby(_l: int) -> void: pass
	func leaveLobby(l: int) -> void: left.append(l)
	func getNumLobbyMembers(l: int) -> int: return (members.get(l, []) as Array).size()
	func getLobbyMemberByIndex(l: int, i: int) -> int: return members[l][i]
	func getLobbyOwner(l: int) -> int: return owner.get(l, getSteamID())
	func setLobbyJoinable(_l: int, _on: bool) -> bool: return true
	func acceptSessionWithUser(id: int) -> bool:
		accepted.append(id)
		return true
	func closeSessionWithUser(_id: int) -> bool: return true
	func sendMessageToUser(id: int, b: PackedByteArray, _f: int, _c: int) -> int:
		sent.append([id, bytes_to_var(b)])
		return 1
	func receiveMessagesOnChannel(_c: int, _n: int) -> Array:
		var out := inbox
		inbox = []
		return out
	func run_callbacks() -> void: pass

var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok: fails += 1

func _initialize() -> void:
	SaveService.path = "user://test_steam_%d.json" % OS.get_process_id()
	SaveService.reset()
	await process_frame
	var g := Game.new()
	root.add_child(g)
	await process_frame
	g.go_hub()
	check(SteamLink.wake() != "" and SteamLink.api == null, "a test never wakes the real Steam")
	var f := Fake.new()
	SteamLink.api = f
	var p := g.party
	var friend := 76561198000000002
	check(p.steam() == "" and p.name_ == "Me" and SteamLink.friends().map(func(q): return q.id) == [friend], "Steam is there: his name, and who of his friends is online")
	# he invites
	p.invite(friend)
	f.members[500] = [f.getSteamID()]
	f.lobby_joined.emit(500, 0, false, 1)      # Steam may say this first
	check(f.left.is_empty() and p.link == null, "being told that he is in it before it is there does not throw him out")
	f.lobby_created.emit(1, 500)
	check(p.link is SteamLink and p.mine() and f.invited == [[500, friend]] and f.getLobbyData(500, "game") == SteamLink.TAG and f.getLobbyData(500, "version") == Party.version(), "his lobby stands, with the game's version on it, and the friend is invited")
	f.network_messages_session_request.emit(999)
	check(f.accepted.is_empty(), "nobody from outside is listened to")
	f.lobby_chat_update.emit(500, friend, friend, 1)
	check(f.sent.size() == 1 and f.sent[0][0] == friend and f.sent[0][1].t == "hello", "he comes in and is greeted")
	var hello := {"t": "hello", "v": Party.version(), "name": "Friend 2", "card": Party.card(g.save)}
	f.inbox = [{"identity": friend, "payload": var_to_bytes(hello)}, {"identity": 999, "payload": var_to_bytes(hello)}, {"identity": friend, "payload": PackedByteArray([1, 2, 3])}]
	await process_frame
	check(p.them.keys() == [friend] and p.name_of(friend) == "Friend 2", "he greets back and is in the party; strangers and rubbish are not heard")
	f.lobby_chat_update.emit(500, friend, friend, 2)
	check(not p.together() and p.link != null, "he goes")
	p.leave()
	check(f.left == [500] and p.link == null, "and so does he himself")
	# he is invited
	f.lobby_invite.emit(friend, 600, 480)
	check(p.invites.size() == 1 and p.invites[0].name == "Friend 2", "an invitation comes")
	f.members[600] = [friend, f.getSteamID()]
	f.owner[600] = friend
	f.data["600 game"] = SteamLink.TAG
	f.data["600 version"] = "another"
	p.join(600)
	f.lobby_joined.emit(600, 0, false, 1)
	check(p.link == null and f.left.has(600), "another version of the game: he does not stay")
	f.data["600 version"] = Party.version()
	f.sent.clear()
	p.join(600)
	f.lobby_joined.emit(600, 0, false, 1)
	check(p.link is SteamLink and not p.mine() and p.owner_id() == friend and f.sent.size() == 1 and p.invites.is_empty(), "the same version: he is in, greets who is there, and the other owns the party")
	p.leave()
	f.data["700 game"] = "another game on 480"
	f.lobby_joined.emit(700, 0, false, 1)
	check(p.link == null and f.left.has(700), "and a lobby of another game is none of his")
	SteamLink.api = null
	g.queue_free()
	await process_frame
	SaveService.reset()
	print("FAILURES: %d" % fails)
	quit(1 if fails > 0 else 0)
