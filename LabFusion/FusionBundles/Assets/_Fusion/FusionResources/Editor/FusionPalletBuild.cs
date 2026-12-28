using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;

using MarrowFusion.Editor;
using SLZ.Marrow.Warehouse;
using SLZ.MarrowEditor;
using UnityEditor;
using UnityEditor.AddressableAssets.Build;
using UnityEngine;

namespace LabFusion.Build
{
    /// <summary>
    /// Packs the Fusion Content and Fusion Cosmetics Marrow pallets for one platform.
    /// Called by .github/workflows/build-pallets.yml:
    ///   Unity.exe -batchmode -nographics -buildTarget Android -executeMethod LabFusion.Build.FusionPalletBuild.PackAll -fusionBuildTarget Android
    /// </summary>
    public static class FusionPalletBuild
    {
        private static readonly string[] PalletAssetPaths =
        {
            "Assets/_MarrowAssets/_Pallets/Lakatrazz.FusionContent/_Fusion Content.pallet.asset",
            "Assets/_MarrowAssets/_Pallets/Lakatrazz.FusionCosmetics/_Fusion Cosmetics.pallet.asset",
        };

        // Must match MarrowFusion.Editor.ResourceUtility.ContentPalletTitle.
        private const string ContentPalletId = "Lakatrazz.FusionContent";

        // Unity -executeMethod entry point.
        public static void PackAll()
        {
            int exitCode = 0;

            try
            {
                BuildTarget target = ResolveBuildTarget();
                PackPallets(target);
            }
            catch (Exception exception)
            {
                Debug.LogError("FusionPalletBuild: Pallet packing failed.");
                Debug.LogException(exception);
                exitCode = 1;
            }

            if (Application.isBatchMode)
            {
                EditorApplication.Exit(exitCode);
            }
        }

        private static BuildTarget ResolveBuildTarget()
        {
            string requestedTarget = GetCommandLineArgument("-fusionBuildTarget");

            if (string.IsNullOrEmpty(requestedTarget))
            {
                return EditorUserBuildSettings.activeBuildTarget;
            }

            switch (requestedTarget)
            {
                case "StandaloneWindows64":
                    return BuildTarget.StandaloneWindows64;
                case "Android":
                    return BuildTarget.Android;
                default:
                    throw new ArgumentException($"Unknown -fusionBuildTarget '{requestedTarget}'. Use StandaloneWindows64 or Android.");
            }
        }

        private static void PackPallets(BuildTarget target)
        {
            BuildTargetGroup targetGroup = target == BuildTarget.Android ? BuildTargetGroup.Android : BuildTargetGroup.Standalone;

            if (EditorUserBuildSettings.activeBuildTarget != target)
            {
                Debug.Log($"FusionPalletBuild: Switching active build target to {target}.");
                if (!EditorUserBuildSettings.SwitchActiveBuildTarget(targetGroup, target))
                {
                    throw new InvalidOperationException($"Could not switch the active build target to {target}. Is that build support module installed in Unity?");
                }
            }

            FixMarrowProjectSettings();

            string projectRoot = Directory.GetParent(Application.dataPath).FullName;

            foreach (string palletAssetPath in PalletAssetPaths)
            {
                PackPallet(palletAssetPath, target, projectRoot);
            }

            CopyAndVerifyFusionResources(target, projectRoot);
        }

        private static void FixMarrowProjectSettings()
        {
            var issues = new List<MarrowProjectValidation.MarrowValidationRule>();
            MarrowProjectValidation.GetIssues(issues);

            if (issues.Count == 0)
            {
                return;
            }

            Debug.Log("FusionPalletBuild: Fixing Marrow project settings: " + string.Join(", ", issues.Select(issue => issue.message)));
            MarrowProjectValidation.FixIssues(issues);

            issues.Clear();
            MarrowProjectValidation.GetIssues(issues);
            if (issues.Count > 0)
            {
                throw new InvalidOperationException("Marrow project validation failed: " + string.Join("; ", issues.Select(issue => issue.message)));
            }
        }

        private static void PackPallet(string palletAssetPath, BuildTarget target, string projectRoot)
        {
            var pallet = AssetDatabase.LoadAssetAtPath<Pallet>(palletAssetPath);
            if (pallet == null)
            {
                throw new InvalidOperationException($"Could not load the pallet at '{palletAssetPath}'.");
            }

            string palletId = pallet.Barcode.ID;
            string outputDirectory = Path.Combine(projectRoot, "BuiltPallets", target.ToString(), palletId);

            if (Directory.Exists(outputDirectory))
            {
                Directory.Delete(outputDirectory, true);
            }

            Debug.Log($"FusionPalletBuild: Packing '{palletId}' for {target}...");

            bool started = PalletPackerEditor.PackPallet(pallet, out AddressablesPlayerBuildResult result, dedupe: false, checkValidation: false);
            if (!started)
            {
                throw new InvalidOperationException($"Marrow SDK did not start packing '{palletId}'.");
            }

            if (result == null || !string.IsNullOrEmpty(result.Error))
            {
                throw new InvalidOperationException($"Packing '{palletId}' failed: {result?.Error ?? "no build result"}");
            }

            if (!Directory.Exists(outputDirectory))
            {
                throw new InvalidOperationException($"Packing '{palletId}' reported success, but the output folder '{outputDirectory}' does not exist.");
            }

            string palletJsonPath = Path.Combine(outputDirectory, $"{palletId}.pallet.json");
            if (!File.Exists(palletJsonPath) || string.IsNullOrWhiteSpace(File.ReadAllText(palletJsonPath)))
            {
                throw new InvalidOperationException($"Packing '{palletId}' did not write '{palletJsonPath}'. The pallet failed Marrow validation.");
            }

            if (Directory.GetFiles(outputDirectory, "catalog*.json", SearchOption.AllDirectories).Length == 0)
            {
                throw new InvalidOperationException($"Packing '{palletId}' did not write a catalog file to '{outputDirectory}'.");
            }

            if (Directory.GetFiles(outputDirectory, "*.bundle", SearchOption.AllDirectories).Length == 0)
            {
                throw new InvalidOperationException($"Packing '{palletId}' did not write any asset bundles to '{outputDirectory}'.");
            }

            Debug.Log($"FusionPalletBuild: Packed '{palletId}' to '{outputDirectory}'.");
        }

        private static void CopyAndVerifyFusionResources(BuildTarget target, string projectRoot)
        {
            // Copies _Fusion/FusionResources/<target> into the built Fusion Content pallet.
            ResourceUtility.CopyResourcesToContentPallets();

            string targetName = target.ToString();
            string sourceDirectory = Path.Combine(Application.dataPath, "_Fusion", "FusionResources", targetName);
            string outputDirectory = Path.Combine(projectRoot, "BuiltPallets", targetName, ContentPalletId, "_Fusion", "FusionResources");

            if (!Directory.Exists(sourceDirectory))
            {
                throw new InvalidOperationException($"Fusion resources folder not found: '{sourceDirectory}'.");
            }

            foreach (string sourceFile in Directory.GetFiles(sourceDirectory, "*", SearchOption.AllDirectories))
            {
                if (Path.GetExtension(sourceFile) == ".meta")
                {
                    continue;
                }

                string relativePath = sourceFile.Substring(sourceDirectory.Length).TrimStart(Path.DirectorySeparatorChar, Path.AltDirectorySeparatorChar);
                string outputFile = Path.Combine(outputDirectory, relativePath);
                if (!File.Exists(outputFile))
                {
                    throw new InvalidOperationException($"Fusion resource '{relativePath}' was not copied into the built Fusion Content pallet.");
                }
            }

            Debug.Log($"FusionPalletBuild: Copied Fusion resources into '{outputDirectory}'.");
        }

        private static string GetCommandLineArgument(string name)
        {
            string[] arguments = Environment.GetCommandLineArgs();
            for (int i = 0; i < arguments.Length - 1; i++)
            {
                if (arguments[i] == name)
                {
                    return arguments[i + 1];
                }
            }

            return null;
        }
    }
}
