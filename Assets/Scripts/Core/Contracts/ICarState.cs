// Contract: car state read-model for HUD. Implemented by race executor (CarController).
// SI internally (m/s); SpeedKmh = m/s * 3.6 for display. Source: AgentContract.md §3.3, V6 Part 17.2.
using System;

namespace KaskadRacing.Core.Contracts
{
    public enum CarState { Normal, Drifting, Nitro, Crashed, Finished }

    public interface ICarState
    {
        CarState State { get; }
        float SpeedMetersPerSecond { get; }
        float SpeedKmh { get; }
        float Nitro { get; }                 // 0..100
        int DriftPoints { get; }
        int DriftMultiplier { get; }         // x1/x2/x3/x5
        event Action OnDriftStart;
        event Action<int> OnDriftEnd;        // points
        event Action OnNitroUsed;
        event Action<float> OnCrash;         // intensity 0..1
    }
}
