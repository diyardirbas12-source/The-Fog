using UnityEngine;

[RequireComponent(typeof(CharacterController))]
public class PlayerHorrorController : MonoBehaviour
{
    public Transform cameraPivot;
    public float moveSpeed = 2.7f;
    public float gravity = -18f;
    public float lookSensitivity = 2f;
    CharacterController controller;
    float pitch;
    Vector3 velocity;

    void Awake() { controller = GetComponent<CharacterController>(); }

    void Update()
    {
        float h = Input.GetAxis("Horizontal");
        float v = Input.GetAxis("Vertical");
        Vector3 forward = Vector3.ProjectOnPlane(Camera.main.transform.forward, Vector3.up).normalized;
        Vector3 right = Vector3.ProjectOnPlane(Camera.main.transform.right, Vector3.up).normalized;
        Vector3 move = Vector3.ClampMagnitude(forward * v + right * h, 1f);
        controller.Move(move * moveSpeed * Time.deltaTime);

        if (controller.isGrounded && velocity.y < 0f) velocity.y = -2f;
        velocity.y += gravity * Time.deltaTime;
        controller.Move(velocity * Time.deltaTime);

        transform.Rotate(Vector3.up * (Input.GetAxis("Mouse X") * lookSensitivity));
        pitch = Mathf.Clamp(pitch - Input.GetAxis("Mouse Y") * lookSensitivity, -35f, 65f);
        if (cameraPivot) cameraPivot.localRotation = Quaternion.Euler(pitch, 0f, 0f);
    }
}