param(
	[string[]]$Files = @(
		"scripts/wallet_mock_data.gd",
		"scripts/wallet_vault_data.gd",
		"scripts/wallet_vault_state.gd",
		"scripts/ink_ledger_data.gd",
		"scripts/escrow_status_engine.gd",
		"scripts/ui_rules.gd"
	),
	[string]$Out = "tools/_keys_data.txt"
)

# Gom cac chuoi giao dien con thieu ban tieng Anh tu cac tep du lieu mau.
# Chay luc phat trien, roi dua _keys_data.txt vao tools/i18n_pipeline.ps1 -Mode en-gap.

$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $PSScriptRoot
$Utf8 = New-Object System.Text.UTF8Encoding($false)
function Unescape-Text([string]$Text) {
	return $Text.Replace('\n', "`n").Replace('\t', "`t").Replace('\"', '"').Replace('\\', '\')
}

function Has-Vietnamese([string]$Text) {
	foreach ($ch in $Text.ToCharArray()) {
		$code = [int]$ch
		if (($code -ge 0x00C0 -and $code -le 0x1EF9) -or $code -eq 0x0110 -or $code -eq 0x0111) { return $true }
	}
	return $false
}

$known = New-Object 'System.Collections.Generic.HashSet[string]'
$mapPath = Join-Path $Root "tests/_en_map.tsv"
if (Test-Path -LiteralPath $mapPath) {
	foreach ($line in [System.IO.File]::ReadAllLines($mapPath, $Utf8)) {
		$index = $line.IndexOf("`t")
		if ($index -gt 0) { [void]$known.Add((Unescape-Text $line.Substring(0, $index))) }
	}
}

$keys = New-Object 'System.Collections.Generic.HashSet[string]'
foreach ($rel in $Files) {
	$path = Join-Path $Root $rel
	if (-not (Test-Path -LiteralPath $path)) { continue }
	$text = [System.IO.File]::ReadAllText($path, $Utf8)
	foreach ($match in [regex]::Matches($text, '"((?:[^"\\]|\\.)*)"')) {
		$value = Unescape-Text $match.Groups[1].Value
		if ($value.Trim().Length -lt 3) { continue }
		if ($known.Contains($value)) { continue }
		if (Has-Vietnamese $value) { [void]$keys.Add($value) }
	}
}

$sorted = @($keys) | Sort-Object
$builder = New-Object System.Text.StringBuilder
foreach ($key in $sorted) { [void]$builder.AppendLine($key) }
[System.IO.File]::WriteAllText((Join-Path $Root $Out), $builder.ToString(), $Utf8)
"WROTE {0} keys -> {1}" -f $sorted.Count, $Out
