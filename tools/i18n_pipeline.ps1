param(
	[Parameter(Mandatory = $true)][ValidateSet("en-gap", "glossary")][string]$Mode,
	[string]$Code = "",
	[string]$Target = "",
	[string]$KeyFile = "",
	[string]$OutFile = "",
	[int]$BatchSize = 28
)

# Sinh tệp ngôn ngữ cho InkBay: dịch theo lô, bảo vệ thương hiệu và biến %s/%d.
# Chạy lúc phát triển; game chỉ đọc các tệp .gd đã sinh, không gọi mạng.

$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $PSScriptRoot
$Brands = @("INKBAY", "INK", "Web2", "Web3", "NOVEL", "COMIC", "ACTIVE")
$ProtectedPath = Join-Path $Root "tools/protected_names.txt"
$Protected = @()
if (Test-Path -LiteralPath $ProtectedPath) {
	$Protected = @([System.IO.File]::ReadAllLines($ProtectedPath, (New-Object System.Text.UTF8Encoding($false))) |
		Where-Object { $_.Trim().Length -gt 1 } | Sort-Object -Property Length -Descending)
}
$CachePath = Join-Path $Root ("tools/cache_{0}.tsv" -f $(if ($Mode -eq "en-gap") { "en_gap" } else { $Code }))

function Unescape-Flat([string]$Text) {
	$out = New-Object System.Text.StringBuilder
	$i = 0
	while ($i -lt $Text.Length) {
		$ch = $Text[$i]
		if ($ch -eq '\' -and $i + 1 -lt $Text.Length) {
			$next = $Text[$i + 1]
			if ($next -eq 'n') { [void]$out.Append("`n"); $i += 2; continue }
			if ($next -eq 't') { [void]$out.Append("`t"); $i += 2; continue }
			if ($next -eq '\') { [void]$out.Append('\'); $i += 2; continue }
		}
		[void]$out.Append($ch)
		$i++
	}
	return $out.ToString()
}

function Escape-Flat([string]$Text) {
	return $Text.Replace("\", "\\").Replace("`t", "\t").Replace("`r", "").Replace("`n", "\n")
}

function Read-FlatFile([string]$Path) {
	# Hashtable mac dinh cua PowerShell khong phan biet hoa/thuong, nen
	# "TRUYEN CHU" va "Truyen chu" bi gop lam mot va mat khoa. Dung tu dien
	# so sanh Ordinal de giu du ca hai bien the.
	$map = [System.Collections.Generic.Dictionary[string, string]]::new([System.StringComparer]::Ordinal)
	if (-not (Test-Path -LiteralPath $Path)) { return $map }
	foreach ($line in [System.IO.File]::ReadAllLines($Path, (New-Object System.Text.UTF8Encoding($false)))) {
		$clean = $line.TrimEnd("`r")
		if ($clean.Length -eq 0) { continue }
		$index = $clean.IndexOf("`t")
		if ($index -lt 0) { continue }
		$map[(Unescape-Flat $clean.Substring(0, $index))] = (Unescape-Flat $clean.Substring($index + 1))
	}
	return $map
}

function Write-FlatFile([string]$Path, [System.Collections.IDictionary]$Map) {
	$builder = New-Object System.Text.StringBuilder
	foreach ($key in ($Map.Keys | Sort-Object)) {
		[void]$builder.AppendLine((Escape-Flat $key) + "`t" + (Escape-Flat ([string]$Map[$key])))
	}
	[System.IO.File]::WriteAllText($Path, $builder.ToString(), (New-Object System.Text.UTF8Encoding($false)))
}

function Mask-Text([string]$Text) {
	$masked = $Text
	$tokens = @{}
	$index = 0
	foreach ($brand in $Brands) {
		$pattern = "(?<![A-Za-z0-9])" + [regex]::Escape($brand) + "(?![A-Za-z0-9])"
		if ($masked -match $pattern) {
			$token = "ZZQ" + $index
			$masked = [regex]::Replace($masked, $pattern, $token)
			$tokens[$token] = $brand
			$index++
		}
	}
	# Ten nguoi dung / ten truyen / ten tac gia la noi dung, khong duoc dich.
	foreach ($name in $Protected) {
		if ($masked.Contains($name)) {
			$token = "ZZQ" + $index
			$masked = $masked.Replace($name, $token)
			$tokens[$token] = $name
			$index++
		}
	}
	return @{ Text = $masked; Tokens = $tokens }
}

function Unmask-Text([string]$Text, $Tokens) {
	$out = $Text
	foreach ($token in $Tokens.Keys) {
		$out = $out.Replace($token, $Tokens[$token])
	}
	return $out
}

function Get-Specs([string]$Text) {
	return @([regex]::Matches($Text, "%(?:%|[0-9.]*[sdfi])") | ForEach-Object { $_.Value })
}

function Normalize-Percent([string]$Text) {
	return $Text.Replace("%%", "%")
}

function Normalize-SpecCase([string]$Text) {
	return $Text.Replace("%S", "%s").Replace("%D", "%d").Replace("%I", "%i").Replace("%F", "%f")
}


# Google ha chu cai dau cua nhan ngan ("Ca cua toi" -> "mis casos"), trong khi
# chuoi goc viet hoa. Giu dung kieu viet hoa cua khoa de nhan tab khong bi le.
function Fix-Case([string]$Key, [string]$Value) {
	if ([string]::IsNullOrEmpty($Key) -or [string]::IsNullOrEmpty($Value)) { return $Value }
	if ([char]::IsUpper($Key[0]) -and [char]::IsLower($Value[0])) {
		if ($Value.Length -eq 1) { return $Value.ToUpperInvariant() }
		return $Value.Substring(0, 1).ToUpperInvariant() + $Value.Substring(1)
	}
	return $Value
}

function Escape-Percent([string]$Text) {
	return [regex]::Replace($Text, "%(?![0-9.]*[sdfi])", "%%")
}


# Chuoi khong co %s/%d thi khong bao gio di qua phep "% args", nen dau % phai
# giu nguyen mot dau; chi chuoi mau moi can nhan doi.
function Fix-PercentForKey([string]$Key, [string]$Value) {
	if ([string]::IsNullOrEmpty($Value)) { return $Value }
	if ((Get-Specs $Key).Count -eq 0) { return $Value.Replace("%%", "%") }
	return $Value
}


# Tieng Trung / Nhat / Han thuong bo dau cach quanh dau cham giua, lam nhan bi
# dinh vao nhau ("直接小费·%s"). Them lai mot dau cach moi ben.
function Fix-DotSpacing([string]$Value) {
	if ([string]::IsNullOrEmpty($Value)) { return $Value }
	return [regex]::Replace($Value, '(?<=[^\s])·(?=[^\s])', ' · ')
}

function Translate-Chunk([string[]]$Texts, [string]$SourceLang, [string]$TargetLang) {
	$body = (($Texts | ForEach-Object { "q=" + [uri]::EscapeDataString($_) }) -join "&")
	$uri = "https://translate.googleapis.com/translate_a/t?client=dict-chrome-ex&sl=$SourceLang&tl=$TargetLang"
	for ($attempt = 0; $attempt -lt 3; $attempt++) {
		try {
			$result = Invoke-RestMethod -Method Post -Uri $uri -Body $body -ContentType "application/x-www-form-urlencoded" -TimeoutSec 60
			if ($result -is [System.Management.Automation.PSCustomObject] -and ($result.PSObject.Properties.Name -contains "value")) {
				$list = @($result.value)
			} else {
				$list = @($result)
			}
			if ($list.Count -eq $Texts.Count) {
				$clean = @()
				foreach ($item in $list) {
					if ($item -is [System.Management.Automation.PSCustomObject] -and ($item.PSObject.Properties.Name -contains "translatedText")) {
						$clean += [string]$item.translatedText
					} else {
						$clean += [string]$item
					}
				}
				if ($clean.Count -eq $Texts.Count) {
					return $clean
				}
			}
		} catch {
			Start-Sleep -Seconds (2 + $attempt * 3)
		}
	}
	return @()
}

function Escape-Gd([string]$Text) {
	$out = $Text.Replace("\", "\\").Replace('"', '\"').Replace("`r", "").Replace("`n", "\n").Replace("`t", "\t")
	return $out
}

function Save-Gd([string]$Path, [string[]]$Keys, [System.Collections.IDictionary]$Values, [string]$Header) {
	$builder = New-Object System.Text.StringBuilder
	[void]$builder.AppendLine("extends RefCounted")
	[void]$builder.AppendLine("")
	foreach ($line in $Header) { [void]$builder.AppendLine("# " + $line) }
	[void]$builder.AppendLine("")
	[void]$builder.AppendLine("const MAP := {")
	foreach ($key in $Keys) {
		$value = $Values[$key]
		if ($null -eq $value) { continue }
		[void]$builder.AppendLine("`t`"" + (Escape-Gd $key) + "`": `"" + (Escape-Gd $value) + "`",")
	}
	[void]$builder.AppendLine("}")
	[System.IO.File]::WriteAllText($Path, $builder.ToString(), (New-Object System.Text.UTF8Encoding($false)))
}

$enMap = Read-FlatFile (Join-Path $Root "tests/_en_map.tsv")
$cache = Read-FlatFile $CachePath

$jobs = @()
if ($Mode -eq "en-gap") {
	$sourceLang = "vi"
	$targetLang = "en"
	$keys = @(Get-Content -LiteralPath $KeyFile -Encoding UTF8 | Where-Object { $_.Trim().Length -gt 0 })
	foreach ($key in $keys) {
		$jobs += @{ Key = $key; Source = $key }
	}
} else {
	$sourceLang = "en"
	$targetLang = $Target
	$keys = @($enMap.Keys | Sort-Object)
	foreach ($key in $keys) {
		$jobs += @{ Key = $key; Source = $(if ($enMap.ContainsKey($key)) { $enMap[$key] } else { $key }) }
	}
}

$pending = @($jobs | Where-Object { -not $cache.ContainsKey($_.Key) })
"{0}: {1} strings, {2} pending" -f $Mode, $jobs.Count, $pending.Count

$results = @{}
$batch = New-Object System.Collections.ArrayList
$batchChars = 0
$done = 0

function Translate-Jobs([array]$items) {
	if ($items.Count -eq 0) { return }
	$sources = @($items | ForEach-Object { Normalize-Percent $_.Source })
	$maskSet = @($sources | ForEach-Object { Mask-Text $_ })
	$texts = @($maskSet | ForEach-Object { $_.Text })
	$tokens = @($maskSet | ForEach-Object { $_.Tokens })
	$translated = @(Translate-Chunk $texts $sourceLang $targetLang)
	if ($translated.Count -ne $items.Count) {
		if ($items.Count -le 1) { return }
		$half = [int][math]::Floor($items.Count / 2)
		Translate-Jobs @($items[0..($half - 1)])
		Translate-Jobs @($items[$half..($items.Count - 1)])
		return
	}
	for ($i = 0; $i -lt $items.Count; $i++) {
		$raw = Unmask-Text $translated[$i] $tokens[$i]
		$raw = Normalize-SpecCase $raw
		$candidate = Escape-Percent $raw
		$candidate = Fix-PercentForKey $items[$i].Key $candidate
		$sourceSpecs = (Get-Specs $sources[$i]) -join "|"
		$targetSpecs = (Get-Specs $raw) -join "|"
		$brandOk = -not $raw.Contains("ZZQ")
		if (-not [string]::IsNullOrWhiteSpace($candidate) -and $sourceSpecs -eq $targetSpecs -and $brandOk) {
			$cache[$items[$i].Key] = (Fix-Case $items[$i].Key $candidate)
		}
	}
}

foreach ($job in $pending) {
	[void]$batch.Add($job)
	$batchChars += [uri]::EscapeDataString($job.Source).Length + 4
	if ($batch.Count -ge $BatchSize -or $batchChars -ge 5000) {
		Translate-Jobs @($batch)
		$batch.Clear()
		$batchChars = 0
		if (($cache.Count % 200) -lt $BatchSize) {
			Write-FlatFile $CachePath $cache
		}
		Write-Progress -Activity $Mode -Status ("{0} / {1}" -f $cache.Count, $jobs.Count)
	}
}
if ($batch.Count -gt 0) {
	Translate-Jobs @($batch)
	$batch.Clear()
}
Write-FlatFile $CachePath $cache

$order = @($keys | Sort-Object)
$outValues = [System.Collections.Generic.Dictionary[string, string]]::new([System.StringComparer]::Ordinal)
$missingCount = 0
foreach ($job in $jobs) {
	if ($cache.ContainsKey($job.Key)) {
		$outValues[$job.Key] = (Fix-DotSpacing (Fix-PercentForKey $job.Key (Fix-Case $job.Key $cache[$job.Key])))
	} else {
		$outValues[$job.Key] = $job.Source
		$missingCount++
	}
}
"UNTRANSLATED {0}" -f $missingCount
if ($Mode -eq "en-gap") {
	$path = if ($OutFile.Trim().Length -gt 0) { Join-Path $Root $OutFile } else { Join-Path $Root "scripts/i18n/en_gap.gd" }
	Save-Gd $path $order $outValues @("Ban dich tieng Anh cho cac chuoi con thieu, sinh tu tools/i18n_pipeline.ps1.", "Khoa la chuoi goc tieng Viet; gia tri la ban tieng Anh (nguon cho 12 ngon ngu).")
} else {
	$path = Join-Path $Root ("scripts/i18n/glossary_{0}.gd" -f $Code)
	Save-Gd $path $order $outValues @(("Ban dich giao dien {0}, sinh tu tools/i18n_pipeline.ps1." -f $Code), "Khoa la chuoi goc tieng Viet; gia tri dich tu ban tieng Anh.")
}
"WROTE {0} ({1} strings)" -f $path, $order.Count
