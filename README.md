# LocalGitSetup — Cross-Platform Git & GitHub Setup Assistant

[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)
[![Platforms](https://img.shields.io/badge/OS-Windows%20%7C%20Linux%20%7C%20macOS-blue)](#)

**LocalGitSetup** is a safe, beginner-friendly, zero-dependency cross-platform assistant for installing, configuring, authenticating, and troubleshooting **Git** and **GitHub CLI (`gh`)** on Windows 10/11, Linux, and macOS.

## Quick Start

### Windows (PowerShell 5.1 / 7+)
```powershell
git clone YOUR_REPOSITORY_URL
cd LocalGitSetup
.\Run.bat
```

### Linux & macOS (Bash)
```bash
chmod +x run.sh
./run.sh
```

> Never execute unreviewed remote scripts blindly—inspect local scripts first or run with `--dry-run` / `-DryRun` to preview every operation.

## Features
- **Automatic OS & Package Manager Detection** — Windows (`winget`, `choco`, `scoop`), Linux (`/etc/os-release` + `apt`, `dnf`, `pacman`, `zypper`, `apk`), macOS (`brew`, Apple Command Line Tools).
- **Independent Git & GitHub CLI Management** — Detects, installs, and verifies `git` and `gh` separately.
- **Guided Git Identity Wizard** — Global vs. Local scope with confirmation before modifying existing values.
- **Secure GitHub Authentication** — Uses official `gh auth login` (browser / device-code), never asks for passwords, never logs tokens.
- **SSH & HTTPS Assistants** — Ed25519 key generation without ever overwriting existing keys or exposing private keys; native credential helper guidance (GCM, `osxkeychain`, `gh auth setup-git`).
- **Project Connection, Cloning & Creation** — Initialize local folders with `.gitignore` & `README.md` templates, connect to GitHub safely without force-pushing, clone without overwriting, or create repos via `gh repo create`.
- **15-Action Git Workflow Helper & Diagnostics** — Plain-language fixes for common Git errors (`Permission denied (publickey)`, `non-fast-forward`, `dubious ownership`, etc.).
- **Backup, Rollback & Redacted Local Logging** — Every run logs locally to `logs/session-.../` with automatic token/credential redaction and reversible backups in `backups/`.

## CLI Options
```bash
./run.sh --scan | --install-git | --install-gh | --configure-git | --auth | --clone | --create-repo | --connect | --diagnostics | --restore | --dry-run | --help | --version
```
(Windows equivalents: `Run.bat -Scan`, `-InstallGit`, `-InstallGH`, `-ConfigureGit`, `-Auth`, `-Clone`, `-CreateRepo`, `-Connect`, `-Diagnostics`, `-Restore`, `-DryRun`, `-Help`, `-Version`.)

## Documentation
- [Windows Guide](docs/WINDOWS.md)
- [Linux Guide](docs/LINUX.md)
- [macOS Guide](docs/MACOS.md)
- [Git & GitHub Basics for Beginners](docs/GIT_BASICS.md)
- [GitHub Authentication Guide](docs/GITHUB_AUTHENTICATION.md)
- [SSH Setup Guide](docs/SSH_SETUP.md)
- [Troubleshooting](docs/TROUBLESHOOTING.md)
- [FAQ](docs/FAQ.md)
