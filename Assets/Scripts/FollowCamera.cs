using UnityEngine;

public class FollowCamera : MonoBehaviour
{
    public Transform target;
    public Vector3 offset = new Vector3(0f, 2.15f, -4.1f);
    public float smooth = 8f;

    void LateUpdate()
    {
        if (!target) return;
        transform.position = Vector3.Lerp(transform.position, target.TransformPoint(offset), Time.deltaTime * smooth);
        transform.LookAt(target.position + Vector3.up * 1.4f);
    }
}