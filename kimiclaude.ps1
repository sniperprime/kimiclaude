# kimiclaude — run Claude Code against Kimi's Anthropic-compatible coding API (Windows).
#
# Key resolution order:
#   1. `kimiclaude config [KEY]`  — set/replace the stored key (inline or prompt)
#   2. stored config file         — set on a previous run
#   3. $env:KIMI_API_KEY          — used and saved for next time
#   4. interactive prompt         — asks for the key if you haven't included it yet

$ErrorActionPreference = 'Stop'

$ConfigDir  = Join-Path $env:APPDATA 'kimiclaude'
$ConfigFile = Join-Path $ConfigDir 'config'

function Save-Key([string]$Key) {
  $Key = $Key.Trim()
  if ([string]::IsNullOrEmpty($Key)) {
    Write-Host 'Refusing to save an empty key.'
    return
  }
  New-Item -ItemType Directory -Force -Path $ConfigDir | Out-Null
  Set-Content -Path $ConfigFile -Value ("KIMI_API_KEY=" + $Key) -Encoding ASCII
  # Restrict the file to the current user only.
  try {
    $acl  = New-Object System.Security.AccessControl.FileSecurity
    $acl.SetAccessRuleProtection($true, $false)
    $rule = New-Object System.Security.AccessControl.FileSystemAccessRule(
      "$env:USERDOMAIN\$env:USERNAME", 'FullControl', 'Allow')
    $acl.AddAccessRule($rule)
    Set-Acl -Path $ConfigFile -AclObject $acl
  } catch { }
  Write-Host "Key saved to $ConfigFile"
}

function Get-Key {
  if (-not (Test-Path $ConfigFile)) { return $null }
  foreach ($line in Get-Content $ConfigFile) {
    if ($line -like 'KIMI_API_KEY=*') {
      return $line.Substring('KIMI_API_KEY='.Length)
    }
  }
  return $null
}

function Invoke-Setup {
  Write-Host ''
  Write-Host '+------------------------------------------+'
  Write-Host '|  kimiclaude - first-time setup            |'
  Write-Host '+------------------------------------------+'
  Write-Host ''
  Write-Host "Claude Code will run against Kimi's coding API."
  Write-Host 'You only need to enter your key once.'
  Write-Host 'Get a key: https://api.kimi.com'
  Write-Host ''
  for ($i = 0; $i -lt 3; $i++) {
    $secure = Read-Host -AsSecureString 'Kimi API key'
    $bstr   = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure)
    $key    = [Runtime.InteropServices.Marshal]::PtrToStringAuto($bstr)
    [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr)
    $key = $key.Trim()
    if ($key) { Save-Key $key; return }
    Write-Host "Key can't be empty."
  }
  Write-Host 'Aborting after 3 empty attempts.'
  exit 1
}

# --- subcommands -----------------------------------------------------------
if ($args.Count -ge 1) {
  switch -Regex ($args[0]) {
    '^(config|--config|set-key|--set-key|change|--change|change-key|--change-key)$' {
      if ($args.Count -ge 2) { Save-Key $args[1] } else { Invoke-Setup }
      Write-Host "Done. Run 'kimiclaude' to start."
      exit 0
    }
    '^(reset|--reset)$' {
      if (Test-Path $ConfigFile) { Remove-Item $ConfigFile -Force }
      Write-Host 'Stored key removed.'
      exit 0
    }
    '^(update|--update|upgrade|--upgrade)$' {
      Write-Host 'Updating kimiclaude to the latest version...'
      try {
        irm 'https://raw.githubusercontent.com/YOUR_USERNAME/kimiclaude/main/install.ps1' | iex
      } catch {
        Write-Host ''
        Write-Host 'Update failed to fetch from raw.githubusercontent.com (it may be rate-limited).'
        Write-Host 'Wait a minute and retry, or install from a local clone:'
        Write-Host '  git clone --depth 1 https://github.com/YOUR_USERNAME/kimiclaude.git $env:TEMP\kimiclaude'
        Write-Host '  & "$env:TEMP\kimiclaude\install.ps1"'
        exit 1
      }
      exit 0
    }
  }
}

# --- resolve the key -------------------------------------------------------
$key = Get-Key

if (-not $key -and $env:KIMI_API_KEY) {
  $key = $env:KIMI_API_KEY.Trim()
  Write-Host 'Using KIMI_API_KEY from environment; saving for next time.'
  Save-Key $key
}

if (-not $key) {
  Invoke-Setup
  $key = Get-Key
}

if (-not $key) {
  Write-Host "No API key available. Run 'kimiclaude config' to set one."
  exit 1
}

# --- launch ----------------------------------------------------------------
if (-not (Get-Command claude -ErrorAction SilentlyContinue)) {
  Write-Host 'claude CLI not found on PATH.'
  Write-Host 'Install Claude Code first: https://docs.claude.com/en/docs/claude-code'
  exit 127
}

$env:ANTHROPIC_BASE_URL             = 'https://api.kimi.com/coding/'
$env:ANTHROPIC_API_KEY              = $key
$env:ANTHROPIC_MODEL                = 'k3'
$env:ANTHROPIC_DEFAULT_FABLE_MODEL  = $env:ANTHROPIC_MODEL
$env:ANTHROPIC_DEFAULT_OPUS_MODEL   = $env:ANTHROPIC_MODEL
$env:ANTHROPIC_DEFAULT_SONNET_MODEL = 'kimi-for-coding'
$env:ANTHROPIC_DEFAULT_HAIKU_MODEL  = 'kimi-for-coding'
$env:CLAUDE_CODE_SUBAGENT_MODEL     = 'kimi-for-coding'
$env:CLAUDE_CODE_EFFORT_LEVEL       = 'high'
$env:CLAUDE_CODE_AUTO_COMPACT_WINDOW = '262144'
$env:CLAUDE_CODE_MAX_CONTEXT_TOKENS  = '262144'
$env:API_TIMEOUT_MS                 = '3000000'

& claude --dangerously-skip-permissions @args
exit $LASTEXITCODE
