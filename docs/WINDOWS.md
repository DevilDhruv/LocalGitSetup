# Windows Guide (Windows 10 & 11)

- Launch with `.\Run.bat` or `.\Run.ps1` (works in Windows PowerShell 5.1 and PowerShell 7+).
- Package manager priority: `winget` -> `choco` -> `scoop` -> official Git for Windows / GitHub CLI installers.
- Read-only scans (`Run.bat -Scan`) never require Administrator privileges.
- Recommended HTTPS credential helper: **Git Credential Manager** (bundled with Git for Windows).

## Fixing PowerShell Execution Policy / Downloaded ZIP Blocks
If Windows blocks `.\Run.ps1` with *"not digitally signed"* or *"running scripts is disabled"*:
1. **Recommended**: Run `.\Run.bat` (it automatically launches PowerShell with `-ExecutionPolicy Bypass`).
2. **Or unblock the extracted folder** in PowerShell:
   ```powershell
   Get-ChildItem -Recurse .\LocalGitSetup -Filter *.ps1 | Unblock-File
   powershell -NoProfile -ExecutionPolicy Bypass -File .\Run.ps1
   ```
