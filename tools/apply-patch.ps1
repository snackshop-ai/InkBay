param([Parameter(Mandatory=$true)][string]$PatchPath)
$codex = "C:\Users\KENDY\AppData\Local\SummerEngine\current\equinox\x86_64\bin\codex.exe"
$patch = [System.IO.File]::ReadAllText($PatchPath)
$escaped = $patch.Replace('"', '\"')
$psi = New-Object System.Diagnostics.ProcessStartInfo
$psi.FileName = $codex
$psi.Arguments = '--codex-run-as-apply-patch "' + $escaped + '"'
$psi.UseShellExecute = $false
$psi.RedirectStandardOutput = $true
$psi.RedirectStandardError = $true
$psi.WorkingDirectory = (Get-Location).Path
$p = [System.Diagnostics.Process]::Start($psi)
$out = $p.StandardOutput.ReadToEnd()
$err = $p.StandardError.ReadToEnd()
$p.WaitForExit()
Write-Output $out
if ($err) { Write-Output $err }
if ($p.ExitCode -ne 0) { exit $p.ExitCode }
