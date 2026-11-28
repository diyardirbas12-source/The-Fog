using UnityEngine;

public class CluePickup : MonoBehaviour
{
    [TextArea] public string clue = "A torn note: I went to the old house. Please find me.";
    bool collected;

    void Update()
    {
        if (collected) return;
        transform.Rotate(0f, 35f * Time.deltaTime, 0f);
        if (Camera.main && Vector3.Distance(Camera.main.transform.position, transform.position) < 2.2f && Input.GetKeyDown(KeyCode.E))
        {
            collected = true;
            Debug.Log(clue);
            gameObject.SetActive(false);
        }
    }
}