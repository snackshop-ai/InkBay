param(
    [int]$Port = 8000,
    [string]$Root = ""
)

$ErrorActionPreference = "Stop"

if ([string]::IsNullOrWhiteSpace($Root)) {
    $Root = Join-Path (Split-Path -Parent $PSScriptRoot) "build\web"
}
$Root = (Resolve-Path -LiteralPath $Root).Path

$mime = @{
    ".html" = "text/html; charset=utf-8"
    ".js"   = "text/javascript; charset=utf-8"
    ".wasm" = "application/wasm"
    ".pck"  = "application/octet-stream"
    ".png"  = "image/png"
    ".svg"  = "image/svg+xml"
    ".json" = "application/json; charset=utf-8"
    ".css"  = "text/css; charset=utf-8"
    ".ico"  = "image/x-icon"
}

$listener = New-Object System.Net.Sockets.TcpListener([System.Net.IPAddress]::Any, $Port)
$listener.Start()
Write-Host "Serving $Root on http://localhost:$Port/  (Ctrl+C to stop)"

try {
    while ($true) {
        $client = $listener.AcceptTcpClient()
        try {
            $stream = $client.GetStream()
            $stream.ReadTimeout = 5000
            $reader = New-Object System.IO.StreamReader($stream, [System.Text.Encoding]::ASCII, $false, 8192, $true)
            $requestLine = $reader.ReadLine()
            if ([string]::IsNullOrWhiteSpace($requestLine)) { continue }
            while ($true) {
                $line = $reader.ReadLine()
                if ([string]::IsNullOrEmpty($line)) { break }
            }

            $parts = $requestLine.Split(" ")
            $method = $parts[0]
            $target = $parts[1]
            $path = $target.Split("?")[0].TrimStart("/")
            if ([string]::IsNullOrEmpty($path)) { $path = "index.html" }

            $full = [System.IO.Path]::GetFullPath((Join-Path $Root $path))
            $inside = $full.StartsWith($Root, [System.StringComparison]::OrdinalIgnoreCase)
            $status = "200 OK"
            $body = $null
            $type = "application/octet-stream"

            if ($inside -and (Test-Path -LiteralPath $full -PathType Leaf)) {
                $body = [System.IO.File]::ReadAllBytes($full)
                $ext = [System.IO.Path]::GetExtension($full).ToLowerInvariant()
                if ($mime.ContainsKey($ext)) { $type = $mime[$ext] }
            } else {
                $status = "404 Not Found"
                Write-Host "$method /$path 404"
            }

            $length = 0
            if ($body) { $length = $body.Length }
            $headers = "HTTP/1.1 $status`r`nContent-Type: $type`r`nContent-Length: $length`r`nCache-Control: no-store`r`nConnection: close`r`n`r`n"
            $head = [System.Text.Encoding]::ASCII.GetBytes($headers)
            $stream.Write($head, 0, $head.Length)
            if ($body -and $method -ne "HEAD") { $stream.Write($body, 0, $body.Length) }
            $stream.Flush()
        } catch {
            Write-Host "request error: $($_.Exception.Message)"
        } finally {
            $client.Close()
        }
    }
} finally {
    $listener.Stop()
}
