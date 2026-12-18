# Linux Guide

- Run `chmod +x run.sh && ./run.sh`.
- Distribution detection reads `/etc/os-release` safely without executing it.
- Supported package managers: `apt` (Debian/Ubuntu), `dnf` (Fedora/RHEL), `pacman` (Arch), `zypper` (openSUSE), `apk` (Alpine).
- `sudo` is requested only when installing system packages, never for read-only scans or local Git configuration.
