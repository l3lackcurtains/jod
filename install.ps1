# Install jod's portable skills for AI coding tools other than Claude Code (Windows PowerShell).
# (Claude Code: use the plugin instead: /plugin marketplace add l3lackcurtains/jod)
#
#   irm https://raw.githubusercontent.com/l3lackcurtains/jod/main/install.ps1 | iex
#   & ([scriptblock]::Create((irm https://raw.githubusercontent.com/l3lackcurtains/jod/main/install.ps1))) -Targets agents,zcode
#
# Targets (default: agents): agents, zcode, claude, cursor, opencode, copilot, gemini, all (= agents + zcode)
# -Project installs into the current repo instead of your home folder (recommended for opencode).
# -CommandsOnly installs only the /jod-* OpenCode command files (skills already installed elsewhere).
param(
  [string[]]$Targets = @('agents'),
  [switch]$Project,
  [switch]$CommandsOnly
)
$ErrorActionPreference = 'Stop'
$repo = 'l3lackcurtains/jod'

function Get-SkillDir([string]$target) {
  $base = if ($Project) { (Get-Location).Path } else { $HOME }
  switch ($target) {
    'agents'   { Join-Path $base '.agents\skills' }
    'zcode'    { Join-Path $base '.zcode\skills' }
    'claude'   { Join-Path $base '.claude\skills' }
    'cursor'   { Join-Path $base '.cursor\skills' }
    'opencode' { if ($Project) { Join-Path $base '.opencode\skills' } else { Join-Path $HOME '.config\opencode\skills' } }
    'copilot'  { if ($Project) { Join-Path $base '.github\skills' } else { Join-Path $HOME '.copilot\skills' } }
    'gemini'   { Join-Path $base '.gemini\skills' }
    default    { throw "unknown target: $target" }
  }
}

# Only OpenCode has this split: a SKILL.md is loaded by the model on demand, while
# <config>/commands/*.md are the real slash commands. The singular folder is legacy.
function Get-CommandDir([string]$target) {
  $base = if ($Project) { (Get-Location).Path } else { $HOME }
  switch ($target) {
    'opencode' { if ($Project) { Join-Path $base '.opencode\commands' } else { Join-Path $HOME '.config\opencode\commands' } }
    default    { $null }
  }
}

function Get-LegacyCommandDir([string]$target) {
  $base = if ($Project) { (Get-Location).Path } else { $HOME }
  switch ($target) {
    'opencode' { if ($Project) { Join-Path $base '.opencode\command' } else { Join-Path $HOME '.config\opencode\command' } }
    default    { $null }
  }
}

$expanded = foreach ($t in $Targets) { if ($t -eq 'all') { 'agents'; 'zcode' } else { $t } }

# Source: this checkout if run from it, otherwise a fresh download of main.
$tmp = $null
if ($PSScriptRoot -and (Test-Path (Join-Path $PSScriptRoot 'portable'))) {
  $src = Join-Path $PSScriptRoot 'portable'
} else {
  $tmp = Join-Path ([IO.Path]::GetTempPath()) ("jod-" + [guid]::NewGuid())
  New-Item -ItemType Directory -Path $tmp | Out-Null
  $zip = Join-Path $tmp 'jod.zip'
  Invoke-WebRequest "https://github.com/$repo/archive/refs/heads/main.zip" -OutFile $zip -UseBasicParsing
  Expand-Archive $zip -DestinationPath $tmp
  $src = Join-Path $tmp 'jod-main\portable'
}

try {
  $skills = Get-ChildItem $src -Directory -Filter 'jod-*'
  $commandSrc = Join-Path $src 'commands'
  $commands = if (Test-Path $commandSrc) { Get-ChildItem $commandSrc -File -Filter 'jod-*.md' } else { @() }
  foreach ($t in $expanded) {
    $commandDir = Get-CommandDir $t
    if ($CommandsOnly -and -not $commandDir) {
      Write-Warning "jod: $t has no /jod-* command files; use the opencode target (or omit -CommandsOnly)"
      continue
    }
    if (-not $CommandsOnly) {
      $dest = Get-SkillDir $t
      New-Item -ItemType Directory -Force -Path $dest | Out-Null
      foreach ($s in $skills) {
        $target = Join-Path $dest $s.Name
        if (Test-Path $target) { Remove-Item $target -Recurse -Force }
        Copy-Item $s.FullName $target -Recurse
      }
      Write-Host "jod: installed $($skills.Count) skills -> $dest"
    }
    if ($commandDir -and $commands.Count -gt 0) {
      New-Item -ItemType Directory -Force -Path $commandDir | Out-Null
      foreach ($c in $commands) {
        $target = Join-Path $commandDir $c.Name
        if (Test-Path $target) { Remove-Item $target -Force }
        Copy-Item $c.FullName $target
      }
      # Old jod command stubs in the legacy singular folder would shadow these.
      $legacyDir = Get-LegacyCommandDir $t
      if ($legacyDir -and (Test-Path $legacyDir)) {
        Get-ChildItem $legacyDir -File -Filter 'jod-*.md' | Remove-Item -Force
        if (-not (Get-ChildItem $legacyDir -Force)) { Remove-Item $legacyDir -Force }
      }
      Write-Host "jod: installed $($commands.Count) commands -> $commandDir"
    }
  }
  Write-Host 'jod: next, run /jod-init (or ask your agent to use the jod-init skill) in your repo.'
} finally {
  if ($tmp) { Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue }
}
