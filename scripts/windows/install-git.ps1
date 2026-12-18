param(
    [switch]$DryRun,
    [switch]$Force
)
$ErrorActionPreference = "Continue"

$existing = Get-Command git -ErrorAction SilentlyContinue
if ($existing -and -not $Force) {
    $ver = (& git --version 2>&1 | Select-Object -First 1)
    Write-Host "[OK] Git is already installed: $ver ($($existing.Source))" -ForegroundColor Green
    exit 0
}

if (Get-Command winget -ErrorAction SilentlyContinue) {
    if ($DryRun) { Write-Host "[DRY-RUN] winget install --id Git.Git -e --source winget" }
    else { & winget install --id Git.Git -e --source winget --accept-package-agreements --accept-source-agreements }
} elseif (Get-Command choco -ErrorAction SilentlyContinue) {
    Write-Host "[INFO] Chocolatey typically requires an elevated Administrator PowerShell session." -ForegroundColor Yellow
    if ($DryRun) { Write-Host "[DRY-RUN] choco install git -y" }
    else { & choco install git -y }
} elseif (Get-Command scoop -ErrorAction SilentlyContinue) {
    if ($DryRun) { Write-Host "[DRY-RUN] scoop install git" }
    else { & scoop install git }
} else {
    Write-Host "[WARN] No Windows package manager (winget, choco, scoop) detected." -ForegroundColor Yellow
    Write-Host "       Download the official Git for Windows installer from: https://git-scm.com/download/win"
    exit 2
}

if (-not $DryRun) {
    $mPath = [System.Environment]::GetEnvironmentVariable("Path", "Machine")
    $uPath = [System.Environment]::GetEnvironmentVariable("Path", "User")
    $env:Path = "$mPath;$uPath;C:\Program Files\Git\cmd"
    if (Get-Command git -ErrorAction SilentlyContinue) {
        $ver = (& git --version 2>&1 | Select-Object -First 1)
        Write-Host "[OK] Verified: $ver" -ForegroundColor Green
    } else {
        Write-Host "[INFO] Installation finished. Please restart your terminal if 'git' is not found." -ForegroundColor Yellow
    }
}
exit 0
