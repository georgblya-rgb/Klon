// Contract: input provider. Implemented by race executor (InputManager, Assets/Scripts/Input).
// Race code reads input ONLY through this interface (never Input.GetAxis directly).
// Fixed timestep 0.02s (50 Hz): FixedUpdate samples state; touch commands (NitroEdge)
// carried in a queue until the physics step processes them. Hold != edge.
// Source: AgentContract.md §3.2, V6 Parts 5.3/7.
namespace KaskadRacing.Core.Contracts
{
    public enum ControlScheme { Arrows, Tilt, SteeringWheel, Gamepad }

    public interface IInputProvider
    {
        ControlScheme Scheme { get; set; }
        float Sensitivity { get; set; }   // default 1.0
        bool AutoGas { get; set; }
        float GetSteer();                 // -1..1
        float GetGas();                   // 0..1
        float GetBrake();                 // 0..1
        bool IsNitroPressed();            // hold
        bool IsHandbrakePressed();
        bool IsPausePressed();            // edge
        void CalibrateTilt();
    }
}
