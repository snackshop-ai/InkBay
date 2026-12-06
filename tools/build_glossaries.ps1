param(
	[string]$Codes = "",
	[int]$BatchSize = 40,
	[switch]$Extras,
	[switch]$All
)

# Sinh glossary giao dien tu ban tieng Anh da phu kin.
# Chay luc phat trien; game chi doc cac tep .gd da sinh, khong goi mang.
#
#   -Codes ""            -> 10 ngon ngu uu tien con lai (en/vi da co san)
#   -Codes "nl"          -> mot ngon ngu bat ky (nhieu ma thi cach nhau bang dau phay)
#   -Extras              -> lo ngon ngu ban dia bo sung
#   -All                 -> uu tien + bo sung
#
# Moi ma chi can mot dong trong $Targets neu Google dung ma khac (vd zh -> zh-CN);
# ma khong khai bao thi dung chinh no lam ma dich.

$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $PSScriptRoot

$Priority = [ordered]@{
	"zh" = "zh-CN"
	"es" = "es"
	"hi" = "hi"
	"ar" = "ar"
	"fr" = "fr"
	"pt" = "pt"
	"ru" = "ru"
	"ja" = "ja"
	"ko" = "ko"
	"id" = "id"
}

$Targets = [ordered]@{
	"zh" = "zh-CN"
	"he" = "iw"
	"jw" = "jw"
}

$Extra = @(
	"nl", "pl", "tr", "uk", "sv", "cs", "ro", "hu", "el",
	"he", "fa", "ur", "ms", "th", "bn", "ta", "km", "sw"
)

$list = @()
if ($All) {
	$list = @($Priority.Keys) + $Extra
} elseif ($Extras) {
	$list = $Extra
} elseif ($Codes.Trim().Length -gt 0) {
	$list = @($Codes.Split(",") | ForEach-Object { $_.Trim() } | Where-Object { $_.Length -gt 0 })
} else {
	$list = @($Priority.Keys)
}

foreach ($code in $list) {
	$target = $Targets[$code]
	if (-not $target) { $target = $code }
	Write-Output ("=== {0} -> {1} ===" -f $code, $target)
	& (Join-Path $PSScriptRoot "i18n_pipeline.ps1") -Mode glossary -Code $code -Target $target -BatchSize $BatchSize
}
