# kimiclaude — Technical Guide

**Running Claude Code against Kimi's coding API.**

---

## Table of Contents

1. [Architecture & Concepts](#1-architecture--concepts)
2. [Prerequisites](#2-prerequisites)
3. [Installation](#3-installation)
4. [API Key Configuration](#4-api-key-configuration)
5. [Injected Environment Variables](#5-injected-environment-variables)
6. [Model Mapping](#6-model-mapping)
7. [Commands & Subcommands](#7-commands--subcommands)
8. [Security & Risk Profile](#8-security--risk-profile)
9. [Troubleshooting](#9-troubleshooting)
10. [Official Kimi Documentation & Manual Setup](#10-official-kimi-documentation--manual-setup)
11. [Uninstall](#11-uninstall)

---

## 1. Architecture & Concepts

`kimiclaude` is a shell wrapper that configures the Claude Code CLI to target
Kimi's Anthropic-compatible coding API instead of the native Anthropic
endpoint.

### Execution Flow

```
kimiclaude "task"
  → resolve API key (config file / env / interactive prompt)
  → export env vars (BASE_URL, API_KEY, model overrides, context window)
  → exec claude --dangerously-skip-permissions "$@"
```

The wrapper uses `exec` to replace its own process with Claude Code, so all
arguments are forwarded transparently with no additional overhead.

### Components

| Component | Role |
|-----------|------|
| **Claude Code CLI** | Primary LLM harness — handles the agentic loop, tool use, and session management |
| **Kimi coding API** | Anthropic-compatible inference endpoint — accepts requests in the same format as the Anthropic API |
| **kimiclaude** | Configurator — injects env vars so Claude Code targets Kimi |

---

## 2. Prerequisites

| Prerequisite | Details |
|-------------|---------|
| Claude Code CLI | Must be installed on `PATH`. Setup guide: [docs.claude.com/en/docs/claude-code](https://docs.claude.com/en/docs/claude-code) |
| Kimi API Key | Required for authentication. Obtain via [api.kimi.com](https://api.kimi.com) |
| Shell | Bash or Zsh (macOS/Linux); PowerShell, CMD, Git Bash, or WSL (Windows) |

---

## 3. Installation

### macOS / Linux

```bash
curl -fsSL https://raw.githubusercontent.com/sniperprime/kimiclaude/main/install.sh | bash
```

The installer script:
- Downloads the `kimiclaude` binary to `~/.local/bin` (default, or `$KIMICLAUDE_BIN_DIR` if set)
- Sets the executable permission (`chmod +x`)
- Validates that the target directory is on `PATH` — if not, prints the `export`
  line to add to your shell profile

### Windows (PowerShell)

```powershell
irm https://raw.githubusercontent.com/sniperprime/kimiclaude/main/install.ps1 | iex
```

The installer script:
- Downloads `kimiclaude.ps1` to `%LOCALAPPDATA%\Programs\kimiclaude`
- Creates a `.cmd` shim for CMD and PowerShell compatibility
- Adds the install directory to the user `PATH` persistently

> On Windows, Git Bash and WSL can use the macOS/Linux installer.

---

## 4. API Key Configuration

### Key Resolution Order

kimiclaude resolves the API key with the following priority:

```
1. kimiclaude config <KEY>   — inline via subcommand
2. config file               — stored from a previous session
3. KIMI_API_KEY env var      — fallback environment variable
4. interactive prompt        — requested interactively
```

If the key is found via the `KIMI_API_KEY` environment variable, it is
automatically saved to the config file for subsequent sessions.

### Storage Locations

| Platform | Path |
|----------|------|
| macOS / Linux | `$XDG_CONFIG_HOME/kimiclaude/config` (fallback: `~/.config/kimiclaude/config`) |
| Windows | `%APPDATA%\kimiclaude\config` |

The file is stored as plaintext with `600` permissions (Unix) or user-only ACL
(Windows).

### Key Management

```bash
kimiclaude change-key           # interactive prompt
kimiclaude change-key <KEY>     # no prompt
kimiclaude reset                # delete stored key
```

Accepted aliases: `config`, `set-key`, `change`.

---

## 5. Injected Environment Variables

kimiclaude exports the following variables before launching Claude Code:

```sh
ANTHROPIC_BASE_URL="https://api.kimi.com/coding/"
ANTHROPIC_API_KEY="<resolved API key>"
ANTHROPIC_MODEL="k3"
ANTHROPIC_DEFAULT_FABLE_MODEL="k3"
ANTHROPIC_DEFAULT_OPUS_MODEL="k3"
ANTHROPIC_DEFAULT_SONNET_MODEL="kimi-for-coding"
ANTHROPIC_DEFAULT_HAIKU_MODEL="kimi-for-coding"
CLAUDE_CODE_SUBAGENT_MODEL="kimi-for-coding"
CLAUDE_CODE_EFFORT_LEVEL="high"
CLAUDE_CODE_AUTO_COMPACT_WINDOW="262144"
CLAUDE_CODE_MAX_CONTEXT_TOKENS="262144"
API_TIMEOUT_MS="3000000"
```

| Variable | Purpose |
|----------|---------|
| `ANTHROPIC_BASE_URL` | Redirects all API calls from Anthropic to the Kimi endpoint |
| `ANTHROPIC_API_KEY` | Authentication credential |
| `ANTHROPIC_MODEL` / `*_DEFAULT_*_MODEL` | Override default models at each tier |
| `CLAUDE_CODE_SUBAGENT_MODEL` | Model used for spawned subagents |
| `CLAUDE_CODE_EFFORT_LEVEL` | Set to `high` — raises reasoning effort |
| `CLAUDE_CODE_AUTO_COMPACT_WINDOW` | Token count at which Claude Code starts auto-compacting context |
| `CLAUDE_CODE_MAX_CONTEXT_TOKENS` | Caps the context window to match Kimi's model limits |
| `API_TIMEOUT_MS` | 50-minute timeout — accommodates long-context agentic calls on Kimi |

---

## 6. Model Mapping

| Model | Claude Code Tier | Use Case |
|-------|-----------------|----------|
| `k3` | Default / Fable / Opus | Primary session, complex reasoning tasks |
| `kimi-for-coding` | Sonnet / Haiku / Subagent | Mid- and lightweight-complexity subtasks, code search, helper agents |

This mapping ensures Claude Code uses the appropriate model for the tier
requested by its internal routing, with no manual intervention required.

---

## 7. Commands & Subcommands

### Standard Usage

```bash
kimiclaude                          # interactive session
kimiclaude "refactor this module"   # single-turn prompt
kimiclaude --help                   # delegates to claude --help
```

All positional arguments and flags are forwarded directly to Claude Code.

### Subcommands

| Command | Aliases | Description |
|---------|---------|-------------|
| `change-key [KEY]` | `config`, `set-key`, `change` | Set or update the API key |
| `reset` | — | Delete the config file |
| `update` | `upgrade` | Pull the latest version (re-runs the installer) |

---

## 8. Security & Risk Profile

### `--dangerously-skip-permissions`

kimiclaude always launches Claude Code with this flag. All tool use (file writes,
shell execution, etc.) is executed without an approval prompt.

**Implications:**
- Claude has full access to the filesystem within the working directory scope
- Shell commands are executed without confirmation
- File changes are immediate and irreversible (no sandboxing)

**Recommended mitigations:**
- Run within an isolated project directory
- Always commit to version control before a session
- Avoid using `kimiclaude` on repositories containing secrets or production configs

### Credential Storage

The API key is stored as plaintext. Although file permissions are restricted to
user-only, the credential is accessible to any process running under the same
user. Treat it like any other local credential.

---

## 9. Troubleshooting

### `kimiclaude: command not found`

The installation directory is not on `PATH`. Add it to your shell profile:

```bash
# Bash
echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.bashrc && source ~/.bashrc

# Zsh
echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.zshrc && source ~/.zshrc
```

Windows: open a new terminal after installation. If the issue persists, manually
add `%LOCALAPPDATA%\Programs\kimiclaude` to the user `Path` via System Properties
→ Environment Variables.

### `claude: command not found`

Claude CLI is not installed. Install it first:
[docs.claude.com/en/docs/claude-code](https://docs.claude.com/en/docs/claude-code).

### `Invalid API key` / `Authentication failed`

The key is invalid or expired. Verify and rotate:

```bash
kimiclaude change-key
```

### Timeout on long responses

`API_TIMEOUT_MS` is set to 3,000,000ms (50 minutes). If timeouts persist, there may
be a network issue or rate limiting from Kimi. Check the service status and consider
reducing the context window size.

---

## 10. Official Kimi Documentation & Manual Setup

`kimiclaude` automates the setup steps Kimi documents for wiring Claude Code
up to their coding API. If you'd rather skip the wrapper and configure
things by hand, follow the official walkthrough here:

https://www.kimi.com/code/docs/en/third-party-tools/claude-code.html

### Membership tiers and model availability

Which models — and how much context — you get access to depends on your
Kimi plan:

| Plan | Available models | Context limit |
|------|-------------------|----------------|
| Andante | `kimi-for-coding` | 262,144 |
| Moderato | `k3` or `kimi-for-coding` | 262,144 |
| Allegretto+ | `k3`, `kimi-for-coding`, `kimi-for-coding-highspeed` | 1M (K3), 262K (K2.7) |

`kimiclaude` ships with `ANTHROPIC_MODEL` set to `k3` and a 262,144-token
context window, which works out of the box on any tier. Allegretto+
subscribers who want the full 1M-token `k3[1m]` model can override
`ANTHROPIC_MODEL`, `CLAUDE_CODE_AUTO_COMPACT_WINDOW`, and
`CLAUDE_CODE_MAX_CONTEXT_TOKENS` after `kimiclaude` sets its defaults —
the official docs above list the exact values to use.

### Confirming you're actually talking to Kimi

Once a session is running, type `/status`. The Base URL field should read
`https://api.kimi.com/coding/`. If it still points at Anthropic's endpoint,
the env vars didn't take — check that you launched the session through
`kimiclaude` and not a plain `claude` in a shell where the variables weren't
exported.

### Tuning reasoning effort on the fly

The `/effort` slash command lets you change how hard K3 thinks mid-session
without restarting. Claude Code's effort levels map onto Kimi's K3 levels
like this:

| Claude Code level | K3 level |
|--------------------|----------|
| low | low |
| medium | high |
| high | high |
| xhigh | max |
| max | max |
| unset (default) | high |

`kimiclaude` sets `CLAUDE_CODE_EFFORT_LEVEL=high` out of the box, which
already lands on the mapping's default — you generally only need `/effort`
to dial it down for cheaper/faster responses or up to `max` for gnarlier
problems.

---

## 11. Uninstall

### macOS / Linux

```bash
rm ~/.local/bin/kimiclaude
rm -rf ~/.config/kimiclaude
```

### Windows (PowerShell)

```powershell
Remove-Item -Recurse -Force "$env:LOCALAPPDATA\Programs\kimiclaude"
Remove-Item -Recurse -Force "$env:APPDATA\kimiclaude"
```

Uninstalling kimiclaude does not remove the Claude Code CLI. To uninstall Claude CLI,
refer to the Anthropic documentation.

---

*Repository: `github.com/sniperprime/kimiclaude` (update this link once published)*
