class_name InviteCode
extends RefCounted

## Sinh mã mời cá nhân 6 ký tự cho INKBAY.
##
## Quy tắc: đúng 6 ký tự, luôn có ít nhất 1 chữ hoa (A-Z), 1 chữ thường (a-z)
## và 1 chữ số (0-9). Ba ký tự còn lại lấy từ toàn bộ bảng 62 ký tự, sau đó
## xáo trộn bằng Fisher-Yates trên nguồn ngẫu nhiên an toàn (Crypto).
## Mã là case-sensitive: "Kx7Qm2" và "kx7qm2" là hai mã khác nhau.
## Không in INK, không có token nền tảng: mã mời chỉ là định danh giới thiệu.

const LENGTH := 6
const UPPER := "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
const LOWER := "abcdefghijklmnopqrstuvwxyz"
const DIGITS := "0123456789"
const ALPHABET := UPPER + LOWER + DIGITS
const MAX_ATTEMPTS := 128
const FALLBACK_ATTEMPTS := 4096

static var _rng: RandomNumberGenerator = null


## Bộ sinh dùng chung, hạt giống lấy từ Crypto (không dùng time() làm nguồn).
static func rng() -> RandomNumberGenerator:
	if _rng != null:
		return _rng
	_rng = RandomNumberGenerator.new()
	var crypto := Crypto.new()
	var bytes := crypto.generate_random_bytes(8)
	var seed_value := 0
	for i in bytes.size():
		seed_value = (seed_value << 8) | int(bytes[i])
	_rng.seed = seed_value
	return _rng


static func random_code() -> String:
	var chars := PackedStringArray()
	chars.append(_pick(UPPER))
	chars.append(_pick(LOWER))
	chars.append(_pick(DIGITS))
	while chars.size() < LENGTH:
		chars.append(_pick(ALPHABET))
	return _shuffled(chars)


## Sinh mã cho tới khi is_taken trả về false. Trả về "" chỉ khi đã cạn số lần
## thử an toàn (thực tế không xảy ra với không gian 62^6 = 56,8 tỷ mã).
static func generate_unique(is_taken: Callable, max_attempts: int = MAX_ATTEMPTS) -> String:
	for i in max_attempts:
		var candidate := random_code()
		if not bool(is_taken.call(candidate)):
			return candidate
	var rotation := rng().randi_range(0, ALPHABET.length() - 1)
	for i in FALLBACK_ATTEMPTS:
		var candidate := _pattern(rotation + i)
		if is_valid(candidate) and not bool(is_taken.call(candidate)):
			return candidate
	return ""


static func is_valid(code: String) -> bool:
	if code.length() != LENGTH:
		return false
	var has_upper := false
	var has_lower := false
	var has_digit := false
	for i in LENGTH:
		var ch := code.substr(i, 1)
		if UPPER.contains(ch):
			has_upper = true
		elif LOWER.contains(ch):
			has_lower = true
		elif DIGITS.contains(ch):
			has_digit = true
		else:
			return false
	return has_upper and has_lower and has_digit


static func _pick(alphabet: String) -> String:
	return alphabet.substr(rng().randi_range(0, alphabet.length() - 1), 1)


static func _shuffled(chars: PackedStringArray) -> String:
	var out := chars.duplicate()
	var generator := rng()
	for i in range(out.size() - 1, 0, -1):
		var j := generator.randi_range(0, i)
		var swap := out[i]
		out[i] = out[j]
		out[j] = swap
	return "".join(out)


## Dự phòng có kiểm soát: mọi mã sinh ra đều có đủ 3 nhóm ký tự và đổi theo
## chỉ số, để vòng lặp dự phòng vẫn duyệt được những mã khác nhau.
static func _pattern(index: int) -> String:
	var i := absi(index)
	var chars := PackedStringArray()
	chars.append(UPPER[i % UPPER.length()])
	chars.append(LOWER[(i / 26) % LOWER.length()])
	chars.append(DIGITS[(i / (26 * 26)) % DIGITS.length()])
	chars.append(ALPHABET[(i * 7 + 3) % ALPHABET.length()])
	chars.append(ALPHABET[(i * 11 + 5) % ALPHABET.length()])
	chars.append(ALPHABET[(i * 13 + 9) % ALPHABET.length()])
	return _shuffled(chars)
