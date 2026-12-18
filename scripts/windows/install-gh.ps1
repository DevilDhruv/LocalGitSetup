param(
    [switch]$DryRun,
    [switch]$Force
)
$ErrorActionPreference = "Continue"

$existing = Get-Command gh -ErrorAction SilentlyContinue
if ($existing -and -not $Force) {
    $ver = (& gh --version 2>&1 | Select-Object -First 1)
    Write-Host "[OK] GitHub CLI is already installed: $ver ($($existing.Source))" -ForegroundColor Green
    exit 0
}

if (Get-Command winget -ErrorAction SilentlyContinue) {
    if ($DryRun) { Write-Host "[DRY-RUN] winget install --id GitHub.cli -e --source winget" }
    else { & winget install --id GitHub.cli -e --source winget --accept-package-agreements --accept-source-agreements }
} elseif (Get-Command choco -ErrorAction SilentlyContinue) {
    Write-Host "[INFO] Chocolatey typically requires Administrator privileges." -ForegroundColor Yellow
    if ($DryRun) { Write-Host "[DRY-RUN] choco install gh -y" }
    else { & choco install gh -y }
} elseif (Get-Command scoop -ErrorAction SilentlyContinue) {
    if ($DryRun) { Write-Host "[DRY-RUN] scoop install gh" }
    else { & scoop install gh }
} else {
    Write-Host "[WARN] No Windows package manager detected." -ForegroundColor Yellow
    Write-Host "       Download the official GitHub CLI MSI from: https://cli.github.com/"
    exit 2
}

if (-not $DryRun) {
    $mPath = [System.Environment]::GetEnvironmentVariable("Path", "Machine")
    $uPath = [System.Environment]::GetEnvironmentVariable("Path", "User")
    $env:Path = "$mPath;$uPath;C:\Program Files\GitHub CLI"
    if (Get-Command gh -ErrorAction SilentlyContinue) {
        $ver = (& gh --version 2>&1 | Select-Object -First 1)
        Write-Host "[OK] Verified: $ver" -ForegroundColor Green
    } else {
        Write-Host "[INFO] GitHub CLI installed. Restart your terminal to refresh PATH." -ForegroundColor Yellow
    }
}
exit 0
