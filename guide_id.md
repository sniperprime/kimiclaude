# kimiclaude — Panduan Teknis

**Menjalankan Claude Code terhadap coding API milik Kimi.**

---

## Daftar Isi

1. [Arsitektur & Konsep](#1-arsitektur--konsep)
2. [Persyaratan](#2-persyaratan)
3. [Instalasi](#3-instalasi)
4. [Konfigurasi API Key](#4-konfigurasi-api-key)
5. [Variabel Lingkungan yang Diinjeksi](#5-variabel-lingkungan-yang-diinjeksikan)
6. [Pemetaan Model](#6-pemetaan-model)
7. [Perintah & Subcommand](#7-perintah--subcommand)
8. [Keamanan & Risk Profile](#8-keamanan--risk-profile)
9. [Troubleshooting](#9-troubleshooting)
10. [Uninstall](#10-uninstall)

---

## 1. Arsitektur & Konsep

`kimiclaude` adalah shell wrapper yang mengkonfigurasi Claude Code CLI agar
menargetkan Anthropic-compatible coding API milik Kimi, bukan endpoint
Anthropic asli.

### Alur Eksekusi

```
kimiclaude "task"
  → resolve API key (config file / env / interactive prompt)
  → export env vars (BASE_URL, API_KEY, model overrides, context window)
  → exec claude --dangerously-skip-permissions "$@"
```

Wrapper ini menggunakan `exec` untuk menggantikan prosesnya sendiri dengan Claude Code,
sehingga semua argumen diteruskan secara transparan tanpa overhead tambahan.

### Komponen

| Komponen | Peran |
|----------|-------|
| **Claude Code CLI** | LLM harness utama — menangani agentic loop, tool use, dan session management |
| **Kimi coding API** | Anthropic-compatible inference endpoint — menerima request yang sama dengan format Anthropic API |
| **kimiclaude** | Konfigurator — menginjeksi env vars agar Claude Code menargetkan Kimi |

---

## 2. Persyaratan

| Prasyarat | Keterangan |
|-----------|-------------|
| Claude Code CLI | Harus terinstall di `PATH`. Panduan: [docs.claude.com/en/docs/claude-code](https://docs.claude.com/en/docs/claude-code) |
| Kimi API Key | Diperlukan untuk autentikasi. Dapatkan melalui [api.kimi.com](https://api.kimi.com) |
| Shell | Bash atau Zsh (macOS/Linux), PowerShell/CMD/Git Bash/WSL (Windows) |

---

## 3. Instalasi

### macOS / Linux

```bash
curl -fsSL https://raw.githubusercontent.com/YOUR_USERNAME/kimiclaude/main/install.sh | bash
```

Skrip installer:
- Mengunduh binary `kimiclaude` ke `~/.local/bin` (default, atau `$KIMICLAUDE_BIN_DIR`)
- Menyetel permission executable (`chmod +x`)
- Memvalidasi bahwa target directory ada di `PATH` — jika tidak, mencetak `export`
  line yang perlu ditambahkan ke shell profile

### Windows (PowerShell)

```powershell
irm https://raw.githubusercontent.com/YOUR_USERNAME/kimiclaude/main/install.ps1 | iex
```

Skrip installer:
- Mengunduh `kimiclaude.ps1` ke `%LOCALAPPDATA%\Programs\kimiclaude`
- Membuat `.cmd` shim untuk kompatibilitas CMD/PowerShell
- Menambahkan directory ke user `PATH` secara persisten

> Pada Windows, Git Bash dan WSL dapat menggunakan installer macOS/Linux.

---

## 4. Konfigurasi API Key

### Urutan Resolusi Key

kimiclaude menyelesaikan API key dengan prioritas berikut:

```
1. kimiclaude config <KEY>   — inline via subcommand
2. config file               — tersimpan dari sesi sebelumnya
3. KIMI_API_KEY env var      — fallback environment variable
4. interactive prompt        — diminta secara interaktif
```

Jika key ditemukan melalui env var `KIMI_API_KEY`, key tersebut otomatis
disimpan ke config file untuk sesi berikutnya.

### Lokasi Penyimpanan

| Platform | Path |
|----------|------|
| macOS / Linux | `$XDG_CONFIG_HOME/kimiclaude/config` (fallback: `~/.config/kimiclaude/config`) |
| Windows | `%APPDATA%\kimiclaude\config` |

File disimpan sebagai plaintext dengan permission `600` (Unix) atau ACL
user-only (Windows).

### Manajemen Key

```bash
kimiclaude change-key           # prompt interaktif
kimiclaude change-key <KEY>     # tanpa prompt
kimiclaude reset                # hapus key tersimpan
```

Alias yang diterima: `config`, `set-key`, `change`.

---

## 5. Variabel Lingkungan yang Diinjeksi

kimiclaude mengekspor variabel berikut sebelum menjalankan Claude Code:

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

| Variabel | Fungsi |
|----------|--------|
| `ANTHROPIC_BASE_URL` | Mengalihkan semua API call dari Anthropic ke endpoint Kimi |
| `ANTHROPIC_API_KEY` | Kredensial autentikasi |
| `ANTHROPIC_MODEL` / `*_DEFAULT_*_MODEL` | Override model default di setiap tier |
| `CLAUDE_CODE_SUBAGENT_MODEL` | Model yang digunakan untuk spawned subagents |
| `CLAUDE_CODE_EFFORT_LEVEL` | Set ke `high` — menaikkan reasoning effort |
| `CLAUDE_CODE_AUTO_COMPACT_WINDOW` | Jumlah token saat Claude Code mulai auto-compact context |
| `CLAUDE_CODE_MAX_CONTEXT_TOKENS` | Membatasi context window agar sesuai limit model Kimi |
| `API_TIMEOUT_MS` | Timeout 50 menit — mengakomodasi long-context agentic calls pada Kimi |

---

## 6. Pemetaan Model

| Model | Tier Claude Code | Use Case |
|-------|-----------------|----------|
| `k3` | Default / Fable / Opus | Sesi utama, tugas reasoning kompleks |
| `kimi-for-coding` | Sonnet / Haiku / Subagent | Sub-tugas mid-complexity dan ringan, pencarian kode, agent pembantu |

Pemetaan ini memastikan Claude Code menggunakan model yang sesuai dengan tier
yang diminta oleh internal routing, tanpa intervensi manual dari user.

---

## 7. Perintah & Subcommand

### Penggunaan Standar

```bash
kimiclaude                          # masuk ke sesi interaktif
kimiclaude "refactor this module"   # single-turn prompt
kimiclaude --help                   # delegasi ke claude --help
```

Semua argumen positional dan flags diteruskan langsung ke Claude Code.

### Subcommand

| Perintah | Alias | Deskripsi |
|----------|-------|-----------|
| `change-key [KEY]` | `config`, `set-key`, `change` | Set atau update API key |
| `reset` | — | Hapus config file |
| `update` | `upgrade` | Pull versi terbaru (re-run installer) |

---

## 8. Keamanan & Risk Profile

### `--dangerously-skip-permissions`

kimiclaude selalu menjalankan Claude Code dengan flag ini. Artinya seluruh tool use
(file write, shell execution, dll.) dieksekusi tanpa approval prompt.

**Implikasi:**
- Claude memiliki akses penuh ke filesystem dalam scope working directory
- Shell commands dieksekusi tanpa konfirmasi
- Perubahan file bersifat langsung dan irreversible (tanpa sandboxing)

**Mitigasi yang direkomendasikan:**
- Jalankan dalam directory proyek terisolasi
- Selalu commit ke version control sebelum sesi
- Pertimbangkan untuk tidak menggunakan `kimiclaude` pada repositori yang berisi
  secrets atau konfigurasi produksi

### Penyimpanan Kredensial

API key disimpan sebagai plaintext. Meskipun file permission dibatasi ke
user-only, kredensial ini dapat diakses oleh proses apapun yang berjalan di
bawah user yang sama. Perlakukan seperti kredensial lokal lainnya.

---

## 9. Troubleshooting

### `kimiclaude: command not found`

Instalasi belum di `PATH`. Tambahkan directory ke shell profile:

```bash
# Bash
echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.bashrc && source ~/.bashrc

# Zsh
echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.zshrc && source ~/.zshrc
```

Windows: buka terminal baru setelah instalasi. Jika masih gagal, tambahkan
`%LOCALAPPDATA%\Programs\kimiclaude` ke user `Path` secara manual via
System Properties → Environment Variables.

### `claude: command not found`

Claude CLI belum terinstall. Install terlebih dahulu:
[docs.claude.com/en/docs/claude-code](https://docs.claude.com/en/docs/claude-code).

### `Invalid API key` / `Authentication failed`

Key tidak valid atau expired. Verifikasi dan rotasi:

```bash
kimiclaude change-key
```

### Timeout pada respons panjang

`API_TIMEOUT_MS` sudah diset ke 3.000.000ms (50 menit). Jika masih timeout,
kemungkinan terdapat masalah jaringan atau rate limiting dari Kimi. Periksa
status layanan dan coba kurangi ukuran context window.

---

## 10. Uninstall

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

Uninstall kimiclaude tidak menghapus Claude Code CLI. Untuk menghapus Claude CLI,
lihat dokumentasi Anthropic.

---

*Repository: `github.com/YOUR_USERNAME/kimiclaude` (perbarui link ini setelah dipublikasikan)*
