// GameManager — минимальный стаб интегратора (base commit).
// Владелец: интегратор (AgentContract.md §2.4). Реализует IRaceFlow.
// Без игровой логики: события и состояния, вызовы логируются. Гонка использует этот
// фасад, но не переписывает его (только патчем по §4).
using System;
using KaskadRacing.Core.Contracts;
using UnityEngine;

namespace KaskadRacing.Core
{
    public sealed class GameManager : MonoBehaviour, IRaceFlow
    {
        public static GameManager Instance { get; private set; }

        public GameState CurrentState { get; private set; } = GameState.Boot;

        public event Action<GameState> OnStateChanged;
        public event Action OnRaceStart;
        public event Action<RaceResults> OnRaceFinish;

        private void Awake()
        {
            if (Instance != null && Instance != this)
            {
                Destroy(gameObject);
                return;
            }
            Instance = this;
            DontDestroyOnLoad(gameObject);
        }

        public void StartRace(string eventId, string trackId, string carId)
        {
            Debug.Log($"[GameManager] StartRace event={eventId} track={trackId} car={carId}");
            SetState(GameState.Race);
            // Обратный отсчёт и разблокировка машины — зона гонки (RaceFlow).
            // Интегратор вызывает OnRaceStart после того, как гонка сообщит о готовности.
        }

        /// <summary>Вызывается исполнителем гонки после обратного отсчёта (START).</summary>
        public void RaiseRaceStart()
        {
            Debug.Log("[GameManager] OnRaceStart");
            OnRaceStart?.Invoke();
        }

        public void FinishRace(RaceResults results)
        {
            Debug.Log($"[GameManager] FinishRace pos={results.Position} time={results.Time:F2}");
            OnRaceFinish?.Invoke(results);
            SetState(GameState.Results);
        }

        public void Pause() => SetState(GameState.Paused);
        public void Resume() => SetState(GameState.Race);

        public void QuitToMenu()
        {
            Debug.Log("[GameManager] QuitToMenu");
            SetState(GameState.MainMenu);
        }

        public void SetState(GameState state)
        {
            if (CurrentState == state) return;
            CurrentState = state;
            OnStateChanged?.Invoke(state);
        }
    }
}
