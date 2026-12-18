# Detect Windows version, architecture, admin state, and available package managers (PS 5.1 & 7+ safe)
$ErrorActionPreference = "Continue"

$osCaption = "Windows"
$osBuild = "Unknown"
try {
    $osInfo = Get-CimInstance -ClassName Win32_OperatingSystem -ErrorAction Stop
    if ($osInfo) {
        $osCaption = $osInfo.Caption
        $osBuild = $osInfo.BuildNumber
    }
} catch {
    $osCaption = "Windows " + [System.Environment]::OSVersion.Version.ToString()
}

$arch = if ($env:PROCESSOR_ARCHITECTURE) { $env:PROCESSOR_ARCHITECTURE } else { "Unknown" }

$pms = New-Object System.Collections.ArrayList
if (Get-Command winget -ErrorAction SilentlyContinue) { [void]$pms.Add("winget") }
if (Get-Command choco  -ErrorAction SilentlyContinue) { [void]$pms.Add("choco") }
if (Get-Command scoop  -ErrorAction SilentlyContinue) { [void]$pms.Add("scoop") }

$isAdmin = $false
try {
    $principal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
    $isAdmin = $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
} catch {}

return [PSCustomObject]@{
    OS              = "windows"
    OSCaption       = $osCaption
    BuildNumber     = $osBuild
    Arch            = $arch
    IsAdmin         = $isAdmin
    PackageManagers = @($pms)
}
