# Zone: race executor (vehicle)

`CarController`, `CarPhysics` (kinematic Rigidbody, bicycle model + slip angle, no WheelCollider),
`CarStats` (ScriptableObject), chase camera. SI units inside (m/s); display × 3.6 → km/h.
GC Alloc = 0 in race: pools, no LINQ/new in Update. See AgentContract.md §3.3, §3.5.
