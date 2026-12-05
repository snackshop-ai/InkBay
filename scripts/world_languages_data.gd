class_name WorldLanguagesData
extends RefCounted

# Sinh từ webapp/exam/src/worldLanguages/worldLanguagesCatalog.ts.
# Chạy lại: node webapp/exam/scripts/export-godot-bank.mjs


const LANGUAGES := [
 {
  "code": "en",
  "bcp47": "en",
  "en": "English",
  "native": "English",
  "vi": "Tiếng Anh",
  "script": "Latin",
  "dir": "ltr",
  "flag": "🇬🇧",
  "has_ui": true,
  "aliases": [
   "english",
   "eng",
   "anh",
   "tieng anh"
  ]
 },
 {
  "code": "vi",
  "bcp47": "vi",
  "en": "Vietnamese",
  "native": "Tiếng Việt",
  "vi": "Tiếng Việt",
  "script": "Latin",
  "dir": "ltr",
  "flag": "🇻🇳",
  "has_ui": true,
  "aliases": [
   "vietnamese",
   "viet",
   "viet nam",
   "tieng viet",
   "vie",
   "vn"
  ]
 },
 {
  "code": "ja",
  "bcp47": "ja",
  "en": "Japanese",
  "native": "日本語",
  "vi": "Tiếng Nhật",
  "script": "Kanji / Hiragana / Katakana",
  "dir": "ltr",
  "flag": "🇯🇵",
  "has_ui": false,
  "aliases": [
   "japanese",
   "nihongo",
   "jp",
   "nhat",
   "tieng nhat"
  ]
 },
 {
  "code": "ko",
  "bcp47": "ko",
  "en": "Korean",
  "native": "한국어",
  "vi": "Tiếng Hàn",
  "script": "Hangul",
  "dir": "ltr",
  "flag": "🇰🇷",
  "has_ui": false,
  "aliases": [
   "korean",
   "hangugo",
   "kr",
   "han",
   "tieng han"
  ]
 },
 {
  "code": "zh",
  "bcp47": "zh-Hans",
  "en": "Chinese",
  "native": "中文",
  "vi": "Tiếng Trung",
  "script": "Han (Simplified)",
  "dir": "ltr",
  "flag": "🇨🇳",
  "has_ui": false,
  "aliases": [
   "chinese",
   "mandarin",
   "zhongwen",
   "trung",
   "tieng trung",
   "zh-cn"
  ]
 },
 {
  "code": "es",
  "bcp47": "es",
  "en": "Spanish",
  "native": "Español",
  "vi": "Tiếng Tây Ban Nha",
  "script": "Latin",
  "dir": "ltr",
  "flag": "🇪🇸",
  "has_ui": false,
  "aliases": [
   "spanish",
   "castellano",
   "espanol",
   "tay ban nha"
  ]
 },
 {
  "code": "fr",
  "bcp47": "fr",
  "en": "French",
  "native": "Français",
  "vi": "Tiếng Pháp",
  "script": "Latin",
  "dir": "ltr",
  "flag": "🇫🇷",
  "has_ui": false,
  "aliases": [
   "french",
   "francais",
   "phap",
   "tieng phap"
  ]
 },
 {
  "code": "de",
  "bcp47": "de",
  "en": "German",
  "native": "Deutsch",
  "vi": "Tiếng Đức",
  "script": "Latin",
  "dir": "ltr",
  "flag": "🇩🇪",
  "has_ui": false,
  "aliases": [
   "german",
   "deutsch",
   "duc",
   "tieng duc"
  ]
 },
 {
  "code": "it",
  "bcp47": "it",
  "en": "Italian",
  "native": "Italiano",
  "vi": "Tiếng Ý",
  "script": "Latin",
  "dir": "ltr",
  "flag": "🇮🇹",
  "has_ui": false,
  "aliases": [
   "italian",
   "italiano",
   "y",
   "tieng y"
  ]
 },
 {
  "code": "pt",
  "bcp47": "pt",
  "en": "Portuguese",
  "native": "Português",
  "vi": "Tiếng Bồ Đào Nha",
  "script": "Latin",
  "dir": "ltr",
  "flag": "🇵🇹",
  "has_ui": false,
  "aliases": [
   "portuguese",
   "portugues",
   "bo dao nha",
   "brazil"
  ]
 },
 {
  "code": "ru",
  "bcp47": "ru",
  "en": "Russian",
  "native": "Русский",
  "vi": "Tiếng Nga",
  "script": "Cyrillic",
  "dir": "ltr",
  "flag": "🇷🇺",
  "has_ui": false,
  "aliases": [
   "russian",
   "russkiy",
   "nga",
   "tieng nga"
  ]
 },
 {
  "code": "uk",
  "bcp47": "uk",
  "en": "Ukrainian",
  "native": "Українська",
  "vi": "Tiếng Ukraina",
  "script": "Cyrillic",
  "dir": "ltr",
  "flag": "🇺🇦",
  "has_ui": false,
  "aliases": [
   "ukrainian",
   "ukraina"
  ]
 },
 {
  "code": "pl",
  "bcp47": "pl",
  "en": "Polish",
  "native": "Polski",
  "vi": "Tiếng Ba Lan",
  "script": "Latin",
  "dir": "ltr",
  "flag": "🇵🇱",
  "has_ui": false,
  "aliases": [
   "polish",
   "polski",
   "ba lan"
  ]
 },
 {
  "code": "cs",
  "bcp47": "cs",
  "en": "Czech",
  "native": "Čeština",
  "vi": "Tiếng Séc",
  "script": "Latin",
  "dir": "ltr",
  "flag": "🇨🇿",
  "has_ui": false,
  "aliases": [
   "czech",
   "cestina",
   "sec"
  ]
 },
 {
  "code": "sk",
  "bcp47": "sk",
  "en": "Slovak",
  "native": "Slovenčina",
  "vi": "Tiếng Slovakia",
  "script": "Latin",
  "dir": "ltr",
  "flag": "🇸🇰",
  "has_ui": false,
  "aliases": [
   "slovak",
   "slovencina"
  ]
 },
 {
  "code": "sl",
  "bcp47": "sl",
  "en": "Slovenian",
  "native": "Slovenščina",
  "vi": "Tiếng Slovenia",
  "script": "Latin",
  "dir": "ltr",
  "flag": "🇸🇮",
  "has_ui": false,
  "aliases": [
   "slovenian",
   "slovenscina"
  ]
 },
 {
  "code": "hr",
  "bcp47": "hr",
  "en": "Croatian",
  "native": "Hrvatski",
  "vi": "Tiếng Croatia",
  "script": "Latin",
  "dir": "ltr",
  "flag": "🇭🇷",
  "has_ui": false,
  "aliases": [
   "croatian",
   "hrvatski"
  ]
 },
 {
  "code": "sr",
  "bcp47": "sr-Cyrl",
  "en": "Serbian",
  "native": "Српски",
  "vi": "Tiếng Serbia",
  "script": "Cyrillic / Latin",
  "dir": "ltr",
  "flag": "🇷🇸",
  "has_ui": false,
  "aliases": [
   "serbian",
   "srpski"
  ]
 },
 {
  "code": "bs",
  "bcp47": "bs",
  "en": "Bosnian",
  "native": "Bosanski",
  "vi": "Tiếng Bosnia",
  "script": "Latin",
  "dir": "ltr",
  "flag": "🇧🇦",
  "has_ui": false,
  "aliases": [
   "bosnian",
   "bosanski"
  ]
 },
 {
  "code": "bg",
  "bcp47": "bg",
  "en": "Bulgarian",
  "native": "Български",
  "vi": "Tiếng Bulgaria",
  "script": "Cyrillic",
  "dir": "ltr",
  "flag": "🇧🇬",
  "has_ui": false,
  "aliases": [
   "bulgarian",
   "balgarski"
  ]
 },
 {
  "code": "ro",
  "bcp47": "ro",
  "en": "Romanian",
  "native": "Română",
  "vi": "Tiếng Romania",
  "script": "Latin",
  "dir": "ltr",
  "flag": "🇷🇴",
  "has_ui": false,
  "aliases": [
   "romanian",
   "romana"
  ]
 },
 {
  "code": "hu",
  "bcp47": "hu",
  "en": "Hungarian",
  "native": "Magyar",
  "vi": "Tiếng Hungary",
  "script": "Latin",
  "dir": "ltr",
  "flag": "🇭🇺",
  "has_ui": false,
  "aliases": [
   "hungarian",
   "magyar"
  ]
 },
 {
  "code": "el",
  "bcp47": "el",
  "en": "Greek",
  "native": "Ελληνικά",
  "vi": "Tiếng Hy Lạp",
  "script": "Greek",
  "dir": "ltr",
  "flag": "🇬🇷",
  "has_ui": false,
  "aliases": [
   "greek",
   "ellinika",
   "hy lap"
  ]
 },
 {
  "code": "tr",
  "bcp47": "tr",
  "en": "Turkish",
  "native": "Türkçe",
  "vi": "Tiếng Thổ Nhĩ Kỳ",
  "script": "Latin",
  "dir": "ltr",
  "flag": "🇹🇷",
  "has_ui": false,
  "aliases": [
   "turkish",
   "turkce",
   "tho nhi ky"
  ]
 },
 {
  "code": "nl",
  "bcp47": "nl",
  "en": "Dutch",
  "native": "Nederlands",
  "vi": "Tiếng Hà Lan",
  "script": "Latin",
  "dir": "ltr",
  "flag": "🇳🇱",
  "has_ui": false,
  "aliases": [
   "dutch",
   "nederlands",
   "ha lan"
  ]
 },
 {
  "code": "sv",
  "bcp47": "sv",
  "en": "Swedish",
  "native": "Svenska",
  "vi": "Tiếng Thụy Điển",
  "script": "Latin",
  "dir": "ltr",
  "flag": "🇸🇪",
  "has_ui": false,
  "aliases": [
   "swedish",
   "svenska",
   "thuy dien"
  ]
 },
 {
  "code": "no",
  "bcp47": "nb",
  "en": "Norwegian",
  "native": "Norsk",
  "vi": "Tiếng Na Uy",
  "script": "Latin",
  "dir": "ltr",
  "flag": "🇳🇴",
  "has_ui": false,
  "aliases": [
   "norwegian",
   "norsk",
   "na uy"
  ]
 },
 {
  "code": "da",
  "bcp47": "da",
  "en": "Danish",
  "native": "Dansk",
  "vi": "Tiếng Đan Mạch",
  "script": "Latin",
  "dir": "ltr",
  "flag": "🇩🇰",
  "has_ui": false,
  "aliases": [
   "danish",
   "dansk",
   "dan mach"
  ]
 },
 {
  "code": "fi",
  "bcp47": "fi",
  "en": "Finnish",
  "native": "Suomi",
  "vi": "Tiếng Phần Lan",
  "script": "Latin",
  "dir": "ltr",
  "flag": "🇫🇮",
  "has_ui": false,
  "aliases": [
   "finnish",
   "suomi",
   "phan lan"
  ]
 },
 {
  "code": "is",
  "bcp47": "is",
  "en": "Icelandic",
  "native": "Íslenska",
  "vi": "Tiếng Iceland",
  "script": "Latin",
  "dir": "ltr",
  "flag": "🇮🇸",
  "has_ui": false,
  "aliases": [
   "icelandic",
   "islenska"
  ]
 },
 {
  "code": "et",
  "bcp47": "et",
  "en": "Estonian",
  "native": "Eesti",
  "vi": "Tiếng Estonia",
  "script": "Latin",
  "dir": "ltr",
  "flag": "🇪🇪",
  "has_ui": false,
  "aliases": [
   "estonian",
   "eesti"
  ]
 },
 {
  "code": "lv",
  "bcp47": "lv",
  "en": "Latvian",
  "native": "Latviešu",
  "vi": "Tiếng Latvia",
  "script": "Latin",
  "dir": "ltr",
  "flag": "🇱🇻",
  "has_ui": false,
  "aliases": [
   "latvian",
   "latviesu"
  ]
 },
 {
  "code": "lt",
  "bcp47": "lt",
  "en": "Lithuanian",
  "native": "Lietuvių",
  "vi": "Tiếng Litva",
  "script": "Latin",
  "dir": "ltr",
  "flag": "🇱🇹",
  "has_ui": false,
  "aliases": [
   "lithuanian",
   "lietuviu"
  ]
 },
 {
  "code": "ga",
  "bcp47": "ga",
  "en": "Irish",
  "native": "Gaeilge",
  "vi": "Tiếng Ireland",
  "script": "Latin",
  "dir": "ltr",
  "flag": "🇮🇪",
  "has_ui": false,
  "aliases": [
   "irish",
   "gaeilge"
  ]
 },
 {
  "code": "cy",
  "bcp47": "cy",
  "en": "Welsh",
  "native": "Cymraeg",
  "vi": "Tiếng Wales",
  "script": "Latin",
  "dir": "ltr",
  "flag": "🏴",
  "has_ui": false,
  "aliases": [
   "welsh",
   "cymraeg"
  ]
 },
 {
  "code": "gd",
  "bcp47": "gd",
  "en": "Scottish Gaelic",
  "native": "Gàidhlig",
  "vi": "Tiếng Gaelic Scotland",
  "script": "Latin",
  "dir": "ltr",
  "flag": "🏴",
  "has_ui": false,
  "aliases": [
   "gaelic",
   "gaidhlig"
  ]
 },
 {
  "code": "mt",
  "bcp47": "mt",
  "en": "Maltese",
  "native": "Malti",
  "vi": "Tiếng Malta",
  "script": "Latin",
  "dir": "ltr",
  "flag": "🇲🇹",
  "has_ui": false,
  "aliases": [
   "maltese",
   "malti"
  ]
 },
 {
  "code": "sq",
  "bcp47": "sq",
  "en": "Albanian",
  "native": "Shqip",
  "vi": "Tiếng Albania",
  "script": "Latin",
  "dir": "ltr",
  "flag": "🇦🇱",
  "has_ui": false,
  "aliases": [
   "albanian",
   "shqip"
  ]
 },
 {
  "code": "mk",
  "bcp47": "mk",
  "en": "Macedonian",
  "native": "Македонски",
  "vi": "Tiếng Macedonia",
  "script": "Cyrillic",
  "dir": "ltr",
  "flag": "🇲🇰",
  "has_ui": false,
  "aliases": [
   "macedonian",
   "makedonski"
  ]
 },
 {
  "code": "be",
  "bcp47": "be",
  "en": "Belarusian",
  "native": "Беларуская",
  "vi": "Tiếng Belarus",
  "script": "Cyrillic",
  "dir": "ltr",
  "flag": "🇧🇾",
  "has_ui": false,
  "aliases": [
   "belarusian",
   "belaruskaya"
  ]
 },
 {
  "code": "hy",
  "bcp47": "hy",
  "en": "Armenian",
  "native": "Հայերեն",
  "vi": "Tiếng Armenia",
  "script": "Armenian",
  "dir": "ltr",
  "flag": "🇦🇲",
  "has_ui": false,
  "aliases": [
   "armenian",
   "hayeren"
  ]
 },
 {
  "code": "ka",
  "bcp47": "ka",
  "en": "Georgian",
  "native": "ქართული",
  "vi": "Tiếng Gruzia",
  "script": "Georgian",
  "dir": "ltr",
  "flag": "🇬🇪",
  "has_ui": false,
  "aliases": [
   "georgian",
   "kartuli",
   "gruzia"
  ]
 },
 {
  "code": "az",
  "bcp47": "az",
  "en": "Azerbaijani",
  "native": "Azərbaycan dili",
  "vi": "Tiếng Azerbaijan",
  "script": "Latin",
  "dir": "ltr",
  "flag": "🇦🇿",
  "has_ui": false,
  "aliases": [
   "azerbaijani",
   "azerbaycan"
  ]
 },
 {
  "code": "kk",
  "bcp47": "kk",
  "en": "Kazakh",
  "native": "Қазақ тілі",
  "vi": "Tiếng Kazakhstan",
  "script": "Cyrillic",
  "dir": "ltr",
  "flag": "🇰🇿",
  "has_ui": false,
  "aliases": [
   "kazakh",
   "qazaq"
  ]
 },
 {
  "code": "ky",
  "bcp47": "ky",
  "en": "Kyrgyz",
  "native": "Кыргызча",
  "vi": "Tiếng Kyrgyz",
  "script": "Cyrillic",
  "dir": "ltr",
  "flag": "🇰🇬",
  "has_ui": false,
  "aliases": [
   "kyrgyz",
   "kyrgyzcha"
  ]
 },
 {
  "code": "uz",
  "bcp47": "uz",
  "en": "Uzbek",
  "native": "Oʻzbekcha",
  "vi": "Tiếng Uzbek",
  "script": "Latin",
  "dir": "ltr",
  "flag": "🇺🇿",
  "has_ui": false,
  "aliases": [
   "uzbek",
   "ozbek"
  ]
 },
 {
  "code": "tk",
  "bcp47": "tk",
  "en": "Turkmen",
  "native": "Türkmençe",
  "vi": "Tiếng Turkmen",
  "script": "Latin",
  "dir": "ltr",
  "flag": "🇹🇲",
  "has_ui": false,
  "aliases": [
   "turkmen",
   "turkmenche"
  ]
 },
 {
  "code": "tg",
  "bcp47": "tg",
  "en": "Tajik",
  "native": "Тоҷикӣ",
  "vi": "Tiếng Tajik",
  "script": "Cyrillic",
  "dir": "ltr",
  "flag": "🇹🇯",
  "has_ui": false,
  "aliases": [
   "tajik",
   "tojiki"
  ]
 },
 {
  "code": "mn",
  "bcp47": "mn",
  "en": "Mongolian",
  "native": "Монгол",
  "vi": "Tiếng Mông Cổ",
  "script": "Cyrillic",
  "dir": "ltr",
  "flag": "🇲🇳",
  "has_ui": false,
  "aliases": [
   "mongolian",
   "mongol"
  ]
 },
 {
  "code": "fa",
  "bcp47": "fa",
  "en": "Persian",
  "native": "فارسی",
  "vi": "Tiếng Ba Tư",
  "script": "Arabic",
  "dir": "rtl",
  "flag": "🇮🇷",
  "has_ui": false,
  "aliases": [
   "persian",
   "farsi",
   "ba tu"
  ]
 },
 {
  "code": "ar",
  "bcp47": "ar",
  "en": "Arabic",
  "native": "العربية",
  "vi": "Tiếng Ả Rập",
  "script": "Arabic",
  "dir": "rtl",
  "flag": "🇸🇦",
  "has_ui": false,
  "aliases": [
   "arabic",
   "arabi",
   "a rap"
  ]
 },
 {
  "code": "he",
  "bcp47": "he",
  "en": "Hebrew",
  "native": "עברית",
  "vi": "Tiếng Do Thái",
  "script": "Hebrew",
  "dir": "rtl",
  "flag": "🇮🇱",
  "has_ui": false,
  "aliases": [
   "hebrew",
   "ivrit",
   "do thai"
  ]
 },
 {
  "code": "ur",
  "bcp47": "ur",
  "en": "Urdu",
  "native": "اردو",
  "vi": "Tiếng Urdu",
  "script": "Arabic",
  "dir": "rtl",
  "flag": "🇵🇰",
  "has_ui": false,
  "aliases": [
   "urdu"
  ]
 },
 {
  "code": "hi",
  "bcp47": "hi",
  "en": "Hindi",
  "native": "हिन्दी",
  "vi": "Tiếng Hindi",
  "script": "Devanagari",
  "dir": "ltr",
  "flag": "🇮🇳",
  "has_ui": false,
  "aliases": [
   "hindi",
   "an do"
  ]
 },
 {
  "code": "bn",
  "bcp47": "bn",
  "en": "Bengali",
  "native": "বাংলা",
  "vi": "Tiếng Bengal",
  "script": "Bengali",
  "dir": "ltr",
  "flag": "🇧🇩",
  "has_ui": false,
  "aliases": [
   "bengali",
   "bangla"
  ]
 },
 {
  "code": "pa",
  "bcp47": "pa",
  "en": "Punjabi",
  "native": "ਪੰਜਾਬੀ",
  "vi": "Tiếng Punjab",
  "script": "Gurmukhi",
  "dir": "ltr",
  "flag": "🇮🇳",
  "has_ui": false,
  "aliases": [
   "punjabi",
   "gurmukhi"
  ]
 },
 {
  "code": "gu",
  "bcp47": "gu",
  "en": "Gujarati",
  "native": "ગુજરાતી",
  "vi": "Tiếng Gujarat",
  "script": "Gujarati",
  "dir": "ltr",
  "flag": "🇮🇳",
  "has_ui": false,
  "aliases": [
   "gujarati"
  ]
 },
 {
  "code": "mr",
  "bcp47": "mr",
  "en": "Marathi",
  "native": "मराठी",
  "vi": "Tiếng Marathi",
  "script": "Devanagari",
  "dir": "ltr",
  "flag": "🇮🇳",
  "has_ui": false,
  "aliases": [
   "marathi"
  ]
 },
 {
  "code": "ta",
  "bcp47": "ta",
  "en": "Tamil",
  "native": "தமிழ்",
  "vi": "Tiếng Tamil",
  "script": "Tamil",
  "dir": "ltr",
  "flag": "🇮🇳",
  "has_ui": false,
  "aliases": [
   "tamil"
  ]
 },
 {
  "code": "te",
  "bcp47": "te",
  "en": "Telugu",
  "native": "తెలుగు",
  "vi": "Tiếng Telugu",
  "script": "Telugu",
  "dir": "ltr",
  "flag": "🇮🇳",
  "has_ui": false,
  "aliases": [
   "telugu"
  ]
 },
 {
  "code": "kn",
  "bcp47": "kn",
  "en": "Kannada",
  "native": "ಕನ್ನಡ",
  "vi": "Tiếng Kannada",
  "script": "Kannada",
  "dir": "ltr",
  "flag": "🇮🇳",
  "has_ui": false,
  "aliases": [
   "kannada"
  ]
 },
 {
  "code": "ml",
  "bcp47": "ml",
  "en": "Malayalam",
  "native": "മലയാളം",
  "vi": "Tiếng Malayalam",
  "script": "Malayalam",
  "dir": "ltr",
  "flag": "🇮🇳",
  "has_ui": false,
  "aliases": [
   "malayalam"
  ]
 },
 {
  "code": "si",
  "bcp47": "si",
  "en": "Sinhala",
  "native": "සිංහල",
  "vi": "Tiếng Sinhala",
  "script": "Sinhala",
  "dir": "ltr",
  "flag": "🇱🇰",
  "has_ui": false,
  "aliases": [
   "sinhala",
   "sinhalese"
  ]
 },
 {
  "code": "ne",
  "bcp47": "ne",
  "en": "Nepali",
  "native": "नेपाली",
  "vi": "Tiếng Nepal",
  "script": "Devanagari",
  "dir": "ltr",
  "flag": "🇳🇵",
  "has_ui": false,
  "aliases": [
   "nepali",
   "nepal"
  ]
 },
 {
  "code": "as",
  "bcp47": "as",
  "en": "Assamese",
  "native": "অসমীয়া",
  "vi": "Tiếng Assam",
  "script": "Bengali",
  "dir": "ltr",
  "flag": "🇮🇳",
  "has_ui": false,
  "aliases": [
   "assamese",
   "asamiya"
  ]
 },
 {
  "code": "or",
  "bcp47": "or",
  "en": "Odia",
  "native": "ଓଡ଼ିଆ",
  "vi": "Tiếng Odia",
  "script": "Odia",
  "dir": "ltr",
  "flag": "🇮🇳",
  "has_ui": false,
  "aliases": [
   "odia",
   "oriya"
  ]
 },
 {
  "code": "sd",
  "bcp47": "sd",
  "en": "Sindhi",
  "native": "سنڌي",
  "vi": "Tiếng Sindhi",
  "script": "Arabic",
  "dir": "rtl",
  "flag": "🇵🇰",
  "has_ui": false,
  "aliases": [
   "sindhi"
  ]
 },
 {
  "code": "ps",
  "bcp47": "ps",
  "en": "Pashto",
  "native": "پښتو",
  "vi": "Tiếng Pashto",
  "script": "Arabic",
  "dir": "rtl",
  "flag": "🇦🇫",
  "has_ui": false,
  "aliases": [
   "pashto",
   "pushto"
  ]
 },
 {
  "code": "ku",
  "bcp47": "ku",
  "en": "Kurdish",
  "native": "Kurdî",
  "vi": "Tiếng Kurd",
  "script": "Latin",
  "dir": "ltr",
  "flag": "🏴",
  "has_ui": false,
  "aliases": [
   "kurdish",
   "kurmanji"
  ]
 },
 {
  "code": "ckb",
  "bcp47": "ckb",
  "en": "Central Kurdish",
  "native": "کوردی",
  "vi": "Tiếng Kurd miền Trung",
  "script": "Arabic",
  "dir": "rtl",
  "flag": "🏴",
  "has_ui": false,
  "aliases": [
   "sorani",
   "kurdish sorani"
  ]
 },
 {
  "code": "th",
  "bcp47": "th",
  "en": "Thai",
  "native": "ไทย",
  "vi": "Tiếng Thái",
  "script": "Thai",
  "dir": "ltr",
  "flag": "🇹🇭",
  "has_ui": false,
  "aliases": [
   "thai",
   "thai lan"
  ]
 },
 {
  "code": "lo",
  "bcp47": "lo",
  "en": "Lao",
  "native": "ລາວ",
  "vi": "Tiếng Lào",
  "script": "Lao",
  "dir": "ltr",
  "flag": "🇱🇦",
  "has_ui": false,
  "aliases": [
   "lao",
   "lao"
  ]
 },
 {
  "code": "km",
  "bcp47": "km",
  "en": "Khmer",
  "native": "ខ្មែរ",
  "vi": "Tiếng Khmer",
  "script": "Khmer",
  "dir": "ltr",
  "flag": "🇰🇭",
  "has_ui": false,
  "aliases": [
   "khmer",
   "cambodian"
  ]
 },
 {
  "code": "my",
  "bcp47": "my",
  "en": "Burmese",
  "native": "မြန်မာ",
  "vi": "Tiếng Miến Điện",
  "script": "Myanmar",
  "dir": "ltr",
  "flag": "🇲🇲",
  "has_ui": false,
  "aliases": [
   "burmese",
   "myanmar"
  ]
 },
 {
  "code": "ms",
  "bcp47": "ms",
  "en": "Malay",
  "native": "Bahasa Melayu",
  "vi": "Tiếng Mã Lai",
  "script": "Latin",
  "dir": "ltr",
  "flag": "🇲🇾",
  "has_ui": false,
  "aliases": [
   "malay",
   "bahasa melayu",
   "ma lai"
  ]
 },
 {
  "code": "id",
  "bcp47": "id",
  "en": "Indonesian",
  "native": "Bahasa Indonesia",
  "vi": "Tiếng Indonesia",
  "script": "Latin",
  "dir": "ltr",
  "flag": "🇮🇩",
  "has_ui": false,
  "aliases": [
   "indonesian",
   "bahasa indonesia"
  ]
 },
 {
  "code": "tl",
  "bcp47": "fil",
  "en": "Filipino",
  "native": "Filipino",
  "vi": "Tiếng Philippines",
  "script": "Latin",
  "dir": "ltr",
  "flag": "🇵🇭",
  "has_ui": false,
  "aliases": [
   "filipino",
   "tagalog",
   "philippines"
  ]
 },
 {
  "code": "jv",
  "bcp47": "jv",
  "en": "Javanese",
  "native": "Basa Jawa",
  "vi": "Tiếng Java",
  "script": "Latin",
  "dir": "ltr",
  "flag": "🇮🇩",
  "has_ui": false,
  "aliases": [
   "javanese",
   "jawa"
  ]
 },
 {
  "code": "su",
  "bcp47": "su",
  "en": "Sundanese",
  "native": "Basa Sunda",
  "vi": "Tiếng Sunda",
  "script": "Latin",
  "dir": "ltr",
  "flag": "🇮🇩",
  "has_ui": false,
  "aliases": [
   "sundanese",
   "sunda"
  ]
 },
 {
  "code": "sw",
  "bcp47": "sw",
  "en": "Swahili",
  "native": "Kiswahili",
  "vi": "Tiếng Swahili",
  "script": "Latin",
  "dir": "ltr",
  "flag": "🇰🇪",
  "has_ui": false,
  "aliases": [
   "swahili",
   "kiswahili"
  ]
 },
 {
  "code": "am",
  "bcp47": "am",
  "en": "Amharic",
  "native": "አማርኛ",
  "vi": "Tiếng Amharic",
  "script": "Ethiopic",
  "dir": "ltr",
  "flag": "🇪🇹",
  "has_ui": false,
  "aliases": [
   "amharic",
   "amarigna"
  ]
 },
 {
  "code": "so",
  "bcp47": "so",
  "en": "Somali",
  "native": "Soomaali",
  "vi": "Tiếng Somali",
  "script": "Latin",
  "dir": "ltr",
  "flag": "🇸🇴",
  "has_ui": false,
  "aliases": [
   "somali",
   "soomaali"
  ]
 },
 {
  "code": "yo",
  "bcp47": "yo",
  "en": "Yoruba",
  "native": "Yorùbá",
  "vi": "Tiếng Yoruba",
  "script": "Latin",
  "dir": "ltr",
  "flag": "🇳🇬",
  "has_ui": false,
  "aliases": [
   "yoruba"
  ]
 },
 {
  "code": "ig",
  "bcp47": "ig",
  "en": "Igbo",
  "native": "Igbo",
  "vi": "Tiếng Igbo",
  "script": "Latin",
  "dir": "ltr",
  "flag": "🇳🇬",
  "has_ui": false,
  "aliases": [
   "igbo"
  ]
 },
 {
  "code": "ha",
  "bcp47": "ha",
  "en": "Hausa",
  "native": "Hausa",
  "vi": "Tiếng Hausa",
  "script": "Latin",
  "dir": "ltr",
  "flag": "🇳🇬",
  "has_ui": false,
  "aliases": [
   "hausa"
  ]
 },
 {
  "code": "zu",
  "bcp47": "zu",
  "en": "Zulu",
  "native": "isiZulu",
  "vi": "Tiếng Zulu",
  "script": "Latin",
  "dir": "ltr",
  "flag": "🇿🇦",
  "has_ui": false,
  "aliases": [
   "zulu",
   "isizulu"
  ]
 },
 {
  "code": "af",
  "bcp47": "af",
  "en": "Afrikaans",
  "native": "Afrikaans",
  "vi": "Tiếng Afrikaans",
  "script": "Latin",
  "dir": "ltr",
  "flag": "🇿🇦",
  "has_ui": false,
  "aliases": [
   "afrikaans"
  ]
 },
 {
  "code": "xh",
  "bcp47": "xh",
  "en": "Xhosa",
  "native": "isiXhosa",
  "vi": "Tiếng Xhosa",
  "script": "Latin",
  "dir": "ltr",
  "flag": "🇿🇦",
  "has_ui": false,
  "aliases": [
   "xhosa",
   "isixhosa"
  ]
 },
 {
  "code": "st",
  "bcp47": "st",
  "en": "Sesotho",
  "native": "Sesotho",
  "vi": "Tiếng Sesotho",
  "script": "Latin",
  "dir": "ltr",
  "flag": "🇱🇸",
  "has_ui": false,
  "aliases": [
   "sesotho",
   "sotho"
  ]
 },
 {
  "code": "mg",
  "bcp47": "mg",
  "en": "Malagasy",
  "native": "Malagasy",
  "vi": "Tiếng Malagasy",
  "script": "Latin",
  "dir": "ltr",
  "flag": "🇲🇬",
  "has_ui": false,
  "aliases": [
   "malagasy"
  ]
 },
 {
  "code": "rw",
  "bcp47": "rw",
  "en": "Kinyarwanda",
  "native": "Ikinyarwanda",
  "vi": "Tiếng Kinyarwanda",
  "script": "Latin",
  "dir": "ltr",
  "flag": "🇷🇼",
  "has_ui": false,
  "aliases": [
   "kinyarwanda",
   "rwanda"
  ]
 },
 {
  "code": "eo",
  "bcp47": "eo",
  "en": "Esperanto",
  "native": "Esperanto",
  "vi": "Tiếng Quốc tế ngữ",
  "script": "Latin",
  "dir": "ltr",
  "flag": "🌍",
  "has_ui": false,
  "aliases": [
   "esperanto",
   "quoc te ngu"
  ]
 },
 {
  "code": "la",
  "bcp47": "la",
  "en": "Latin",
  "native": "Latina",
  "vi": "Tiếng Latinh",
  "script": "Latin",
  "dir": "ltr",
  "flag": "🏛️",
  "has_ui": false,
  "aliases": [
   "latin",
   "latina"
  ]
 },
 {
  "code": "yi",
  "bcp47": "yi",
  "en": "Yiddish",
  "native": "ייִדיש",
  "vi": "Tiếng Yiddish",
  "script": "Hebrew",
  "dir": "rtl",
  "flag": "🏴",
  "has_ui": false,
  "aliases": [
   "yiddish",
   "yidish"
  ]
 },
 {
  "code": "dv",
  "bcp47": "dv",
  "en": "Dhivehi",
  "native": "ދިވެހި",
  "vi": "Tiếng Dhivehi",
  "script": "Thaana",
  "dir": "rtl",
  "flag": "🇲🇻",
  "has_ui": false,
  "aliases": [
   "dhivehi",
   "maldivian"
  ]
 },
 {
  "code": "bo",
  "bcp47": "bo",
  "en": "Tibetan",
  "native": "བོད་ཡིག",
  "vi": "Tiếng Tây Tạng",
  "script": "Tibetan",
  "dir": "ltr",
  "flag": "🏔️",
  "has_ui": false,
  "aliases": [
   "tibetan",
   "bod"
  ]
 },
 {
  "code": "dz",
  "bcp47": "dz",
  "en": "Dzongkha",
  "native": "རྫོང་ཁ",
  "vi": "Tiếng Dzongkha",
  "script": "Tibetan",
  "dir": "ltr",
  "flag": "🇧🇹",
  "has_ui": false,
  "aliases": [
   "dzongkha",
   "bhutanese"
  ]
 },
 {
  "code": "ug",
  "bcp47": "ug",
  "en": "Uyghur",
  "native": "ئۇيغۇرچە",
  "vi": "Tiếng Uyghur",
  "script": "Arabic",
  "dir": "rtl",
  "flag": "🏴",
  "has_ui": false,
  "aliases": [
   "uyghur",
   "uighur"
  ]
 }
]

const LEGACY := {}
