# kimiclaude

Run [Claude Code](https://docs.claude.com/en/docs/claude-code) against
[Kimi](https://www.kimi.com)'s Anthropic-compatible coding API.

Install once with a single command, enter your Kimi API key once (it asks
you interactively if you haven't included it yet), and from then on just run
`kimiclaude` — it sets all the env vars and launches `claude` for you.

> Requires the `claude` CLI to already be installed
> ([instructions](https://docs.claude.com/en/docs/claude-code)).
> Get a Kimi API key at [api.kimi.com](https://api.kimi.com).

## Guides

- [Technical Guide (English)](guide_en.md)
- [Panduan Teknis (Bahasa Indonesia)](guide_id.md)

## Acknowledgments

This project is adapted from
[zclaude](https://github.com/sniperprime/zclaude), which is itself based on
[deepclaude](https://github.com/RafiulM/deepclaude) by
[Rafiul Islam](https://github.com/RafiulM), re-targeted here for
[Kimi](https://www.kimi.com)'s coding API.

## Install (one command)

### macOS / Linux

```bash
curl -fsSL https://raw.githubusercontent.com/sniperprime/kimiclaude/main/install.sh | bash
```

Installs a single `kimiclaude` script into `~/.local/bin`. If that directory
isn't on your `PATH`, the installer prints the line to add.

> **Getting a `429` from `raw.githubusercontent.com`?** GitHub rate-limits
> that endpoint per source IP — wait a minute and retry, or clone the repo
> instead and run the installer locally:
>
> ```bash
> git clone --depth 1 https://github.com/sniperprime/kimiclaude.git /tmp/kimiclaude
> bash /tmp/kimiclaude/install.sh
> ```

### Windows (PowerShell)

```powershell
irm https://raw.githubusercontent.com/sniperprime/kimiclaude/main/install.ps1 | iex
```

Installs `kimiclaude` into `%LOCALAPPDATA%\Programs\kimiclaude` and adds it
to your user `PATH`. Open a **new** terminal afterward.

> **Getting a `429` from `raw.githubusercontent.com`?** GitHub rate-limits
> that endpoint per source IP — wait a minute and retry, or clone the repo
> instead and run the installer locally:
>
> ```powershell
> git clone --depth 1 https://github.com/sniperprime/kimiclaude.git $env:TEMP\kimiclaude
> & "$env:TEMP\kimiclaude\install.ps1"
> ```

> On Windows you can also use the macOS/Linux command above from **Git Bash**
> or **WSL**.

## Use

First run asks for your Kimi API key (hidden input) and saves it:

```bash
kimiclaude
```

Every run after that just works — same key, no prompt. Any arguments pass
straight through to `claude`:

```bash
kimiclaude "refactor this module"
kimiclaude --help
```

### Ways to provide the key

The key is resolved in this order:

1. `kimiclaude config <KEY>` — set it inline, no prompt.
2. The stored config file — set on a previous run.
3. `KIMI_API_KEY` environment variable — used and saved for next time.
4. Interactive prompt — asked for automatically if none of the above is set.

## Manage your key

```bash
kimiclaude change-key        # change the stored key (interactive prompt)
kimiclaude change-key <KEY>  # change the key without a prompt
kimiclaude reset             # delete the stored key
```

`config`, `set-key`, and `change` are accepted as aliases for `change-key`.

## Update

```bash
kimiclaude update    # pull the latest version (re-runs the installer)
```

| Platform        | Where the key is stored                          |
| --------------- | -------------------------------------------------- |
| macOS / Linux   | `~/.config/kimiclaude/config` (perms `600`)       |
| Windows         | `%APPDATA%\kimiclaude\config` (ACL: you only)     |

It is stored in plaintext on your machine — anyone with access to your user
account can read it. Treat it like any other local credential.

## What it sets

```sh
ANTHROPIC_BASE_URL="https://api.kimi.com/coding/"
ANTHROPIC_API_KEY="<your Kimi API key>"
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

Then runs: `claude --dangerously-skip-permissions "$@"`

Model tiers: `k3` for the main session, fable tier, and opus tier;
`kimi-for-coding` for the sonnet tier, the haiku tier, and spawned
subagents. `CLAUDE_CODE_AUTO_COMPACT_WINDOW` and
`CLAUDE_CODE_MAX_CONTEXT_TOKENS` are set to 262144 tokens to match Kimi's
context window. `API_TIMEOUT_MS` raises Claude Code's request timeout so
long-context agentic calls don't get cut off mid-flight.

> **Note:** `--dangerously-skip-permissions` lets Claude run tools without
> per-action approval prompts. Convenient, but it means commands and file
> edits execute without asking. Use it in a directory you trust.

## Reference: official Kimi documentation

kimiclaude automates the setup described in Kimi's own third-party tools
guide for Claude Code. If you'd rather configure things by hand instead of
using this wrapper, follow the steps at:

https://www.kimi.com/code/docs/en/third-party-tools/claude-code.html

### Membership tiers & available models

| Plan | Available models | Context limit |
| --- | --- | --- |
| Andante | `kimi-for-coding` | 262,144 |
| Moderato | `k3` or `kimi-for-coding` | 262,144 |
| Allegretto+ | `k3`, `kimi-for-coding`, `kimi-for-coding-highspeed` | 1M (K3), 262K (K2.7) |

> kimiclaude defaults `ANTHROPIC_MODEL` to `k3` with a 262,144-token context
> window. If your plan supports the 1M-token `k3[1m]` model, you can
> override `ANTHROPIC_MODEL`, `CLAUDE_CODE_AUTO_COMPACT_WINDOW`, and
> `CLAUDE_CODE_MAX_CONTEXT_TOKENS` yourself after `kimiclaude` sets its
> defaults — see the official docs above for exact values.

### Verifying the connection

Inside a running Claude Code session, run `/status` — the Base URL shown
should read `https://api.kimi.com/coding/`.

### Adjusting reasoning effort mid-session

Use `/effort` inside a session to change how hard K3 thinks. Claude Code's
effort levels map to Kimi's K3 levels as follows:

| Claude Code level | K3 level |
| --- | --- |
| low | low |
| medium | high |
| high | high |
| xhigh | max |
| max | max |
| (not set / default) | high |

kimiclaude sets `CLAUDE_CODE_EFFORT_LEVEL=high` by default, which matches
the mapping's default.

## Uninstall

**macOS / Linux**

```bash
rm ~/.local/bin/kimiclaude
rm -rf ~/.config/kimiclaude
```

**Windows (PowerShell)**

```powershell
Remove-Item -Recurse -Force "$env:LOCALAPPDATA\Programs\kimiclaude"
Remove-Item -Recurse -Force "$env:APPDATA\kimiclaude"
```
