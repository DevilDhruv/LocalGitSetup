# Security Policy

- LocalGitSetup never asks for GitHub passwords and never stores tokens in plaintext files.
- Private SSH keys are never read, printed, backed up, or logged.
- Logs automatically redact GitHub tokens (`ghp_*`, `gho_*`, `github_pat_*`), `https://user:pass@` URLs, and Bearer headers.
- Report security issues privately via repository maintainers before public disclosure.
