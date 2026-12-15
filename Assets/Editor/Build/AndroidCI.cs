using System;
using System.IO;
using UnityEditor;
using UnityEditor.Build.Reporting;
using UnityEditor.SceneManagement;
using UnityEngine;
using UnityEngine.Rendering;

namespace Build
{
    public static class AndroidCI
    {
        public static void BuildApk()
        {
            const string temporaryScene = "Assets/__CI_TechnicalScene.unity";
            const string bootScene = "Assets/Scenes/00_Boot.unity";
            bool createdScene = false;
            try
            {
                string scene = bootScene;
                if (!File.Exists(scene))
                {
                    if (File.Exists(temporaryScene)) throw new Exception("Temporary scene path already exists");
                    Debug.LogWarning("Boot scene missing: building an empty TECHNICAL smoke-test scene, not the game.");
                    var empty = EditorSceneManager.NewScene(NewSceneSetup.EmptyScene, NewSceneMode.Single);
                    if (!EditorSceneManager.SaveScene(empty, temporaryScene)) throw new Exception("Cannot save temporary scene");
                    createdScene = true;
                    scene = temporaryScene;
                }
                PlayerSettings.SetApplicationIdentifier(BuildTargetGroup.Android, "com.kaskad.technical");
                PlayerSettings.productName = "Kaskad Technical";
                PlayerSettings.bundleVersion = "0.1.0";
                PlayerSettings.Android.minSdkVersion = (AndroidSdkVersions)34;
                PlayerSettings.Android.targetArchitectures = AndroidArchitecture.ARM64;
                PlayerSettings.SetScriptingBackend(BuildTargetGroup.Android, ScriptingImplementation.IL2CPP);
                PlayerSettings.Android.useCustomKeystore = false;
                PlayerSettings.defaultInterfaceOrientation = UIOrientation.LandscapeLeft;
                PlayerSettings.SetUseDefaultGraphicsAPIs(BuildTarget.Android, false);
                PlayerSettings.SetGraphicsAPIs(BuildTarget.Android, new[] { GraphicsDeviceType.Vulkan, GraphicsDeviceType.OpenGLES3 });
                EditorUserBuildSettings.buildAppBundle = false;
                Directory.CreateDirectory("build/Android");
                var result = BuildPipeline.BuildPlayer(new BuildPlayerOptions {
                    scenes = new[] { scene }, locationPathName = "build/Android/KaskadRacing.apk",
                    target = BuildTarget.Android, options = BuildOptions.None
                });
                if (result.summary.result != BuildResult.Succeeded || !File.Exists("build/Android/KaskadRacing.apk"))
                    throw new Exception("Android APK build failed: " + result.summary.result);
            }
            finally
            {
                if (createdScene) AssetDatabase.DeleteAsset(temporaryScene);
            }
        }
    }
}
