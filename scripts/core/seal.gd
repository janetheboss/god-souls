class_name Seal
extends RefCounted
## A save as it lies on the disk: packed, encrypted, and signed. Whoever changes a single letter of it breaks the signature, and it is not taken any more. The key lies in
## seal.txt beside project.godot: it is not in the repository, which others may read, and every build must have it (tools/make_build.md). Without it a game still works,
## with a key of its own, and cannot open or make what the real one takes.
## What this cannot do: the key is inside every copy of the game, so somebody who takes the program itself apart can find it.

const MAGIC := "DWS1"
const HEAD := 4 + 16           ## the four letters, and the chance the encryption begins with
const TAIL := 32               ## the signature
const MOST := 64 << 20         ## bytes a save may have unpacked

static var _key: PackedByteArray

static func key(what: String) -> PackedByteArray:
	if _key.is_empty():
		var said := FileAccess.get_file_as_string("res://seal.txt").strip_edges() if FileAccess.file_exists("res://seal.txt") else "a copy without a seal"
		_key = (said + MAGIC + "the river remembers").sha256_buffer()
	return (_key.hex_encode() + what).sha256_buffer()

static func shut(words: String) -> PackedByteArray:
	var plain := words.to_utf8_buffer()
	var long := PackedByteArray([0, 0, 0, 0])
	long.encode_u32(0, plain.size())
	var body := long + plain.compress(FileAccess.COMPRESSION_ZSTD)
	var pad := 16 - body.size() % 16
	for i in pad: body.append(pad)
	var iv := Crypto.new().generate_random_bytes(16)
	var aes := AESContext.new()
	aes.start(AESContext.MODE_CBC_ENCRYPT, key("hide"), iv)
	var out := MAGIC.to_ascii_buffer() + iv + aes.update(body)
	aes.finish()
	return out + Crypto.new().hmac_digest(HashingContext.HASH_SHA256, key("sign"), out)

static func is_one(b: PackedByteArray) -> bool: return b.size() >= 4 and b.slice(0, 4).get_string_from_ascii() == MAGIC

## "" if it is not whole, or not ours.
static func open(b: PackedByteArray) -> String:
	if not is_one(b) or b.size() < HEAD + 16 + TAIL or (b.size() - HEAD - TAIL) % 16 != 0: return ""
	var signed := b.slice(0, b.size() - TAIL)
	if not Crypto.new().constant_time_compare(Crypto.new().hmac_digest(HashingContext.HASH_SHA256, key("sign"), signed), b.slice(b.size() - TAIL)): return ""
	var aes := AESContext.new()
	aes.start(AESContext.MODE_CBC_DECRYPT, key("hide"), signed.slice(4, HEAD))
	var body := aes.update(signed.slice(HEAD))
	aes.finish()
	var long := body.decode_u32(0)
	if long > MOST: return ""
	return body.slice(4, body.size() - body[-1]).decompress(long, FileAccess.COMPRESSION_ZSTD).get_string_from_utf8()
