param(
  [string]$UserDataDir = "",
  [string]$Profile = "Default",
  [switch]$NoBackup
)

$ErrorActionPreference = "Stop"

if ([string]::IsNullOrWhiteSpace($UserDataDir)) {
  $localAppData = [Environment]::GetFolderPath("LocalApplicationData")
  $UserDataDir = Join-Path $localAppData "Google\\Chrome\\User Data"
}

$extensionId = "bpoadfkcbjbfhfodiogcnhhhpibjhbnh"
$extensionRoot = Join-Path $UserDataDir "$Profile\\Extensions\\$extensionId"

if (-not (Test-Path $extensionRoot)) {
  throw "Immersive Translate extension directory not found: $extensionRoot"
}

$versionDir = Get-ChildItem -Path $extensionRoot -Directory | Sort-Object Name -Descending | Select-Object -First 1
if (-not $versionDir) {
  throw "Extension version directory not found: $extensionRoot"
}

$targetFile = Join-Path $versionDir.FullName "content_script.js"
if (-not (Test-Path $targetFile)) {
  throw "Target file not found: $targetFile"
}

$content = Get-Content -Path $targetFile -Raw -Encoding UTF8
$originalContent = $content

if ($content.Contains("`r`n")) {
  $nl = "`r`n"
} else {
  $nl = "`n"
}

function Update-CssBlock {
  param(
    [string]$InputText,
    [string]$Selector,
    [scriptblock]$Transform
  )

  $pattern = '(?s)' + [regex]::Escape($Selector) + '\s*\{.*?\}'
  $match = [regex]::Match($InputText, $pattern)
  if (-not $match.Success) {
    throw "CSS block not found: $Selector"
  }

  $block = $match.Value
  $nextBlock = & $Transform $block

  if ($nextBlock -eq $block) {
    return @{
      Content = $InputText
      Changed = $false
    }
  }

  $nextText = $InputText.Substring(0, $match.Index) + $nextBlock + $InputText.Substring($match.Index + $match.Length)
  return @{
    Content = $nextText
    Changed = $true
  }
}

$changes = New-Object System.Collections.Generic.List[string]

$result = Update-CssBlock -InputText $content -Selector ".imt-caption-window" -Transform {
  param($block)
  if ($block -match 'pointer-events:\s*none;') {
    return $block
  }
  if ($block -notmatch 'pointer-events:\s*auto;') {
    throw ".imt-caption-window does not contain pointer-events: auto;"
  }
  return [regex]::Replace($block, 'pointer-events:\s*auto;', 'pointer-events: none;', 1)
}
$content = $result.Content
if ($result.Changed) {
  $changes.Add(".imt-caption-window: auto -> none")
}

$result = Update-CssBlock -InputText $content -Selector ".imt-captions-text" -Transform {
  param($block)
  if ($block -match 'pointer-events:\s*auto;') {
    return $block
  }
  if ($block -notmatch 'display:\s*flex;') {
    throw ".imt-captions-text does not contain display: flex;"
  }
  return [regex]::Replace($block, 'display:\s*flex;', "display: flex;$nl  pointer-events: auto;", 1)
}
$content = $result.Content
if ($result.Changed) {
  $changes.Add(".imt-captions-text: add pointer-events auto")
}

$result = Update-CssBlock -InputText $content -Selector ".imt-cue" -Transform {
  param($block)
  if ($block -match 'pointer-events:\s*auto;') {
    return $block
  }
  if ($block -notmatch 'padding:\s*0 12px;') {
    throw ".imt-cue does not contain padding: 0 12px;"
  }
  return [regex]::Replace($block, 'padding:\s*0 12px;', "padding: 0 12px;$nl  pointer-events: auto;", 1)
}
$content = $result.Content
if ($result.Changed) {
  $changes.Add(".imt-cue: add pointer-events auto")
}

if ($content -eq $originalContent) {
  Write-Output "No changes needed. The target file is already patched: $targetFile"
  exit 0
}

if (-not $NoBackup) {
  $timestamp = Get-Date -Format "yyyyMMdd-HHmmss"
  $backupFile = "$targetFile.bak.$timestamp"
  Copy-Item -Path $targetFile -Destination $backupFile -Force
  Write-Output "Backup created: $backupFile"
}

Set-Content -Path $targetFile -Value $content -Encoding UTF8 -NoNewline

Write-Output "Patch written: $targetFile"
Write-Output "Extension version directory: $($versionDir.FullName)"
Write-Output "Changes:"
$changes | ForEach-Object { Write-Output " - $_" }
