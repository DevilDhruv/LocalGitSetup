<#
.SYNOPSIS
  LocalGitSetup v1.0.2 - Windows PowerShell 5.1 / 7+ Git & GitHub Setup Assistant.
  Hardened against PowerShell 5.1 NativeCommandError, UTF-8 BOM parsing, and PATH refresh issues.
#>
[CmdletBinding()]
param(
    [switch]$Scan,
    [switch]$InstallGit,
    [switch]$InstallGH,
    [switch]$ConfigureGit,
    [switch]$Auth,
    [switch]$Clone,
    [switch]$CreateRepo,
    [switch]$Connect,
    [switch]$Diagnostics,
    [switch]$DryRun,
    [switch]$Restore,
    [switch]$Help,
    [switch]$Version
)

# IMPORTANT: Keep Continue globally so Windows PowerShell 5.1 NEVER turns native stderr
# (e.g. from gh.exe or git.exe) into terminating NativeCommandError exceptions.
$ErrorActionPreference = "Continue"
$LGSRoot = $PSScriptRoot
$LGSVersion = "1.0.2"

if ($Version) { Write-Output "LocalGitSetup $LGSVersion"; exit 0 }
if ($Help) {
    Write-Host @"
LocalGitSetup v$LGSVersion - Windows Git & GitHub Setup Assistant
Usage: .\Run.bat [options]  or  .\Run.ps1 [options]
  -Scan          Read-only system, Git, and GitHub CLI scan
  -InstallGit    Install Git via winget / choco / scoop
  -InstallGH     Install GitHub CLI (gh)
  -ConfigureGit  Configure Git identity
  -Auth          Authenticate with GitHub CLI
  -Clone         Clone a GitHub repository
  -CreateRepo    Create a new GitHub repository
  -Connect       Connect an existing local folder to GitHub
  -Diagnostics   Diagnose common Git & GitHub issues
  -Restore       Restore a previous Git configuration backup
  -DryRun        Preview actions without modifying the system
  -Version       Show version
  -Help          Show this help
"@
    exit 0
}

# Local session logging with automatic secret redaction
$SessionId = "session-" + (Get-Date -Format "yyyy-MM-dd-HH-mm-ss")
$SessionDir = Join-Path (Join-Path $LGSRoot "logs") $SessionId
New-Item -ItemType Directory -Path $SessionDir -Force -ErrorAction SilentlyContinue | Out-Null
$SessionLog = Join-Path $SessionDir "session.log"
$ActionsLog = Join-Path $SessionDir "actions.json"
$ActionsList = New-Object System.Collections.ArrayList

function Invoke-NativeQuiet {
    # Safely run a native CLI (git/gh) without PS 5.1 throwing on stderr; returns ExitCode + Output
    param(
        [Parameter(Mandatory=$true)][string]$Exe,
        [string[]]$Arguments = @()
    )
    $oldPref = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    $out = ""
    $code = 1
    try {
        $raw = & $Exe @Arguments 2>&1
        $code = $LASTEXITCODE
        $out = ($raw | ForEach-Object { $_.ToString() }) -join "`n"
    } catch {
        $code = 1
        $out = $_.Exception.Message
    } finally {
        $ErrorActionPreference = $oldPref
    }
    return [PSCustomObject]@{ ExitCode = $code; Output = $out.Trim() }
}

function Update-LGSSessionPath {
    $machinePath = [System.Environment]::GetEnvironmentVariable("Path", "Machine")
    $userPath    = [System.Environment]::GetEnvironmentVariable("Path", "User")
    $combined    = @($machinePath, $userPath) -join ";"
    $extras = @(
        "C:\Program Files\GitHub CLI",
        "C:\Program Files\Git\cmd",
        "C:\Program Files\Git\usr\bin",
        (Join-Path $env:LOCALAPPDATA "Programs\Git\cmd"),
        (Join-Path $env:USERPROFILE "scoop\shims")
    )
    foreach ($dir in $extras) {
        if ($dir -and (Test-Path $dir) -and ($combined.IndexOf($dir, [System.StringComparison]::OrdinalIgnoreCase) -lt 0)) {
            $combined = "$combined;$dir"
        }
    }
    $env:Path = $combined
}

function Test-LGSToolReady {
    param([Parameter(Mandatory=$true)][ValidateSet("git","gh")][string]$Tool)
    if (Get-Command $Tool -ErrorAction SilentlyContinue) { return $true }
    Update-LGSSessionPath
    if (Get-Command $Tool -ErrorAction SilentlyContinue) { return $true }

    if ($Tool -eq "gh") {
        Write-Host "[X] GitHub CLI (gh) is not installed or not in PATH." -ForegroundColor Red
        Write-Host "    Tip: Git and GitHub CLI are separate tools." -ForegroundColor Yellow
        $ans = Read-Host "Would you like to install GitHub CLI now (Option 2)? [Y/n]"
        if ($ans -notmatch "^[nN]") {
            & (Join-Path $LGSRoot "scripts\windows\install-gh.ps1") -DryRun:$DryRun
            Update-LGSSessionPath
            if (Get-Command gh -ErrorAction SilentlyContinue) { return $true }
            Write-Host "[!] If installation finished, close and reopen Run.bat so Windows refreshes PATH." -ForegroundColor Yellow
        }
    } else {
        Write-Host "[X] Git is not installed or not in PATH." -ForegroundColor Red
        $ans = Read-Host "Would you like to install Git now (Option 1)? [Y/n]"
        if ($ans -notmatch "^[nN]") {
            & (Join-Path $LGSRoot "scripts\windows\install-git.ps1") -DryRun:$DryRun
            Update-LGSSessionPath
            if (Get-Command git -ErrorAction SilentlyContinue) { return $true }
            Write-Host "[!] If installation finished, close and reopen Run.bat so Windows refreshes PATH." -ForegroundColor Yellow
        }
    }
    return $false
}

function Protect-LGSSecrets {
    param([string]$Text)
    if ([string]::IsNullOrEmpty($Text)) { return $Text }
    $s = [regex]::Replace($Text, "gh[pousr]_[A-Za-z0-9_]+", "[REDACTED_TOKEN]")
    $s = [regex]::Replace($s, "github_pat_[A-Za-z0-9_]+", "[REDACTED_TOKEN]")
    $s = [regex]::Replace($s, "(https?://)[^/@\s]+:[^/@\s]+@", '$1[REDACTED]@')
    $s = [regex]::Replace($s, "-----BEGIN [A-Z0-9 ]*PRIVATE KEY-----", "[REDACTED_PRIVATE_KEY]")
    return $s
}

function Write-LGSLog {
    param([string]$Level, [string]$Message)
    $ts = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    Add-Content -Path $SessionLog -Value ("[$ts] [$Level] " + (Protect-LGSSecrets $Message)) -ErrorAction SilentlyContinue
}

function Add-LGSAction {
    param([string]$Action, [string]$Target, [string]$Status, [bool]$Approved = $false, [string]$Details = "")
    [void]$ActionsList.Add([PSCustomObject]@{
        timestamp = (Get-Date).ToString("o")
        action    = $Action
        target    = Protect-LGSSecrets $Target
        status    = $Status
        approved  = $Approved
        details   = Protect-LGSSecrets $Details
    })
    $ActionsList | ConvertTo-Json -Depth 5 | Set-Content -Path $ActionsLog -Encoding UTF8 -ErrorAction SilentlyContinue
    Write-LGSLog "INFO" "ACTION=$Action TARGET=$Target STATUS=$Status $Details"
}

function New-LGSBackup {
    param([string]$Label = "git-config", [string]$RepoDir = "")
    $ts = Get-Date -Format "yyyy-MM-dd-HH-mm-ss"
    $bdir = Join-Path (Join-Path $LGSRoot "backups") "backup-$ts-$Label"
    New-Item -ItemType Directory -Path $bdir -Force | Out-Null
    $gcfg = Join-Path $env:USERPROFILE ".gitconfig"
    if (Test-Path $gcfg) { Copy-Item $gcfg (Join-Path $bdir "global.gitconfig.bak") -Force }
    if ($RepoDir -and (Test-Path (Join-Path $RepoDir ".git\config"))) {
        Copy-Item (Join-Path $RepoDir ".git\config") (Join-Path $bdir "local.gitconfig.bak") -Force
        Set-Content -Path (Join-Path $bdir "repo_path.txt") -Value $RepoDir -Encoding UTF8
    }
    $sshCfg = Join-Path $env:USERPROFILE ".ssh\config"
    if (Test-Path $sshCfg) { Copy-Item $sshCfg (Join-Path $bdir "ssh_config.bak") -Force }
    @{ backup_id = (Split-Path -Leaf $bdir); created_at = $ts; label = $Label } | ConvertTo-Json | Set-Content -Path (Join-Path $bdir "metadata.json") -Encoding UTF8
    Add-LGSAction "BackupCreate" $bdir "SUCCESS" $true "Backed up config (no private keys)"
    return $bdir
}

function Get-LGSStatus {
    Update-LGSSessionPath
    $envInfo = & (Join-Path $LGSRoot "scripts\windows\detect-environment.ps1")
    $gitCmd = Get-Command git -ErrorAction SilentlyContinue
    $ghCmd  = Get-Command gh  -ErrorAction SilentlyContinue

    $gitVer = "none"; $gName = ""; $gEmail = ""
    if ($gitCmd) {
        $rVer = Invoke-NativeQuiet -Exe "git" -Arguments @("--version")
        if ($rVer.ExitCode -eq 0) { $gitVer = ($rVer.Output -split "`n")[0] }
        $rName = Invoke-NativeQuiet -Exe "git" -Arguments @("config", "--global", "--get", "user.name")
        if ($rName.ExitCode -eq 0) { $gName = $rName.Output }
        $rMail = Invoke-NativeQuiet -Exe "git" -Arguments @("config", "--global", "--get", "user.email")
        if ($rMail.ExitCode -eq 0) { $gEmail = $rMail.Output }
    }

    $ghVer = "none"; $ghAuth = $false
    if ($ghCmd) {
        $rGhVer = Invoke-NativeQuiet -Exe "gh" -Arguments @("--version")
        if ($rGhVer.ExitCode -eq 0) { $ghVer = ($rGhVer.Output -split "`n")[0] }
        $rAuth = Invoke-NativeQuiet -Exe "gh" -Arguments @("auth", "status")
        if ($rAuth.ExitCode -eq 0) { $ghAuth = $true }
    }

    $sshDir = Join-Path $env:USERPROFILE ".ssh"
    $sshCount = if (Test-Path $sshDir) { @(Get-ChildItem -Path $sshDir -Filter "*.pub" -ErrorAction SilentlyContinue).Count } else { 0 }

    $status = [PSCustomObject]@{
        Env = $envInfo; GitInstalled = [bool]$gitCmd; GitVersion = $gitVer
        GHInstalled = [bool]$ghCmd; GHVersion = $ghVer; GHAuthenticated = $ghAuth
        GitUserName = $gName; GitUserEmail = $gEmail; SshKeyCount = $sshCount
    }
    $status | ConvertTo-Json -Depth 5 | Set-Content -Path (Join-Path $SessionDir "system-info.json") -Encoding UTF8 -ErrorAction SilentlyContinue
    return $status
}

function Show-LGSDashboard {
    $st = Get-LGSStatus
    $pmList = @($st.Env.PackageManagers)
    $pmText = if ($pmList.Count -gt 0) { $pmList -join ", " } else { "none" }
    Write-Host ""
    Write-Host "=============================================" -ForegroundColor Cyan
    Write-Host ("  LOCAL GIT SETUP v{0}{1}" -f $LGSVersion, $(if ($DryRun) { "  [DRY-RUN]" } else { "" })) -ForegroundColor White
    Write-Host "=============================================" -ForegroundColor Cyan
    Write-Host ("Detected OS : {0} ({1})" -f $st.Env.OSCaption, $st.Env.Arch)
    Write-Host ("Pkg Managers: {0}" -f $pmText)
    Write-Host ""
    Write-Host "System Status:"
    if ($st.GitInstalled)      { Write-Host "[OK] Git installed ($($st.GitVersion))" -ForegroundColor Green } else { Write-Host "[X]  Git missing" -ForegroundColor Red }
    if ($st.GHInstalled)       { Write-Host "[OK] GitHub CLI installed ($($st.GHVersion))" -ForegroundColor Green } else { Write-Host "[X]  GitHub CLI missing" -ForegroundColor Red }
    if ($st.GitUserName)       { Write-Host "[OK] Git username configured ($($st.GitUserName))" -ForegroundColor Green } else { Write-Host "[X]  Git username missing" -ForegroundColor Red }
    if ($st.GitUserEmail)      { Write-Host "[OK] Git email configured ($($st.GitUserEmail))" -ForegroundColor Green } else { Write-Host "[X]  Git email missing" -ForegroundColor Red }
    if ($st.GHAuthenticated)   { Write-Host "[OK] GitHub CLI authenticated" -ForegroundColor Green } else { Write-Host "[X]  GitHub authentication incomplete" -ForegroundColor Red }
    if ($st.SshKeyCount -gt 0) { Write-Host "[OK] SSH public key(s) detected ($($st.SshKeyCount))" -ForegroundColor Green } else { Write-Host "[i]  No SSH keys detected (optional)" -ForegroundColor Cyan }
    return $st
}

function Invoke-LGSConfigureGit {
    if (-not (Test-LGSToolReady -Tool "git")) { return }
    $scopePick = Read-Host "Scope: [1] Global (--global) or [2] Local (--local) [default 1]"
    $scope = "--global"
    if ($scopePick -eq "2") {
        $chk = Invoke-NativeQuiet -Exe "git" -Arguments @("rev-parse", "--is-inside-work-tree")
        if ($chk.ExitCode -ne 0) {
            Write-Host "[X] Current folder is not a Git repository; cannot use --local scope." -ForegroundColor Red
            return
        }
        $scope = "--local"
    }
    $curName = (Invoke-NativeQuiet -Exe "git" -Arguments @("config", $scope, "--get", "user.name")).Output
    $curMail = (Invoke-NativeQuiet -Exe "git" -Arguments @("config", $scope, "--get", "user.email")).Output
    $curBr   = (Invoke-NativeQuiet -Exe "git" -Arguments @("config", $scope, "--get", "init.defaultBranch")).Output
    $n = Read-Host "Git user.name [$curName]"; if (-not $n) { $n = $curName }
    $e = Read-Host "Git user.email [$curMail]"; if (-not $e) { $e = $curMail }
    if ($e -and ($e -notmatch '^[^\s@]+@[^\s@]+\.[^\s@]+$')) {
        Write-Host "[X] Invalid email address format: $e" -ForegroundColor Red
        return
    }
    $defaultBr = if ($curBr) { $curBr } else { "main" }
    $b = Read-Host "Default branch [$defaultBr]"; if (-not $b) { $b = $defaultBr }
    $ed = Read-Host "Preferred editor (e.g. code --wait, notepad) [optional]"
    $ok = Read-Host "Apply these settings ($scope)? [Y/n]"
    if ($ok -match "^[nN]") { return }
    if (-not $DryRun) { New-LGSBackup "git-config" | Out-Null }
    & (Join-Path $LGSRoot "scripts\windows\configure-git.ps1") -Scope $scope -UserName $n -UserEmail $e -DefaultBranch $b -Editor $ed -DryRun:$DryRun
    Write-Host "[OK] Git configuration updated ($scope)." -ForegroundColor Green
    Add-LGSAction "ConfigureGit" $scope "SUCCESS" $true "branch=$b"
}

function Invoke-LGSAuth {
    if (-not (Test-LGSToolReady -Tool "gh")) { return }
    if ($DryRun) {
        Write-Host "[DRY-RUN] gh auth login --web"
    } else {
        Write-Host "[i] Launching 'gh auth login --web' (browser/device-code flow)..." -ForegroundColor Cyan
        & gh auth login --web
        $st = Invoke-NativeQuiet -Exe "gh" -Arguments @("auth", "status")
        if ($st.ExitCode -eq 0) {
            Write-Host "[OK] GitHub CLI authenticated successfully!" -ForegroundColor Green
        } else {
            Write-Host "[!] GitHub CLI authentication not completed: $($st.Output)" -ForegroundColor Yellow
        }
    }
    Add-LGSAction "GitHubAuth" "github.com" "COMPLETED" $true "dryRun=$DryRun"
}

function Invoke-LGSConnectProject {
    if (-not (Test-LGSToolReady -Tool "git")) { return }
    $pdir = Read-Host "Local project folder path [default: $PWD]"
    if (-not $pdir) { $pdir = $PWD.Path }
    if (-not (Test-Path $pdir)) { Write-Host "[X] Folder not found: $pdir" -ForegroundColor Red; return }

    $isRepo = Invoke-NativeQuiet -Exe "git" -Arguments @("-C", $pdir, "rev-parse", "--is-inside-work-tree")
    if ($isRepo.ExitCode -ne 0) {
        if ((Read-Host "Folder is not a Git repo. Initialize Git in '$pdir'? [Y/n]") -notmatch "^[nN]") {
            if ($DryRun) { Write-Host "[DRY-RUN] git -C `"$pdir`" init -b main" }
            else { & git -C $pdir init -b main }
        } else { return }
    }

    $rurl = Read-Host "Target GitHub repo URL (HTTPS or SSH, blank to skip)"
    if (-not $rurl) { return }
    if ($rurl -match '^https?://[^/@\s]+:[^/@\s]+@') {
        Write-Host "[X] Never embed passwords or tokens in remote URLs." -ForegroundColor Red
        return
    }
    $existing = Invoke-NativeQuiet -Exe "git" -Arguments @("-C", $pdir, "remote", "get-url", "origin")
    if ($existing.ExitCode -eq 0) {
        Write-Host "[!] Remote 'origin' already points to: $($existing.Output)" -ForegroundColor Yellow
        if ((Read-Host "Replace 'origin' with '$rurl'? [y/N]") -notmatch "^[yY]$") { return }
        if (-not $DryRun) { New-LGSBackup "remote-change" $pdir | Out-Null }
        if ($DryRun) { Write-Host "[DRY-RUN] git -C `"$pdir`" remote set-url origin `"$rurl`"" }
        else { & git -C $pdir remote set-url origin $rurl }
    } else {
        if ($DryRun) { Write-Host "[DRY-RUN] git -C `"$pdir`" remote add origin `"$rurl`"" }
        else { & git -C $pdir remote add origin $rurl }
    }
    Write-Host "[OK] Remote 'origin' configured." -ForegroundColor Green
    Add-LGSAction "ConnectRepo" $pdir "SUCCESS" $true "remote=$rurl"
}

function Invoke-LGSWorkflow {
    if (-not (Test-LGSToolReady -Tool "git")) { return }
    $chk = Invoke-NativeQuiet -Exe "git" -Arguments @("rev-parse", "--is-inside-work-tree")
    if ($chk.ExitCode -ne 0) {
        Write-Host "[!] Current directory ($PWD) is not a Git repository. Use Option 7 to connect one." -ForegroundColor Yellow
        return
    }
    Write-Host "`n--- GIT WORKFLOW HELPER ---" -ForegroundColor Cyan
    Write-Host "1. Status   2. Branches   3. Stage all   4. Commit   5. Push   6. Pull   7. Log   0. Return"
    $w = Read-Host "Select"
    switch ($w) {
        "1" { & git status }
        "2" { & git branch -a }
        "3" { if ((Read-Host "Stage all changes (git add -A)? [y/N]") -match "^[yY]$") { if ($DryRun) { Write-Host "[DRY-RUN] git add -A" } else { & git add -A } } }
        "4" {
            $m = Read-Host "Commit message"
            if ($m) { if ($DryRun) { Write-Host "[DRY-RUN] git commit -m `"$m`"" } else { & git commit -m $m } }
        }
        "5" { if ((Read-Host "Push current branch to origin (non-force)? [y/N]") -match "^[yY]$") { if ($DryRun) { Write-Host "[DRY-RUN] git push" } else { & git push } } }
        "6" { if ($DryRun) { Write-Host "[DRY-RUN] git pull" } else { & git pull } }
        "7" { & git log --oneline --decorate -n 15 }
    }
}

function Invoke-LGSRestore {
    $bbase = Join-Path $LGSRoot "backups"
    $dirs = if (Test-Path $bbase) { @(Get-ChildItem -Path $bbase -Directory -Filter "backup-*" | Sort-Object Name -Descending) } else { @() }
    if ($dirs.Count -eq 0) { Write-Host "[!] No backups found." -ForegroundColor Yellow; return }
    for ($i = 0; $i -lt $dirs.Count; $i++) { Write-Host (" {0}. {1}" -f ($i + 1), $dirs[$i].Name) }
    $pick = Read-Host "Select backup number (0 to cancel)"
    $idx = 0
    if (-not [int]::TryParse($pick, [ref]$idx) -or $idx -lt 1 -or $idx -gt $dirs.Count) { return }
    $chosen = $dirs[$idx - 1].FullName
    $confirm = Read-Host "Restore backup $($dirs[$idx - 1].Name)? [y/N]"
    if ($confirm -notmatch "^[yY]$") { return }
    $gBak = Join-Path $chosen "global.gitconfig.bak"
    if (Test-Path $gBak) {
        if ($DryRun) { Write-Host "[DRY-RUN] Would restore $gBak -> $env:USERPROFILE\.gitconfig" }
        else { Copy-Item $gBak (Join-Path $env:USERPROFILE ".gitconfig") -Force; Write-Host "[OK] Restored global .gitconfig" -ForegroundColor Green }
    }
    Add-LGSAction "BackupRestore" $chosen "SUCCESS" $true "dryRun=$DryRun"
}

# Direct CLI mode
if ($Scan)         { Show-LGSDashboard | Out-Null; exit 0 }
if ($InstallGit)   { & (Join-Path $LGSRoot "scripts\windows\install-git.ps1") -DryRun:$DryRun; Update-LGSSessionPath; exit 0 }
if ($InstallGH)    { & (Join-Path $LGSRoot "scripts\windows\install-gh.ps1")  -DryRun:$DryRun; Update-LGSSessionPath; exit 0 }
if ($ConfigureGit) { Invoke-LGSConfigureGit; exit 0 }
if ($Auth)         { Invoke-LGSAuth; exit 0 }
if ($Connect)      { Invoke-LGSConnectProject; exit 0 }
if ($Restore)      { Invoke-LGSRestore; exit 0 }
if ($Diagnostics)  { Show-LGSDashboard | Out-Null; Write-Host "`nDiagnostics complete. Logs: $SessionDir"; exit 0 }

# Main Interactive Menu (protected by try/catch so errors never crash the menu)
while ($true) {
    try {
        Show-LGSDashboard | Out-Null
        Write-Host @"

MAIN MENU
 1. Install Git
 2. Install GitHub CLI
 3. Configure Git identity
 4. Connect GitHub account
 5. Set up SSH authentication
 6. Set up HTTPS authentication
 7. Connect an existing local project to GitHub
 8. Clone a GitHub repository
 9. Create a new GitHub repository
10. Manage Git credentials
11. Git workflow helper
12. Diagnose Git problems
13. View configuration and setup report
14. Restore previous configuration
15. Exit
"@
        $ch = Read-Host "`nSelect an option [1-15]"
        switch ($ch) {
            "1"  { & (Join-Path $LGSRoot "scripts\windows\install-git.ps1") -DryRun:$DryRun; Update-LGSSessionPath; Read-Host "Press Enter" | Out-Null }
            "2"  { & (Join-Path $LGSRoot "scripts\windows\install-gh.ps1")  -DryRun:$DryRun; Update-LGSSessionPath; Read-Host "Press Enter" | Out-Null }
            "3"  { Invoke-LGSConfigureGit; Read-Host "Press Enter" | Out-Null }
            "4"  { Invoke-LGSAuth; Read-Host "Press Enter" | Out-Null }
            "5"  {
                if (-not (Get-Command ssh-keygen -ErrorAction SilentlyContinue)) {
                    Write-Host "[X] ssh-keygen not found. Enable Windows OpenSSH Client optional feature first." -ForegroundColor Red
                } else {
                    $kname = Read-Host "SSH key filename in ~/.ssh [default: id_ed25519_github]"
                    if (-not $kname) { $kname = "id_ed25519_github" }
                    $kpath = Join-Path (Join-Path $env:USERPROFILE ".ssh") $kname
                    if (Test-Path $kpath) { Write-Host "[X] Key already exists; never overwriting." -ForegroundColor Red }
                    elseif ($DryRun) { Write-Host "[DRY-RUN] ssh-keygen -t ed25519 -f `"$kpath`"" }
                    else { New-Item -ItemType Directory -Path (Split-Path $kpath) -Force | Out-Null; & ssh-keygen -t ed25519 -f $kpath }
                }
                Read-Host "Press Enter" | Out-Null
            }
            "6"  {
                if (Test-LGSToolReady -Tool "gh") {
                    if ($DryRun) { Write-Host "[DRY-RUN] gh auth setup-git" } else { & gh auth setup-git }
                }
                Read-Host "Press Enter" | Out-Null
            }
            "7"  { Invoke-LGSConnectProject; Read-Host "Press Enter" | Out-Null }
            "8"  {
                $repo = Read-Host "Repository (owner/repo or full URL)"
                if ($repo) {
                    if ($repo -match "^(https://|git@)") {
                        if (Test-LGSToolReady -Tool "git") {
                            if ($DryRun) { Write-Host "[DRY-RUN] git clone `"$repo`"" } else { & git clone $repo }
                        }
                    } else {
                        if (Test-LGSToolReady -Tool "gh") {
                            if ($DryRun) { Write-Host "[DRY-RUN] gh repo clone `"$repo`"" } else { & gh repo clone $repo }
                        }
                    }
                }
                Read-Host "Press Enter" | Out-Null
            }
            "9"  {
                if (Test-LGSToolReady -Tool "gh") {
                    $rname = Read-Host "New repository name"
                    $vis = Read-Host "Visibility (public/private) [private]"; if (-not $vis) { $vis = "private" }
                    if ($rname -and ((Read-Host "Confirm creating $vis repo '$rname'? [y/N]") -match "^[yY]$")) {
                        if ($DryRun) { Write-Host "[DRY-RUN] gh repo create `"$rname`" --$vis --add-readme" }
                        else { & gh repo create $rname "--$vis" --add-readme }
                    }
                }
                Read-Host "Press Enter" | Out-Null
            }
            "10" {
                if (Test-LGSToolReady -Tool "git") {
                    $h = Invoke-NativeQuiet -Exe "git" -Arguments @("config", "--global", "--get", "credential.helper")
                    Write-Host ("Current credential.helper: {0}" -f $(if ($h.ExitCode -eq 0 -and $h.Output) { $h.Output } else { "<unset>" }))
                }
                Read-Host "Press Enter" | Out-Null
            }
            "11" { Invoke-LGSWorkflow; Read-Host "Press Enter" | Out-Null }
            "12" { Show-LGSDashboard | Out-Null; Write-Host "Logs: $SessionDir"; Read-Host "Press Enter" | Out-Null }
            "13" {
                Write-Host "Session logs: $SessionDir"
                if (Get-Command git -ErrorAction SilentlyContinue) {
                    $cfg = Invoke-NativeQuiet -Exe "git" -Arguments @("config", "--global", "--list")
                    if ($cfg.Output) { Write-Host $cfg.Output }
                }
                Read-Host "Press Enter" | Out-Null
            }
            "14" { Invoke-LGSRestore; Read-Host "Press Enter" | Out-Null }
            "15" { exit 0 }
            "0"  { exit 0 }
            default { Write-Host "[!] Invalid selection. Enter 1-15." -ForegroundColor Yellow }
        }
    } catch {
        Write-Host "[X] Unexpected error: $($_.Exception.Message)" -ForegroundColor Red
        Write-LGSLog "ERROR" $_.Exception.Message
        Read-Host "Press Enter to return to menu" | Out-Null
    }
}
