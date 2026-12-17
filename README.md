# UAV Geofence Audit

Drone safety reviewers need to prove from sampled flight logs whether an aircraft entered restricted airspace and for how long, including breaches that occur between telemetry samples. This Ada 2012 CLI clips each flight segment against altitude-banded geofence polygons, interpolates exact entry and exit points, applies dwell and release hysteresis, and emits breach intervals plus an optional CSV report.

**Stack:** Ada  
**Edition:** Public  
**Maintainer:** Alpha Insiders

## Features
- Polygonal geofence zones with inclusive altitude bands, boundary tests, and ray-casting containment for non-convex shapes
- Segment-polygon parameter clipping catches crossings between telemetry samples and reports interpolated entry and exit coordinates
- Configurable dwell confirmation and release hysteresis merge brief excursions while tracking peak altitude per breach
- Deterministic text summary and CSV breach register with duplicate-zone and malformed-input rejection

## Quick start
```bash
Compile with gnatmake -O2 -Isrc -D build -o build/dronefence src/dronefence.adb, then run ./build/dronefence samples/flight.log samples/fences.txt --dwell 10 --release 3 --report breaches.csv.
```

## Project layout
- `CHANGELOG.md`
- `LICENSE`
- `README.md`
- `VERSION`
- `docs/DEVLOG.md`
- `samples/band-fences.txt`
- `samples/band-flight.log`
- `samples/fences.txt`
- `samples/flight.log`
- `samples/lshape-fences.txt`
- `samples/lshape-flight.log`
- `src/dronefence.adb`
- `src/geo.adb`
- `src/geo.ads`
- `tests/check.sh`

## Versioning
This repository follows a versioned commit timeline: each commit in the history records a concrete milestone, starting from 0.1.0 up to v1.0.0. See `CHANGELOG.md` for the full release timeline.

## License
MIT © 2026 Alpha Insiders
