// Contract: track data provider. Implemented by race executor (TrackManager).
// Data source: Assets/Data/Tracks.json + scene anchors. Names of scene objects are NOT a contract.
// Units: meters (SI). Source: AgentContract.md §3.1.
using System.Collections.Generic;
using System.Threading.Tasks;
using UnityEngine;

namespace KaskadRacing.Core.Contracts
{
    public interface ITrackDataProvider
    {
        string TrackId { get; }
        float TrackLengthMeters { get; }
        IReadOnlyList<Vector3> Checkpoints { get; }
        IReadOnlyList<Vector3> SpawnPoints { get; }
        IReadOnlyList<Vector3> NitroPickups { get; }
        IReadOnlyList<Vector3> Waypoints { get; }
        float GetProgress(Vector3 playerPos);      // 0..1
        bool IsWrongWay(Vector3 playerPos);
        Vector3 GetNextCheckpoint(Vector3 playerPos);
        Task LoadTrackAsync(string trackId);
        void UnloadTrack();
    }
}
