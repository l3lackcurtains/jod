# Install jod's portable skills for AI coding tools other than Claude Code (Windows PowerShell).
# (Claude Code: use the plugin instead: /plugin marketplace add l3lackcurtains/jod)
#
#   irm https://raw.githubusercontent.com/l3lackcurtains/jod/main/install.ps1 | iex
#   & ([scriptblock]::Create((irm https://raw.githubusercontent.com/l3lackcurtains/jod/main/install.ps1))) -Targets agents,zcode
#
# Targets (default: agents): agents, zcode, claude, cursor, opencode, copilot, gemini, all (= agents + zcode)
# -Project installs into the current repo instead of your home folder (recommended for opencode).
# -CommandsOnly installs only the /jod:* commands (opencode, gemini; skills already installed elsewhere).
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

# Where a tool keeps its own config. Only these two can register /jod:* commands; elsewhere
# the skill is loaded by name or by its description.
function Get-ConfigDir([string]$target) {
  $base = if ($Project) { (Get-Location).Path } else { $HOME }
  switch ($target) {
    'opencode' { if ($Project) { Join-Path $base '.opencode' } else { Join-Path $HOME '.config\opencode' } }
    'gemini'   { Join-Path $base '.gemini' }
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
  foreach ($t in $expanded) {
    $configDir = Get-ConfigDir $t
    if ($CommandsOnly -and -not $configDir) {
      Write-Warning "jod: $t has no /jod:* commands; use the opencode or gemini target (or omit -CommandsOnly)"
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
    if ($t -eq 'opencode') {
      $pluginDir = Join-Path $configDir 'plugins'
      New-Item -ItemType Directory -Force -Path $pluginDir | Out-Null
      Copy-Item (Join-Path $src 'opencode\jod.js') (Join-Path $pluginDir 'jod.js') -Force
      # jod before 2.4 installed /jod-task style command files; they would show up twice.
      foreach ($folder in 'commands', 'command') {
        $old = Join-Path $configDir $folder
        if (-not (Test-Path $old)) { continue }
        foreach ($name in 'cleanup', 'commit', 'engineering', 'fix', 'hotfix', 'init', 'land', 'setup', 'ship', 'status', 'task') {
          $file = Join-Path $old "jod-$name.md"
          if (Test-Path $file) { Remove-Item $file -Force }
        }
        if (-not (Get-ChildItem $old -Force)) { Remove-Item $old -Force }
      }
      Write-Host "jod: installed the /jod:* commands -> $(Join-Path $pluginDir 'jod.js') (restart OpenCode)"
    }
    if ($t -eq 'gemini') {
      $commandDir = Join-Path $configDir 'commands'
      $target = Join-Path $commandDir 'jod'
      New-Item -ItemType Directory -Force -Path $commandDir | Out-Null
      if (Test-Path $target) { Remove-Item $target -Recurse -Force }
      Copy-Item (Join-Path $src 'gemini\jod') $target -Recurse
      Write-Host "jod: installed the /jod:* commands -> $target"
    }
  }
  Write-Host 'jod: next, run /jod:init (or ask your agent to use the jod-init skill) in your repo.'
} finally {
  if ($tmp) { Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue }
}
