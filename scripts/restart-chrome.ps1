param(
  [string]$ChromePath = "C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe"
)

$ErrorActionPreference = "Stop"

$running = Get-Process chrome -ErrorAction SilentlyContinue
if ($running) {
  Stop-Process -Name chrome -Force
  Start-Sleep -Seconds 2
}

if (-not (Test-Path $ChromePath)) {
  throw "Chrome executable not found: $ChromePath"
}

Start-Process -FilePath $ChromePath -ArgumentList "--restore-last-session"
Write-Output "Chrome force-restarted: $ChromePath"
