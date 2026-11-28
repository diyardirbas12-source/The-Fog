using UnityEngine;
using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEngine.SceneManagement;

public static class VillagePrototypeBuilder
{
    [MenuItem("THE FOG/Generate Prototype Village")]
    public static void GenerateFromMenu() { BuildScene(); }

    // Can also be invoked by Unity in CI using -executeMethod VillagePrototypeBuilder.BuildForCI
    public static void BuildForCI() { BuildScene(); }

    static void BuildScene()
    {
        if (!AssetDatabase.IsValidFolder("Assets/Scenes"))
            AssetDatabase.CreateFolder("Assets", "Scenes");

        var scene = EditorSceneManager.NewScene(NewSceneSetup.EmptyScene, NewSceneMode.Single);
        RenderSettings.fog = true;
        RenderSettings.fogColor = new Color(.20f, .23f, .26f);
        RenderSettings.fogMode = FogMode.Exponential;
        RenderSettings.fogDensity = .035f;
        RenderSettings.ambientLight = new Color(.18f, .20f, .23f);

        var ground = GameObject.CreatePrimitive(PrimitiveType.Plane);
        ground.name = "Wet village road and ground";
        ground.transform.localScale = new Vector3(8f, 1f, 8f);
        SetColor(ground, new Color(.13f, .15f, .14f));

        var moon = new GameObject("Moonlight").AddComponent<Light>();
        moon.type = LightType.Directional;
        moon.intensity = .25f;
        moon.color = new Color(.58f, .66f, .82f);
        moon.transform.rotation = Quaternion.Euler(38f, -28f, 0f);

        for (int i = 0; i < 7; i++)
        {
            float x = (i % 2 == 0 ? -1f : 1f) * (5.5f + (i % 3) * 1.1f);
            float z = -8f + i * 3f;
            CreateHouse(new Vector3(x, 0f, z), "Abandoned house " + (i + 1));
        }

        var player = new GameObject("Protagonist");
        player.transform.position = new Vector3(0f, 0f, -12f);
        var cc = player.AddComponent<CharacterController>();
        cc.height = 1.8f; cc.radius = .32f; cc.center = new Vector3(0f, .9f, 0f);

        var visual = GameObject.CreatePrimitive(PrimitiveType.Capsule);
        visual.name = "Temporary character model";
        visual.transform.SetParent(player.transform);
        visual.transform.localPosition = new Vector3(0f, .9f, 0f);
        visual.transform.localScale = new Vector3(.65f, .9f, .65f);
        Object.DestroyImmediate(visual.GetComponent<Collider>());
        SetColor(visual, new Color(.12f, .13f, .16f));

        var pivot = new GameObject("Camera pivot").transform;
        pivot.SetParent(player.transform);
        pivot.localPosition = new Vector3(0f, 1.55f, 0f);

        var cameraObject = new GameObject("Main Camera");
        cameraObject.tag = "MainCamera";
        cameraObject.AddComponent<Camera>().fieldOfView = 65f;
        cameraObject.AddComponent<AudioListener>();
        var follow = cameraObject.AddComponent<FollowCamera>();
        follow.target = player.transform;
        cameraObject.transform.position = player.transform.position + new Vector3(0f, 2f, -4f);
        var movement = player.AddComponent<PlayerHorrorController>();
        movement.cameraPivot = pivot;

        var lightObject = new GameObject("Flashlight beam");
        lightObject.transform.SetParent(pivot);
        lightObject.transform.localPosition = new Vector3(.35f, -.2f, .35f);
        var beam = lightObject.AddComponent<Light>();
        beam.type = LightType.Spot; beam.range = 18f; beam.spotAngle = 48f; beam.intensity = 3f;
        player.AddComponent<Flashlight>().beam = beam;

        var clue = GameObject.CreatePrimitive(PrimitiveType.Sphere);
        clue.name = "Girlfriend's first clue";
        clue.transform.position = new Vector3(0f, .35f, -4f);
        clue.transform.localScale = Vector3.one * .32f;
        SetColor(clue, new Color(.55f, .10f, .14f));
        clue.AddComponent<CluePickup>();

        CreateHouse(new Vector3(0f, 0f, 13f), "The old house - search objective");

        EditorSceneManager.SaveScene(scene, "Assets/Scenes/Village.unity");
        EditorBuildSettings.scenes = new[] { new EditorBuildSettingsScene("Assets/Scenes/Village.unity", true) };
        AssetDatabase.SaveAssets();
        Debug.Log("THE FOG: prototype village scene generated.");
    }

    static void CreateHouse(Vector3 position, string label)
    {
        var root = new GameObject(label);
        root.transform.position = position;
        var walls = GameObject.CreatePrimitive(PrimitiveType.Cube);
        walls.transform.SetParent(root.transform);
        walls.transform.localPosition = new Vector3(0f, 1.2f, 0f);
        walls.transform.localScale = new Vector3(4f, 2.4f, 3.2f);
        SetColor(walls, new Color(.22f, .21f, .19f));
        var roof = GameObject.CreatePrimitive(PrimitiveType.Cube);
        roof.transform.SetParent(root.transform);
        roof.transform.localPosition = new Vector3(0f, 2.65f, 0f);
        roof.transform.localScale = new Vector3(4.5f, .5f, 3.7f);
        SetColor(roof, new Color(.11f, .12f, .13f));
    }

    static void SetColor(GameObject target, Color color)
    {
        var shader = Shader.Find("Standard");
        if (shader == null) shader = Shader.Find("Universal Render Pipeline/Lit");
        if (shader != null) target.GetComponent<Renderer>().sharedMaterial = new Material(shader) { color = color };
    }
}