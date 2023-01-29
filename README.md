# UAV Geofence Audit

> Drone safety reviewers need to prove from sampled flight logs whether an aircraft entered restricted airspace and for how long, including breaches that occur between telemetry samples. This Ada 2012 CLI clips each flight segment against altitude-banded geofence polygons, interpolates exact entry and exit points, applies dwell and release hysteresis, and emits breach intervals plus an optional CSV report.

**Stack:** Ada

**Status:** v0.11.0 development checkpoint (2023-01-29)

## Recent checkpoints
- v0.6.0 (2021-10-23): clarify load flight logs and altitude-banded polygon fences with sample fixtures implementation notes in...
- v0.7.0 (2022-07-08): load flight logs and altitude-banded polygon fences with sample fixtures
- v0.8.0 (2022-07-16): summarize build continuous raw inside-zone episodes across telemetry segments implementation notes in DEVLOG
- v0.9.0 (2022-09-03): build continuous raw inside-zone episodes across telemetry segments
- v0.10.0 (2023-01-20): apply dwell confirmation and print interpolated breach reports
- v0.11.0 (2023-01-29): summarize write optional CSV breach register with interpolated coordinates and peak altitude...

## Next milestone
- v0.12.0: write optional CSV breach register with interpolated coordinates and peak altitude
