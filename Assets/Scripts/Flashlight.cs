using UnityEngine;

public class Flashlight : MonoBehaviour
{
    public Light beam;
    public KeyCode toggleKey = KeyCode.F;

    void Update()
    {
        if (beam && Input.GetKeyDown(toggleKey)) beam.enabled = !beam.enabled;
    }
}