[CmdletBinding()]
param(
    [string]$EngineRoot = "",
    [switch]$SkipBuild,
    [switch]$NoLaunch,
    [switch]$UseDX12
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

function Write-Section([string]$Message) {
    Write-Host ""
    Write-Host ("=" * 68) -ForegroundColor DarkCyan
    Write-Host (" " + $Message) -ForegroundColor Cyan
    Write-Host ("=" * 68) -ForegroundColor DarkCyan
}

function Get-InstalledUE58Root {
    $candidates = [System.Collections.Generic.List[string]]::new()

    if (-not [string]::IsNullOrWhiteSpace($EngineRoot)) {
        $candidates.Add($EngineRoot)
    }

    $commonPaths = @(
        "$env:ProgramFiles\Epic Games\UE_5.8",
        "${env:ProgramFiles(x86)}\Epic Games\UE_5.8",
        "D:\Epic Games\UE_5.8",
        "D:\EpicGames\UE_5.8"
    )
    foreach ($path in $commonPaths) {
        if (-not [string]::IsNullOrWhiteSpace($path)) { $candidates.Add($path) }
    }

    $manifestDirectory = Join-Path $env:ProgramData "Epic\EpicGamesLauncher\Data\Manifests"
    if (Test-Path $manifestDirectory) {
        foreach ($manifest in Get-ChildItem -LiteralPath $manifestDirectory -Filter "*.item" -File -ErrorAction SilentlyContinue) {
            try {
                $item = Get-Content -LiteralPath $manifest.FullName -Raw | ConvertFrom-Json
                if ([string]$item.AppName -match "^UE_5\.8" -and $item.InstallLocation) {
                    $candidates.Add([string]$item.InstallLocation)
                }
            } catch {
                # Ignore unrelated or malformed launcher manifests.
            }
        }
    }

    foreach ($candidate in ($candidates | Select-Object -Unique)) {
        $expanded = [Environment]::ExpandEnvironmentVariables($candidate)
        $editor = Join-Path $expanded "Engine\Binaries\Win64\UnrealEditor.exe"
        $build = Join-Path $expanded "Engine\Build\BatchFiles\Build.bat"
        if ((Test-Path $editor) -and (Test-Path $build)) {
            return (Resolve-Path -LiteralPath $expanded).Path
        }
    }
    return $null
}

Write-Section "KOCHI: HOMECOMING — LOCAL PC SETUP"

$projectRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot "..")).Path
$repositoryRoot = (Resolve-Path -LiteralPath (Join-Path $projectRoot "..\..")).Path
$projectFile = Join-Path $projectRoot "KochiHomecomingUE5.uproject"
$validator = Join-Path $projectRoot "Scripts\ValidateProject.py"

if (-not (Test-Path $projectFile)) {
    throw "Project descriptor not found: $projectFile. Run START_KOCHI_PC.bat from the extracted repository root."
}

$descriptor = Get-Content -LiteralPath $projectFile -Raw | ConvertFrom-Json
if ([string]$descriptor.EngineAssociation -ne "5.8") {
    throw "This source branch targets Unreal Engine 5.8, but the project descriptor says '$($descriptor.EngineAssociation)'."
}

Write-Host "Project: $projectFile"
Write-Host "Target engine: Unreal Engine 5.8"

Write-Section "HARDWARE CHECK"
try {
    $computer = Get-CimInstance -ClassName Win32_ComputerSystem
    $processor = Get-CimInstance -ClassName Win32_Processor | Select-Object -First 1
    $video = Get-CimInstance -ClassName Win32_VideoController
    $ramGB = [math]::Round(([double]$computer.TotalPhysicalMemory / 1GB), 1)

    Write-Host ("CPU:  " + $processor.Name)
    Write-Host ("RAM:  " + $ramGB + " GB")
    foreach ($gpu in $video) { Write-Host ("GPU:  " + $gpu.Name) }

    if ($ramGB -lt 16) {
        Write-Host "WARNING: RAM is below a comfortable UE5 editor workload. Close browsers and other apps before building." -ForegroundColor Yellow
    }
    if ($video.Name -match "UHD 630|UHD Graphics 6") {
        Write-Host "LOW-GPU MODE: Integrated Intel graphics detected. The project is already configured without Lumen and Nanite dependencies." -ForegroundColor Yellow
    }
} catch {
    Write-Host "Hardware details could not be read; continuing with the project checks." -ForegroundColor Yellow
}

try {
    $driveName = (Get-Item -LiteralPath $projectRoot).PSDrive.Name
    $drive = Get-PSDrive -Name $driveName -ErrorAction Stop
    $freeGB = [math]::Round(($drive.Free / 1GB), 1)
    Write-Host ("Free space on project drive: " + $freeGB + " GB")
    if ($freeGB -lt 80) {
        Write-Host "WARNING: Less than 80 GB is free. Unreal shader caches and build intermediates can consume substantial space." -ForegroundColor Yellow
    }
} catch {
    Write-Host "Could not determine free disk space." -ForegroundColor Yellow
}

Write-Section "SOURCE VALIDATION"
$pythonLauncher = Get-Command "py.exe" -ErrorAction SilentlyContinue
$pythonCommand = Get-Command "python.exe" -ErrorAction SilentlyContinue
if (Test-Path $validator) {
    if ($pythonLauncher) {
        & $pythonLauncher.Source -3 $validator
        if ($LASTEXITCODE -ne 0) { throw "Project source validation failed. Fix the reported issues before building." }
    } elseif ($pythonCommand) {
        & $pythonCommand.Source $validator
        if ($LASTEXITCODE -ne 0) { throw "Project source validation failed. Fix the reported issues before building." }
    } else {
        Write-Host "Python was not found; skipping the optional Python source validator. Project descriptor JSON is valid." -ForegroundColor Yellow
    }
}

Write-Section "UNREAL ENGINE 5.8"
$resolvedEngineRoot = Get-InstalledUE58Root
if (-not $resolvedEngineRoot) {
    Write-Host "Unreal Engine 5.8 was not found on this PC." -ForegroundColor Red
    Write-Host "Install Unreal Engine 5.8 from the Epic Games Launcher, then run this script again."
    Write-Host "Launcher: https://www.unrealengine.com/download"
    throw "Missing Unreal Engine 5.8 installation."
}

$editorExe = Join-Path $resolvedEngineRoot "Engine\Binaries\Win64\UnrealEditor.exe"
$buildBat = Join-Path $resolvedEngineRoot "Engine\Build\BatchFiles\Build.bat"
Write-Host "Engine found: $resolvedEngineRoot"

$vsWhere = Join-Path "${env:ProgramFiles(x86)}" "Microsoft Visual Studio\Installer\vswhere.exe"
if (-not (Test-Path $vsWhere)) {
    throw "Visual Studio C++ build tools were not found. Install Visual Studio 2022 Community with the 'Desktop development with C++' workload and a Windows 10/11 SDK, then rerun this script. Download: https://visualstudio.microsoft.com/vs/community/"
}
$vsPath = & $vsWhere -latest -products "*" -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
if ([string]::IsNullOrWhiteSpace($vsPath) -or -not (Test-Path $vsPath)) {
    throw "The Visual Studio C++ compiler workload is missing. In Visual Studio Installer, add 'Desktop development with C++' and a Windows 10/11 SDK."
}
Write-Host "Visual Studio C++ toolchain found: $vsPath"

if (-not $SkipBuild) {
    Write-Section "BUILDING THE EDITOR TARGET"
    Write-Host "This first C++ build can take a while on a four-core CPU. Keep this window open."
    $buildArguments = @(
        "KochiHomecomingUE5Editor",
        "Win64",
        "Development",
        "-Project=$projectFile",
        "-WaitMutex"
    )
    & $buildBat @buildArguments
    if ($LASTEXITCODE -ne 0) {
        throw "UnrealBuildTool failed with exit code $LASTEXITCODE. The build log is normally under %LOCALAPPDATA%\UnrealBuildTool\Log.txt or the project's Saved\Logs folder."
    }
    Write-Host "Editor target build completed successfully." -ForegroundColor Green
} else {
    Write-Host "Skipping the C++ build because -SkipBuild was supplied." -ForegroundColor Yellow
}

if ($NoLaunch) {
    Write-Host "Build/check stage completed. -NoLaunch was supplied, so the editor was not opened."
    exit 0
}

Write-Section "LAUNCHING KOCHI: HOMECOMING"
$renderer = if ($UseDX12) { "-d3d12" } else { "-d3d11" }
$editorArguments = '"{0}" {1} -ResX=1280 -ResY=720 -windowed -NoSplash' -f $projectFile, $renderer
Write-Host "Starting Unreal Editor at 1280x720 in windowed low-overhead mode ($renderer)."
Start-Process -FilePath $editorExe -ArgumentList $editorArguments -WorkingDirectory $projectRoot
Write-Host "Unreal Editor launch requested. The first shader compilation may be slow on this hardware." -ForegroundColor Green
