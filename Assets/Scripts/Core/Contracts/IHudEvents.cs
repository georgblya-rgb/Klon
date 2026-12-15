// Contract: HUD events. Race/gonka raises these; HUD (integrator) subscribes.
// HUD updates at 10 Hz (0.1s), never polls per frame, no string concat in Update.
// Source: AgentContract.md §3.4, V6 Parts 5.9/15.2.
using System;

namespace KaskadRacing.Core.Contracts
{
    public interface IHudEvents
    {
        event Action<float> OnSpeedChanged;            // km/h
        event Action<int, int> OnPositionChanged;      // pos, total
        event Action<int, int> OnLapChanged;           // lap, totalLaps
        event Action<float> OnTimeChanged;             // seconds
        event Action<int, int> OnDriftPointsChanged;   // points, multiplier
        event Action<float> OnNitroChanged;            // 0..100
        event Action<int> OnCountdown;                 // 3,2,1, 0=START
        event Action OnFinish;                         // "FINISH!"
        event Action<bool> OnWrongWay;                 // "wrong way" + arrow
    }
}
