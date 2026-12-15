// Contract: checkpoint system. Implemented by race executor (CheckpointSystem).
// Anchors are registered by track data (JSON/scene), NOT found by object name.
// Finish counts only after ALL checkpoints in order. Source: AgentContract.md §3.1.
using System;
using System.Collections.Generic;
using UnityEngine;

namespace KaskadRacing.Core.Contracts
{
    public sealed class CheckpointAnchor
    {
        public int Index;
        public Vector3 Position;
        public float RadiusMeters;
        public bool IsFinish;
    }

    public interface ICheckpointSystem
    {
        int CurrentCheckpointIndex { get; }
        int TotalCheckpoints { get; }
        bool IsFinished { get; }
        event Action<int> OnCheckpointPassed;
        event Action OnFinish;
        event Action<bool> OnWrongWay;
        void Reset();
        void RegisterCheckpoint(CheckpointAnchor anchor);
    }
}
