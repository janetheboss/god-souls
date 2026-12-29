class_name Link
extends RefCounted
## How bytes get from one player's computer to another's. What is in them is Party's affair. Two kinds: over Steam (SteamLink), and by address (WireLink: tests, one network).

signal came(id: int)             ## somebody else is there
signal gone(id: int)
signal shut(why: String)         ## it could not be opened, or it is over
const LARGEST := 262144          ## bytes; what is larger is thrown away unread

var me: int = 0                  ## who this is

func others() -> Array[int]: return []
## sure: it arrives, and in order; else it may be lost, and is on its way sooner.
func send(_to: int, _data: PackedByteArray, _sure: bool = true) -> void: pass
## What has come since: [[from, bytes], ...]
func poll() -> Array: return []
## Who opened it (Steam: who owns the lobby).
func first() -> int: return me
## May more come in?
func let_in(_on: bool) -> void: pass
func close() -> void: pass
