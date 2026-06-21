# Native PowerShell Web Server for Today's Productive Life
$port = 8000
# Dynamically locate the directory where the script resides to avoid encoding/path issues
$localPath = $PSScriptRoot
if ([string]::IsNullOrEmpty($localPath)) {
    $localPath = (Get-Location).Path
}

Write-Host "Local path set to: $localPath"

$listener = New-Object System.Net.HttpListener
$listener.Prefixes.Add("http://localhost:$port/")
try {
    $listener.Start()
    Write-Host "Server started on http://localhost:$port/"
} catch {
    Write-Error "Failed to start server: $_"
    exit
}

# Keep running to serve requests
while ($listener.IsListening) {
    try {
        $context = $listener.GetContext()
        $request = $context.Request
        $response = $context.Response
        
        # Determine requested file
        $urlPath = $request.Url.LocalPath
        if ($urlPath -eq "/" -or $urlPath -eq "") {
            $fileName = "index.html"
        } else {
            $fileName = $urlPath.TrimStart('/')
        }
        
        $filePath = Join-Path $localPath $fileName
        Write-Host "Serving request for: $urlPath -> $filePath"
        
        if (Test-Path $filePath -PathType Leaf) {
            $bytes = [System.IO.File]::ReadAllBytes($filePath)
            $response.ContentLength64 = $bytes.Length
            
            # Content-type matching
            if ($filePath.EndsWith(".html")) {
                $response.ContentType = "text/html; charset=utf-8"
            } elseif ($filePath.EndsWith(".css")) {
                $response.ContentType = "text/css; charset=utf-8"
            } elseif ($filePath.EndsWith(".js")) {
                $response.ContentType = "application/javascript; charset=utf-8"
            }
            
            $response.OutputStream.Write($bytes, 0, $bytes.Length)
        } else {
            Write-Host "File not found: $filePath"
            $response.StatusCode = 404
            $errorBytes = [System.Text.Encoding]::UTF8.GetBytes("404 Not Found")
            $response.OutputStream.Write($errorBytes, 0, $errorBytes.Length)
        }
        $response.Close()
    } catch {
        # Catch connection resets or browser cancels silently
    }
}
