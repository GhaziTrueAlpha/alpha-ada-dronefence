# UAV Geofence Audit

> Drone safety reviewers need to prove from sampled flight logs whether an aircraft entered restricted airspace and for how long, including breaches that occur between telemetry samples. This Ada 2012 CLI clips each flight segment against altitude-banded geofence polygons, interpolates exact entry and exit points, applies dwell and release hysteresis, and emits breach intervals plus an optional CSV report.

**Stack:** Ada

**Status:** v0.4.0 development checkpoint (2020-01-29)

## Recent checkpoints
- v0.1.0 (2019-11-18): bootstrap dronefence Ada CLI parsing for flight, fences, dwell, release, and report
- v0.2.0 (2019-11-23): refine define Geo package types for altitude-banded zones and interval results implementation notes in DEVLOG
- v0.3.0 (2020-01-17): define Geo package types for altitude-banded zones and interval results
- v0.4.0 (2020-01-29): document implement point containment and segment-polygon clipping intervals implementation notes in DEVLOG

## Next milestone
- v0.5.0: implement point containment and segment-polygon clipping intervals
