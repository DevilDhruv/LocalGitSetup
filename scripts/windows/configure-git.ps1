param(
    [ValidateSet("--global", "--local")][string]$Scope = "--global",
    [string]$UserName = "",
    [string]$UserEmail = "",
    [string]$DefaultBranch = "main",
    [string]$Editor = "",
    [switch]$DryRun
)
$ErrorActionPreference = "Continue"

function Set-GitCfg {
    param([string]$Key, [string]$Val)
    if ([string]::IsNullOrWhiteSpace($Val)) { return }
    if ($DryRun) {
        Write-Host "[DRY-RUN] git config $Scope $Key `"$Val`""
    } else {
        & git config $Scope $Key $Val
    }
}

Set-GitCfg "user.name" $UserName
Set-GitCfg "user.email" $UserEmail
Set-GitCfg "init.defaultBranch" $DefaultBranch
Set-GitCfg "core.editor" $Editor
Set-GitCfg "core.autocrlf" "true"
exit 0
