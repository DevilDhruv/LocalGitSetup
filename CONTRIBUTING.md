# Contributing to LocalGitSetup

1. Keep Linux/macOS scripts compatible with Bash 3.2+ and Windows scripts compatible with PowerShell 5.1 & 7+.
2. Quote all file paths and variables to safely handle spaces and Unicode filenames.
3. Never use `eval` on untrusted input and never log secrets or private SSH keys.
4. Run `./tests/test-runner.sh` before opening a pull request.
