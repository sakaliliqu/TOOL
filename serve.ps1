param(
    [int]$Port = 8777,
    [string]$Root = $PSScriptRoot
)

$ErrorActionPreference = "Stop"

$mime = @{
    '.html' = 'text/html; charset=utf-8'
    '.js'   = 'text/javascript; charset=utf-8'
    '.css'  = 'text/css; charset=utf-8'
    '.json' = 'application/json; charset=utf-8'
    '.wasm' = 'application/wasm'
    '.png'  = 'image/png'
    '.jpg'  = 'image/jpeg'
    '.jpeg' = 'image/jpeg'
    '.webp' = 'image/webp'
    '.svg'  = 'image/svg+xml'
    '.ico'  = 'image/x-icon'
}

$listener = New-Object System.Net.Sockets.TcpListener([System.Net.IPAddress]::Loopback, $Port)
$listener.Start()

Write-Host ""
Write-Host "  MapleStory Helper - offline mirror"
Write-Host "  Root: $Root"
Write-Host ("  URL:  http://127.0.0.1:{0}/" -f $Port)
Write-Host "  Stop: Ctrl+C"
Write-Host ""

function Send-Response {
    param($stream, [int]$status, [string]$statusText, [string]$contentType, [byte[]]$body, [bool]$headOnly)

    $len = 0
    if ($null -ne $body) { $len = $body.Length }

    $header = "HTTP/1.1 $status $statusText`r`n" +
              "Content-Type: $contentType`r`n" +
              "Content-Length: $len`r`n" +
              "Cache-Control: no-store`r`n" +
              "X-Content-Type-Options: nosniff`r`n" +
              "Connection: close`r`n`r`n"

    $hb = [System.Text.Encoding]::ASCII.GetBytes($header)
    $stream.Write($hb, 0, $hb.Length)
    if (-not $headOnly -and $len -gt 0) {
        $stream.Write($body, 0, $len)
    }
    $stream.Flush()
}

$buffer = New-Object 'System.Byte[]' 8192

while ($true) {
    $client = $null
    try {
        $client = $listener.AcceptTcpClient()
        $client.ReceiveTimeout = 5000
        $stream = $client.GetStream()

        $sb = New-Object System.Text.StringBuilder
        while ($sb.Length -lt 65536) {
            $read = $stream.Read($buffer, 0, $buffer.Length)
            if ($read -le 0) { break }
            [void]$sb.Append([System.Text.Encoding]::ASCII.GetString($buffer, 0, $read))
            if ($sb.ToString().Contains("`r`n`r`n")) { break }
        }

        $requestText = $sb.ToString()
        $firstLine = ($requestText -split "`r`n")[0]
        $parts = $firstLine -split ' '
        $method = 'GET'
        if ($parts.Length -ge 1 -and $parts[0]) { $method = $parts[0] }
        $rawPath = '/'
        if ($parts.Length -ge 2 -and $parts[1]) { $rawPath = $parts[1] }

        $path = $rawPath.Split('?')[0]
        $path = [System.Uri]::UnescapeDataString($path)
        $rel = $path.TrimStart('/')
        if ([string]::IsNullOrWhiteSpace($rel)) { $rel = 'index.html' }

        $full = Join-Path $Root ($rel -replace '/', '\')

        if (Test-Path -LiteralPath $full -PathType Leaf) {
            $ext = [System.IO.Path]::GetExtension($full).ToLowerInvariant()
            $ct = 'application/octet-stream'
            if ($mime.ContainsKey($ext)) { $ct = $mime[$ext] }
            $bytes = [System.IO.File]::ReadAllBytes($full)
            Send-Response $stream 200 'OK' $ct $bytes ($method -eq 'HEAD')
            $line = "{0}  {1,-4} 200  {2,-8}  {3}" -f (Get-Date -Format 'HH:mm:ss'), $method, $bytes.Length, $rel
            try { Add-Content -LiteralPath (Join-Path $Root 'access.log') -Value $line } catch { }
        }
        else {
            $b = [System.Text.Encoding]::UTF8.GetBytes("404 Not Found: $rel")
            Send-Response $stream 404 'Not Found' 'text/plain; charset=utf-8' $b ($method -eq 'HEAD')
            $line = "{0}  {1,-4} 404  ---------  {2}" -f (Get-Date -Format 'HH:mm:ss'), $method, $rel
            try { Add-Content -LiteralPath (Join-Path $Root 'access.log') -Value $line } catch { }
        }
    }
    catch {
        $logLine = "{0}  ERROR: {1}" -f (Get-Date -Format 'HH:mm:ss'), $_.Exception.Message
        try { Add-Content -LiteralPath (Join-Path $Root 'serve-error.log') -Value $logLine } catch { }
    }
    finally {
        if ($null -ne $client) {
            try { $client.Close() } catch { }
        }
    }
}
