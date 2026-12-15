// Contract: race flow facade. Implemented by integrator (GameManager, Assets/Scripts/Core).
// Race calls StartRace/FinishRace/Pause/Resume/QuitToMenu; HUD/Results subscribe to events.
// Source: AgentContract.md §3.3, V6 Part 17.1.
using System;
using System.Collections.Generic;

namespace KaskadRacing.Core.Contracts
{
    public enum GameState { Boot, MainMenu, Garage, Tuning, Race, Results, Paused }

    public sealed class RaceResults
    {
        public int Position;        // 1..N
        public float Time;          // seconds (SI)
        public int DriftPoints;
        public float MaxSpeed;      // km/h (display)
        public float NitroUsed;     // 0..100
        public int CashReward;
        public int GoldReward;
        public List<string> PartsReward = new List<string>();
        public int BlueprintsReward;
        public int Stars;           // 0..3
    }

    public interface IRaceFlow
    {
        GameState CurrentState { get; }
        event Action<GameState> OnStateChanged;
        event Action OnRaceStart;                 // after countdown (START)
        event Action<RaceResults> OnRaceFinish;
        void StartRace(string eventId, string trackId, string carId);
        void FinishRace(RaceResults results);
        void Pause();
        void Resume();
        void QuitToMenu();
        void SetState(GameState state);
    }
}
