#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
BUILD=$(mktemp -d)
trap 'rm -rf "$BUILD"' EXIT
cd "$ROOT"
gnatmake -q -O2 -Isrc -D "$BUILD" -o "$BUILD/dronefence" src/dronefence.adb
"$BUILD/dronefence" samples/flight.log samples/fences.txt --dwell 10 --release 3 --report "$BUILD/breaches.csv" > "$BUILD/report.txt"
grep -Fq 'flight=samples/flight.log samples=11 zones=2 dwell=10.0s release=3.0s' "$BUILD/report.txt"
grep -Fq 'ZONE Z-Alpha breaches=1' "$BUILD/report.txt"
grep -Fq 'ZONE Z-Bravo breaches=1' "$BUILD/report.txt"
grep -Fq 'BREACH Z-Alpha 15.00 56.25 41.25 max_alt=80.0 entry=51.500000,-0.115000 exit=51.520000,-0.115000' "$BUILD/report.txt"
grep -Fq 'BREACH Z-Bravo 67.50 86.67 19.17 max_alt=130.0 entry=51.532000,-0.126250 exit=51.540000,-0.130000' "$BUILD/report.txt"
grep -q '^SUMMARY breaches=2$' "$BUILD/report.txt"
grep -q '^TOTAL_BREACH_S: 60.42$' "$BUILD/report.txt"
[ "$(wc -l < "$BUILD/breaches.csv")" -eq 3 ]
head -n 1 "$BUILD/breaches.csv" | grep -q '^zone,entry_s,exit_s,duration_s,max_alt_m,entry_lat,entry_lon,exit_lat,exit_lon$'
awk -F',' '$1 == "Z-Alpha" { ok = ($2 + 0 == 15.00 && $3 + 0 == 56.25 && $4 + 0 == 41.25 && $5 + 0 == 80.0) } END { exit !ok }' "$BUILD/breaches.csv"
awk -F',' '$1 == "Z-Bravo" { ok = ($2 > 67.49 && $2 < 67.51 && $3 > 86.66 && $3 < 86.68 && $5 + 0 == 130.0) } END { exit !ok }' "$BUILD/breaches.csv"
"$BUILD/dronefence" samples/flight.log samples/fences.txt --dwell 20 > "$BUILD/dwell20.txt"
grep -q '^ZONE Z-Bravo breaches=0$' "$BUILD/dwell20.txt"
grep -q '^SUMMARY breaches=1$' "$BUILD/dwell20.txt"
grep -q '^TOTAL_BREACH_S: 41.25$' "$BUILD/dwell20.txt"
"$BUILD/dronefence" samples/flight.log samples/fences.txt --dwell 60 > "$BUILD/dwell60.txt"
grep -q '^SUMMARY breaches=0$' "$BUILD/dwell60.txt"
grep -q '^TOTAL_BREACH_S: 0.00$' "$BUILD/dwell60.txt"
"$BUILD/dronefence" samples/lshape-flight.log samples/lshape-fences.txt --dwell 3 --release 4 > "$BUILD/notch.txt"
grep -q '^ZONE Z-Notch breaches=2$' "$BUILD/notch.txt"
grep -Fq 'BREACH Z-Notch 15.00 20.00 5.00 max_alt=55.0 entry=51.507500,-0.110000 exit=51.510000,-0.115000' "$BUILD/notch.txt"
grep -Fq 'BREACH Z-Notch 25.00 35.00 10.00 max_alt=60.0 entry=51.512500,-0.120000 exit=51.515000,-0.130000' "$BUILD/notch.txt"
grep -q '^TOTAL_BREACH_S: 15.00$' "$BUILD/notch.txt"
"$BUILD/dronefence" samples/lshape-flight.log samples/lshape-fences.txt --dwell 3 --release 6 > "$BUILD/merged.txt"
grep -q '^ZONE Z-Notch breaches=1$' "$BUILD/merged.txt"
grep -Fq 'BREACH Z-Notch 15.00 35.00 20.00 max_alt=60.0 entry=51.507500,-0.110000 exit=51.515000,-0.130000' "$BUILD/merged.txt"
grep -q '^SUMMARY breaches=1$' "$BUILD/merged.txt"
grep -q '^TOTAL_BREACH_S: 20.00$' "$BUILD/merged.txt"
"$BUILD/dronefence" samples/band-flight.log samples/band-fences.txt --dwell 5 --release 0 > "$BUILD/band.txt"
grep -q '^ZONE Z-Band breaches=2$' "$BUILD/band.txt"
grep -Fq 'BREACH Z-Band 10.00 20.00 10.00 max_alt=200.0 entry=51.505000,-0.095000 exit=51.505000,-0.095000' "$BUILD/band.txt"
grep -Fq 'BREACH Z-Band 40.00 56.67 16.67 max_alt=200.0 entry=51.505000,-0.095000 exit=51.505000,-0.095000' "$BUILD/band.txt"
grep -q '^TOTAL_BREACH_S: 26.67$' "$BUILD/band.txt"
"$BUILD/dronefence" samples/band-flight.log samples/band-fences.txt --dwell 5 --release 25 > "$BUILD/band-merged.txt"
grep -q '^ZONE Z-Band breaches=1$' "$BUILD/band-merged.txt"
grep -Fq 'BREACH Z-Band 10.00 56.67 46.67 max_alt=200.0' "$BUILD/band-merged.txt"
grep -q '^TOTAL_BREACH_S: 46.67$' "$BUILD/band-merged.txt"
cat samples/fences.txt samples/lshape-fences.txt > "$BUILD/all-fences.txt"
printf 'ZONE Z-Band 100 200\nV 51.500 -0.100\nV 51.500 -0.090\nV 51.510 -0.090\nZONE Z-Band 0 50\nV 51.0 0.0\nV 51.0 1.0\nV 51.1 1.0\n' > "$BUILD/dup-fences.txt"
if "$BUILD/dronefence" samples/flight.log "$BUILD/dup-fences.txt" > "$BUILD/dup.txt" 2>&1; then exit 1; fi
grep -qi 'duplicate zone id' "$BUILD/dup.txt"
printf '0 95.0 -0.100 50\n10 95.0 -0.100 60\n' > "$BUILD/bad-lat.log"
if "$BUILD/dronefence" "$BUILD/bad-lat.log" samples/fences.txt > "$BUILD/badlat.txt" 2>&1; then exit 1; fi
grep -qi 'latitude outside' "$BUILD/badlat.txt"
if "$BUILD/dronefence" samples/flight.log samples/fences.txt --dwell -1 > "$BUILD/neg.txt" 2>&1; then exit 1; fi
grep -qi 'non-negative' "$BUILD/neg.txt"
printf '0 51.500 -0.100 50\n10 51.505 -0.105 50 extra\n' > "$BUILD/extra.log"
if "$BUILD/dronefence" "$BUILD/extra.log" samples/fences.txt > "$BUILD/extra.txt" 2>&1; then exit 1; fi
grep -qi 'extra fields' "$BUILD/extra.txt"
echo "dronefence 1.0 checks passed"
