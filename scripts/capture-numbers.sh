#!/usr/bin/env bash
# Records the real numbers for the video. Run from the project root.
# Output is printed and saved to numbers.txt (gitignored).
set -euo pipefail
cd "$(dirname "$0")/.."

OUT=numbers.txt
: > "$OUT"
log() { echo "$@" | tee -a "$OUT"; }
now() { date +%s.%N; }
secs() { awk -v a="$1" -v b="$2" 'BEGIN{printf "%.1f s", b-a}'; }

log "# Laravel Go tiny-image numbers  ($(date -Is))"
log "go: $(go version)"
log "docker: $(docker --version)"
log

log "## Local binary"
mkdir -p /tmp/lgo-capture
CGO_ENABLED=0 go build -trimpath -o /tmp/lgo-capture/app-plain .
log "default flags:        $(du -h /tmp/lgo-capture/app-plain | cut -f1)"
t0=$(now); CGO_ENABLED=0 go build -a -trimpath -ldflags="-s -w" -o /tmp/lgo-capture/app-stripped .; t1=$(now)
log "-ldflags='-s -w':     $(du -h /tmp/lgo-capture/app-stripped | cut -f1)  (full rebuild: $(secs "$t0" "$t1"))"
t0=$(now); CGO_ENABLED=0 go build -trimpath -ldflags="-s -w" -o /tmp/lgo-capture/app-stripped .; t1=$(now)
log "cached rebuild:       $(secs "$t0" "$t1")"
log "static? $(file /tmp/lgo-capture/app-stripped | grep -o 'statically linked' || echo 'NO')"
log

log "## Docker builds (cold = --no-cache)"
for target in alpine from-scratch distroless; do
  t0=$(now); docker build -q --no-cache --target "$target" -t "laravel-go-demo:$target" . >/dev/null; t1=$(now)
  log "$target cold build: $(secs "$t0" "$t1")"
  t0=$(now); docker build -q --target "$target" -t "laravel-go-demo:$target" . >/dev/null; t1=$(now)
  log "$target cached build: $(secs "$t0" "$t1")"
done
log
log "## Image sizes"
docker images laravel-go-demo --format 'table {{.Tag}}\t{{.Size}}' | tee -a "$OUT"
log

log "## Idle memory / startup (per target)"
KEY="$(go run . key:generate --show 2>/dev/null | tail -1)"
for target in alpine from-scratch distroless; do
  name="lgo-$target"
  docker rm -f "$name" >/dev/null 2>&1 || true
  t0=$(now)
  docker run -d --name "$name" -e APP_KEY="$KEY" -p 8000:8000 "laravel-go-demo:$target" >/dev/null
  until curl -fs http://127.0.0.1:8000/up >/dev/null 2>&1; do
    sleep 0.05
    [ "$(awk -v a="$(now)" -v b="$t0" 'BEGIN{print (a-b>30)}')" = 1 ] && { log "$target: did not become healthy"; break; }
  done
  t1=$(now)
  log "$target: docker run -> /up 200 in $(secs "$t0" "$t1")"
  sleep 5
  log "$target: $(docker stats --no-stream --format 'mem={{.MemUsage}} cpu={{.CPUPerc}}' "$name")"
  docker rm -f "$name" >/dev/null
done
log
log "Saved to $OUT"
