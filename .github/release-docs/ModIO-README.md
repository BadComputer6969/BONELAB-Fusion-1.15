# Fusion mod.io content mods

Fusion keeps its shared assets in two Marrow pallets. Both are uploaded to mod.io.

| Pallet | mod.io mod id | Required? | What it contains |
| --- | --- | --- | --- |
| Fusion Content (`Lakatrazz.FusionContent`) | 4106243 | Required | BitMart, Achievement Board, Info Board, music, menu, UI, and the native `_Fusion/FusionResources` libraries. |
| Fusion Cosmetics (`Lakatrazz.FusionCosmetics`) | 4106245 | Optional | Extra addon cosmetics for the BitMart. Fusion does not require it and does not check or download it. |

Fusion checks Fusion Content when the menu opens. If it is missing or older than version 1.4.0,
Fusion updates it from mod.io or keeps you out of multiplayer until it is installed.

## What is in this folder

The pallets here were packed by the GitHub Actions workflow
(`.github/workflows/build-pallets.yml`, entry point `LabFusion.Build.FusionPalletBuild.PackAll`)
from `LabFusion/FusionBundles` with Unity 2021.3.16f1 and Marrow SDK 1.2.0.

- `StandaloneWindows64/<Pallet>/` - PC build. `Lakatrazz.FusionContent/_Fusion/FusionResources`
  contains `steam_api64.dll` and `EOSSDK-Win64-Shipping.dll`.
- `Android/<Pallet>/` - Quest build. `Lakatrazz.FusionContent/_Fusion/FusionResources` contains the
  Android libraries (`libEOSSDK.so`) and dex files.

Use the `StandaloneWindows64` folder for PC and the `Android` folder for Quest.

## Install manually

Copy the pallet folder itself into the BONELAB mods folder. Keep the folder name, for example
`Lakatrazz.FusionContent`.

- PC: `C:\Users\<username>\AppData\LocalLow\Stress Level Zero\BONELAB\Mods\`
- Quest: `Android/data/com.StressLevelZero.BONELAB/files/Mods/`

The folder must contain the pallet files directly, for example
`Mods/Lakatrazz.FusionContent/Lakatrazz.FusionContent.pallet.json`, not another parent folder.

## Upload to mod.io

For each pallet and each platform, zip the pallet folder (for example zip `Lakatrazz.FusionContent`)
and upload the zip to the mod.io mod page:

- Fusion Content (mod id 4106243): upload the `StandaloneWindows64` zip as a Windows file and the
  `Android` zip as an Android file.
- Fusion Cosmetics (mod id 4106245): upload the `StandaloneWindows64` zip as a Windows file and the
  `Android` zip as an Android file.
