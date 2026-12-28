<#
.SYNOPSIS
    Builds the two Fusion mod.io pallet mods (Fusion Content and Fusion Cosmetics)
    for PC (Windows) and Quest (Android) with Unity 2021.3.16f1.

.DESCRIPTION
    Runs Unity in batch mode on LabFusion/FusionBundles and calls
    LabFusion.Build.FusionPalletBuild.PackAll (Assets/_Fusion/FusionResources/Editor/FusionPalletBuild.cs).
    The packed pallets are zipped into dist/modio for mod.io upload:
      Fusion-Content-<version>-Windows.zip
      Fusion-Content-<version>-Android.zip
      Fusion-Cosmetics-<version>-Windows.zip
      Fusion-Cosmetics-<version>-Android.zip

    Requirements on the PC:
      - Unity 2021.3.16f1 installed with Unity Hub and a licence activated.
      - Android Build Support module installed (Android SDK & NDK Tools, OpenJDK)
        for the Android / Quest palette.
      - Unity at the default Hub path, or set the UNITY_PATH env variable, or
        pass -UnityPath "C:\path\to\Unity.exe".

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File Tools\Build-Pallets.ps1

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File Tools\Build-Pallets.ps1 -UnityPath "D:\Unity\2021.3.16f1\Editor\Unity.exe"
#>
[CmdletBinding()]
param(
    [string]$UnityPath = $env:UNITY_PATH,
    [string]$OutputDir = ""
)

$ErrorActionPreference = "Stop"

function Fail([string]$Message) {
    Write-Host ""
    Write-Host "ERROR: $Message" -ForegroundColor Red
    exit 1
}

$toolsDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$repoRoot = Split-Path -Parent $toolsDir
$projectPath = Join-Path $repoRoot "LabFusion/FusionBundles"
$packScript = Join-Path $projectPath "Assets/_Fusion/FusionResources/Editor/FusionPalletBuild.cs"

if (-not (Test-Path $projectPath)) {
    Fail "Unity project not found: $projectPath. Run this script from the repository checkout."
}
if (-not (Test-Path $packScript)) {
    Fail "FusionPalletBuild.cs not found: $packScript. Copy the whole repository (including Assets/_Fusion/FusionResources/Editor/FusionPalletBuild.cs)."
}

# Find Unity 2021.3.16f1.
if ([string]::IsNullOrWhiteSpace($UnityPath)) {
    $hubRoots = @(
        "C:\Program Files\Unity\Hub\Editor",
        "C:\Program Files\Unity Hub\Editor"
    )
    foreach ($hubRoot in $hubRoots) {
        if (Test-Path $hubRoot) {
            $versionDir = Get-ChildItem -Path $hubRoot -Directory -ErrorAction SilentlyContinue |
                Where-Object { $_.Name -like "2021.3.16*" } |
                Select-Object -First 1
            if ($versionDir) {
                $candidate = Join-Path $versionDir.FullName "Editor/Unity.exe"
                if (Test-Path $candidate) {
                    $UnityPath = $candidate
                    break
                }
            }
        }
    }
    if ([string]::IsNullOrWhiteSpace($UnityPath)) {
        $fallback = "C:\Program Files\Unity\Editor\Unity.exe"
        if (Test-Path $fallback) {
            $UnityPath = $fallback
        }
    }
}
if ([string]::IsNullOrWhiteSpace($UnityPath) -or -not (Test-Path $UnityPath)) {
    Fail ("Unity 2021.3.16f1 was not found. Install Unity 2021.3.16f1 with Unity Hub (activate a licence, " +
          "and add Android Build Support for Quest pallets), or pass -UnityPath `"C:\path\to\Unity.exe`".")
}

if ([string]::IsNullOrWhiteSpace($OutputDir)) {
    $OutputDir = Join-Path $repoRoot "dist/modio"
}
New-Item -ItemType Directory -Force -Path $OutputDir | Out-Null

$pallets = @(
    @{ Folder = "Lakatrazz.FusionContent";   Zip = "Fusion-Content";   Asset = "Assets/_MarrowAssets/_Pallets/Lakatrazz.FusionContent/_Fusion Content.pallet.asset" },
    @{ Folder = "Lakatrazz.FusionCosmetics"; Zip = "Fusion-Cosmetics"; Asset = "Assets/_MarrowAssets/_Pallets/Lakatrazz.FusionCosmetics/_Fusion Cosmetics.pallet.asset" }
)
$targets = @(
    @{ Unity = "StandaloneWindows64"; Zip = "Windows"; Resources = @(
        "Steam/lib/x86_64/steam_api64.dll",
        "Epic/lib/x86_64/EOSSDK-Win64-Shipping.dll"
    ) },
    @{ Unity = "Android"; Zip = "Android"; Resources = @(
        "Epic/lib/arm64/libEOSSDK.so",
        "Epic/dex/classes.dex"
    ) }
)

# Read each pallet's version from its pallet asset (used in the zip name).
foreach ($pallet in $pallets) {
    $assetPath = Join-Path $projectPath $pallet.Asset
    if (-not (Test-Path $assetPath)) {
        Fail "Pallet asset not found: $assetPath"
    }
    $assetText = Get-Content -Raw -Path $assetPath
    $match = [regex]::Match($assetText, '(?m)^\s*_version:\s*([0-9]+(?:\.[0-9]+)+)\s*$')
    if (-not $match.Success) {
        Fail "Could not read _version from $assetPath"
    }
    $pallet.Version = $match.Groups[1].Value
    Write-Host ("Pallet {0}: version {1}" -f $pallet.Folder, $pallet.Version)
}

Write-Host "Unity:        $UnityPath"
Write-Host "Unity project: $projectPath"
Write-Host "Output folder: $OutputDir"
Write-Host ""

$zipOutputs = @()

foreach ($target in $targets) {
    $platform = $target.Unity
    $builtPalletRoot = Join-Path $projectPath "BuiltPallets/$platform"
    $logPath = Join-Path ([System.IO.Path]::GetTempPath()) "fusion-pallets-$platform.log"

    if (Test-Path $builtPalletRoot) {
        Remove-Item -Recurse -Force $builtPalletRoot
    }

    Write-Host "===== Packing Fusion pallets for $platform ====="
    $unityArgs = @(
        "-batchmode",
        "-nographics",
        "-projectPath", $projectPath,
        "-buildTarget", $platform,
        "-executeMethod", "LabFusion.Build.FusionPalletBuild.PackAll",
        "-fusionBuildTarget", $platform,
        "-logFile", $logPath
    )
    & $UnityPath @unityArgs
    $exitCode = $LASTEXITCODE

    if (Test-Path $logPath) {
        Write-Host "----- Unity log (last 40 lines) -----"
        Get-Content $logPath -Tail 40 | ForEach-Object { Write-Host "  $_" }
        Write-Host "-------------------------------------"
    }

    if ($exitCode -ne 0) {
        Fail ("Unity failed with exit code $exitCode for $platform. Full log: $logPath. " +
              "If the log reports a licence error, open Unity Hub, sign in, and activate Unity 2021.3.16f1 (Personal is free). " +
              "For Android, make sure Android Build Support is installed for 2021.3.16f1.")
    }

    if (-not (Test-Path $builtPalletRoot)) {
        Fail "Unity finished, but the output folder was not created: $builtPalletRoot. Full log: $logPath"
    }

    foreach ($pallet in $pallets) {
        $palletDir = Join-Path $builtPalletRoot $pallet.Folder
        if (-not (Test-Path $palletDir)) {
            Fail "Packed pallet folder not found: $palletDir. Full log: $logPath"
        }

        $palletJson = Join-Path $palletDir ("{0}.pallet.json" -f $pallet.Folder)
        if (-not (Test-Path $palletJson) -or (Get-Item $palletJson).Length -eq 0) {
            Fail "Missing or empty pallet file: $palletJson. Full log: $logPath"
        }

        $catalogs = @(Get-ChildItem -Path $palletDir -Filter "catalog*.json" -File -ErrorAction SilentlyContinue)
        if ($catalogs.Count -eq 0) {
            Fail "No catalog file in packed pallet: $palletDir. Full log: $logPath"
        }

        $bundles = @(Get-ChildItem -Path $palletDir -Filter "*.bundle" -File -Recurse -ErrorAction SilentlyContinue)
        if ($bundles.Count -eq 0) {
            Fail "No asset bundles in packed pallet: $palletDir. Full log: $logPath"
        }

        Write-Host ("  OK {0}: {1} bundle(s), catalog {2}" -f $pallet.Folder, $bundles.Count, $catalogs[0].Name)
    }

    $resourceRoot = Join-Path $builtPalletRoot "Lakatrazz.FusionContent/_Fusion/FusionResources"
    foreach ($relative in $target.Resources) {
        $resourceFile = Join-Path $resourceRoot $relative
        if (-not (Test-Path $resourceFile) -or (Get-Item $resourceFile).Length -eq 0) {
            Fail "Missing native library in the Fusion Content pallet: $resourceFile. Full log: $logPath"
        }
        Write-Host "  OK native library: $relative"
    }

    foreach ($pallet in $pallets) {
        $palletDir = Join-Path $builtPalletRoot $pallet.Folder
        $zipName = "{0}-{1}-{2}.zip" -f $pallet.Zip, $pallet.Version, $target.Zip
        $zipPath = Join-Path $OutputDir $zipName
        if (Test-Path $zipPath) {
            Remove-Item -Force $zipPath
        }
        Compress-Archive -Path $palletDir -DestinationPath $zipPath -CompressionLevel Optimal
        $zipOutputs += $zipPath
        Write-Host "  Created $zipPath"
    }

    Write-Host ""
}

Write-Host "Done. mod.io upload zips:"
foreach ($zipPath in $zipOutputs) {
    Write-Host "  $zipPath"
}
Write-Host ""
Write-Host "Each zip contains the pallet folder itself (for example Lakatrazz.FusionContent)."
Write-Host "Upload the Windows zip as a Windows file and the Android zip as an Android file on the mod.io mod page."
