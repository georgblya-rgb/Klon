// Contract: track data JSON schema types (Newtonsoft JSON).
// Schema fixed by integrator (AgentContract.md §3.1). Units: meters, degrees (rotation).
// Content of Tracks.json entries owned by track executor; schema changes only by integrator.
using System;
using System.Collections.Generic;
using UnityEngine;

namespace KaskadRacing.Core.Contracts
{
    [Serializable]
    public sealed class TrackPoint
    {
        public float x;
        public float y;
        public float z;
    }

    [Serializable]
    public sealed class TrackSpawnPoint : TrackPoint
    {
        public float rotation;
    }

    [Serializable]
    public sealed class TrackDriftZone : TrackPoint
    {
        public float radius;
    }

    [Serializable]
    public sealed class TrackEntry
    {
        public string id;
        public string name;
        public float length;                       // meters
        public List<string> type = new List<string>();
        public string weather;
        public string timeOfDay;
        public int trafficDensity;
        public List<TrackPoint> checkpoints = new List<TrackPoint>();
        public List<TrackSpawnPoint> spawnPoints = new List<TrackSpawnPoint>();
        public List<TrackPoint> nitroPickups = new List<TrackPoint>();
        public List<TrackDriftZone> driftZones = new List<TrackDriftZone>();
        public List<TrackPoint> waypoints = new List<TrackPoint>();
        public string difficulty;
        public int unlockLevel;
    }

    [Serializable]
    public sealed class TrackDatabase
    {
        public List<TrackEntry> tracks = new List<TrackEntry>();
        public Vector3 ToVector3(TrackPoint p) => new Vector3(p.x, p.y, p.z);
    }
}
