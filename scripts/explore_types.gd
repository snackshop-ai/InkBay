class_name ExploreTypes
extends RefCounted

## Hợp đồng dữ liệu dùng chung cho màn Khám phá và thẻ truyện 5 dòng.
## Kinh tế khép kín 100 INK = 1 Pi; lớp này không giữ state và không phát INK.

const INK_PER_PI := 100.0

const FORMAT_ALL := "all"
const FORMAT_NOVEL := "NOVEL"
const FORMAT_COMIC := "COMIC"

const ORIGIN_ORIGINAL := "ORIGINAL_CREATION"
const ORIGIN_WEB2 := "WEB2_SOURCE"

const GENRES := [
	"Tiên Hiệp / Huyền Huyễn",
	"Ngôn Tình / Lãng Mạn",
	"Hành Động / Phiêu Lưu",
	"Đô Thị / Đời Thường",
	"Trinh Thám / Kinh Dị",
	"Khoa Huyễn / Hệ Thống",
	"Lịch Sử / Kiếm Hiệp",
	"Hài Hước / Đời Vui"
]

const DEFAULT_GENRE := "Đô Thị / Đời Thường"

## Khóa đã hạ chữ thường để so khớp genre gốc và tag cũ.
const GENRE_ALIASES := {
	"tiên hiệp": 0,
	"huyền huyễn": 0,
	"tiên hiệp / huyền huyễn": 0,
	"kỳ ảo": 0,
	"huyền bí": 0,
	"fantasy": 0,
	"tu tiên": 0,
	"ngôn tình": 1,
	"lãng mạn": 1,
	"ngôn tình / lãng mạn": 1,
	"romance": 1,
	"tình cảm": 1,
	"hành động": 2,
	"phiêu lưu": 2,
	"hành động / phiêu lưu": 2,
	"action": 2,
	"adventure": 2,
	"đô thị": 3,
	"đời thường": 3,
	"đô thị / đời thường": 3,
	"slice of life": 3,
	"trinh thám": 4,
	"kinh dị": 4,
	"trinh thám / kinh dị": 4,
	"bí ẩn": 4,
	"mystery": 4,
	"khoa học viễn tưởng": 5,
	"khoa huyễn": 5,
	"hệ thống": 5,
	"khoa huyễn / hệ thống": 5,
	"sci-fi": 5,
	"lịch sử": 6,
	"kiếm hiệp": 6,
	"lịch sử / kiếm hiệp": 6,
	"cổ trang": 6,
	"giang hồ": 6,
	"hài hước": 7,
	"đời vui": 7,
	"hài hước / đời vui": 7,
	"hài": 7
}


static func genre_index(value: String) -> int:
	var key := value.strip_edges().to_lower()
	if key.is_empty():
		return -1
	if GENRE_ALIASES.has(key):
		return int(GENRE_ALIASES[key])
	for alias in GENRE_ALIASES.keys():
		if key.contains(str(alias)):
			return int(GENRE_ALIASES[alias])
	return -1


static func genre_at(index: int) -> String:
	if index < 0 or index >= GENRES.size():
		return DEFAULT_GENRE
	return str(GENRES[index])


static func format_label(value: String) -> String:
	return FORMAT_COMIC if value == FORMAT_COMIC else FORMAT_NOVEL


static func origin_label(value: String) -> String:
	return "Nguồn Web2" if value == ORIGIN_WEB2 else "Tự sáng tác"


static func translation_label(count: int) -> String:
	return "%d bản dịch" % maxi(0, count)


static func pi_from_ink(ink: float) -> float:
	return maxf(0.0, ink) / INK_PER_PI

