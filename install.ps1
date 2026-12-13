<#
.SYNOPSIS
  Thin Windows PowerShell wrapper for Lean Agent Starter Kit.
  Delegates directly to install.sh via WSL (preferred) or Git Bash with zero duplicated install logic.
.EXAMPLE
  .\install.ps1 -TargetDir "C:\Users\you\workspace" -Agent claude-code -Profile solo -WithToken -DryRun
#>
[CmdletBinding()]
param(
  [string]$TargetDir = "",
  [ValidateSet("muse","hermes","claude-code","codex","cursor","openclaw")]
  [string]$Agent = "codex",
  [ValidateSet("solo","multi-agent","full")]
  [string]$Profile = "solo",
  [switch]$WithToken,
  [switch]$KeepState,
  [switch]$ResetState,
  [switch]$AllowHome,
  [switch]$ForceMemory,
  [switch]$DryRun,
  [switch]$Version
)

$ErrorActionPreference = "Stop"
$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$VersionFile = Join-Path $ScriptDir "VERSION"
$StarterVersion = if (Test-Path $VersionFile) { (Get-Content $VersionFile -Raw).Trim() } else { "1.0.0" }

if ($Version) {
  Write-Output "lean-agent v$StarterVersion (PowerShell thin wrapper)"
  exit 0
}

if ([string]::IsNullOrWhiteSpace($TargetDir)) {
  Write-Error "Please provide -TargetDir (e.g., .\install.ps1 -TargetDir 'C:\Users\you\workspace' -Agent claude-code -Profile solo)."
  exit 1
}

function Convert-ToPosixPath([string]$WinPath, [string]$Prefix) {
  $full = [System.IO.Path]::GetFullPath($WinPath)
  if ($full -match '^([A-Za-z]):\\(.*)$') {
    $drive = $Matches[1].ToLower()
    $rest = ($Matches[2] -replace '\\', '/')
    return "$Prefix/$drive/$rest"
  }
  return ($full -replace '\\', '/')
}

$Flags = @("--agent", $Agent, "--profile", $Profile)
if ($WithToken)   { $Flags += "--with-token" }
if ($KeepState)   { $Flags += "--keep-state" }
if ($ResetState)  { $Flags += "--reset-state" }
if ($AllowHome)   { $Flags += "--allow-home" }
if ($ForceMemory) { $Flags += "--force-memory" }
if ($DryRun)      { $Flags += "--dry-run" }

$WslCmd = Get-Command wsl.exe -ErrorAction SilentlyContinue
if ($WslCmd) {
  $PosixScript = Convert-ToPosixPath (Join-Path $ScriptDir "install.sh") "/mnt"
  $PosixTarget = Convert-ToPosixPath $TargetDir "/mnt"
  Write-Host "[install.ps1] Delegating to install.sh via WSL..."
  & $WslCmd.Source bash $PosixScript $PosixTarget @Flags
  exit $LASTEXITCODE
}

$GitBashCandidates = @(
  "$env:ProgramFiles\Git\bin\bash.exe",
  "${env:ProgramFiles(x86)}\Git\bin\bash.exe"
)
$GitBash = $GitBashCandidates | Where-Object { Test-Path $_ } | Select-Object -First 1

if ($GitBash) {
  if ($Profile -eq "multi-agent" -or $Profile -eq "full") {
    Write-Warning "bridge/dispatch.sh uses Linux flock/setsid and is recommended under WSL rather than Git Bash."
  }
  $PosixScript = Convert-ToPosixPath (Join-Path $ScriptDir "install.sh") ""
  $PosixTarget = Convert-ToPosixPath $TargetDir ""
  Write-Host "[install.ps1] Delegating to install.sh via Git Bash..."
  & $GitBash $PosixScript $PosixTarget @Flags
  exit $LASTEXITCODE
}

Write-Error "Neither WSL (wsl.exe) nor Git Bash (bash.exe) was found. Install WSL ('wsl --install') or Git for Windows, then re-run."
exit 1
