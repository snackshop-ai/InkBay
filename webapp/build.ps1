# Gộp CSS + JS vào một file HTML duy nhất để đăng lên hosting tĩnh.
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$html = Get-Content (Join-Path $root 'index.html') -Raw -Encoding UTF8

foreach ($name in @('app', 'reader')) {
  $css = Get-Content (Join-Path $root "styles/$name.css") -Raw -Encoding UTF8
  $html = $html.Replace('<link rel="stylesheet" href="styles/' + $name + '.css">', "<style>`n$css`n</style>")
}

foreach ($name in @('data', 'store', 'ui', 'views-home', 'views-story', 'views-reader', 'views-studio', 'views-admin', 'app')) {
  $js = Get-Content (Join-Path $root "js/$name.js") -Raw -Encoding UTF8
  $html = $html.Replace('<script src="js/' + $name + '.js"></script>', "<script>`n$js`n</script>")
}

$dist = Join-Path $root 'dist'
New-Item -ItemType Directory -Force $dist | Out-Null
$outFile = Join-Path $dist 'index.html'
[System.IO.File]::WriteAllText($outFile, $html, (New-Object System.Text.UTF8Encoding($false)))
Write-Output ("built " + (Get-Item $outFile).Length + " bytes -> " + $outFile)
