# Fusion

Built from source by GitHub Actions (`.github/workflows/release.yml`). This package contains the
Fusion code mod and both Fusion mod.io Marrow pallets for PC and Quest.

## What is in this package

| Path | What it is |
| --- | --- |
| `Mods/LabFusion.dll` | Main Fusion mod. All four support modules are embedded in this DLL. |
| `Plugins/LabFusionUpdater.dll` | Optional Fusion auto-updater plugin. |
| `ModIO/StandaloneWindows64/Lakatrazz.FusionContent/` | Built Fusion Content pallet for PC. |
| `ModIO/StandaloneWindows64/Lakatrazz.FusionCosmetics/` | Built Fusion Cosmetics pallet for PC. |
| `ModIO/Android/Lakatrazz.FusionContent/` | Built Fusion Content pallet for Quest. |
| `ModIO/Android/Lakatrazz.FusionCosmetics/` | Built Fusion Cosmetics pallet for Quest. |
| `ModIO/README.md` | What the two mod.io mods are and how to install or upload them. |
| `SupportModules/` | The four support DLLs built from source. They are already embedded in `LabFusion.dll`, so these copies are for reference only. |
| `Thunderstore/` | Upload set for Thunderstore: `manifest.json`, `icon.png`, `README.md`, `CHANGELOG.md`. |
| `Fusion_SDK.unitypackage` | Fusion SDK from the repository `Staging/GitHub` folder. The workflow does not rebuild it. |

## Install

1. Use BONELAB Patch 6 with MelonLoader 0.6.6 or newer (PCVR, Meta PCVR), or LemonLoader (Quest).
2. Copy `Mods/LabFusion.dll` into the `Mods` folder of the BONELAB install (next to `BONELAB.exe`).
3. Optional: copy `Plugins/LabFusionUpdater.dll` into the `Plugins` folder (next to `BONELAB.exe`).
4. Install the **Fusion Content** mod. It is required. Install it from mod.io in the game, or copy
   `ModIO/<platform>/Lakatrazz.FusionContent` into the BONELAB mods folder. See `ModIO/README.md`.
5. Optional: install the **Fusion Cosmetics** mod the same way from
   `ModIO/<platform>/Lakatrazz.FusionCosmetics`.

`<platform>` is `StandaloneWindows64` for PC and `Android` for Quest.

The Fusion Content pallet includes the native libraries it needs under
`_Fusion/FusionResources`. Fusion checks this pallet when the menu opens. If it is missing or older
than version 1.4.0, Fusion updates it or keeps you out of multiplayer until it is installed.

## Notes

- The workflow builds and packs the files, but it does not run BONELAB. The package is not tested
  in game by the build.
- `Fusion_SDK.unitypackage` is the older staged SDK from the repository. It is not rebuilt from the
  current `LabFusion/FusionBundles` Unity project.
