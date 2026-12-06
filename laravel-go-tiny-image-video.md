---
name: laravel-go-tiny-image-video
description: YouTube video and demo showing a Laravel Go app compiled to one binary and shipped in a tiny Alpine (or scratch) Docker image, to make the point that deployment effort drops sharply versus a PHP stack
category: personal
status: idea
sensitivity: public
started: 2026-12
updated: 2026-12-06
---

## What it is

A YouTube video for Amitav's channel plus the demo behind it. He builds a
Laravel Go app, compiles it to a single binary, drops it into the smallest
practical Docker image (Alpine, possibly scratch), runs it, and shows how small
the shipped image is.

This file is a handoff: it holds the plan, the exact steps to run, and what
still needs checking, so the build can be picked up cold.

## Why

Laravel Go entered beta on 2026-12-02, one day after Laravel Rust (2026-12-01).
Both are designed to ship as one compiled binary. His thesis: deployment effort
falls sharply when the whole app is one file, because a PHP deploy needs nginx,
PHP-FPM, extensions, Composer and opcache tuning, and a binary needs none of it.

The news hook is timely, so the video should go out while the launch is fresh.

## Shape and stack

- **App:** Laravel Go, created with `laravel new example-app --go`. Needs
  Go 1.27 or later (per launch coverage; confirm against the official docs).
- **Build:** multi-stage Dockerfile. Stage 1 is a Go image that compiles a
  static binary. Stage 2 is the runtime image that copies in only the binary.
- **Runtime image options, to compare on camera:**
  1. `alpine` (about 5 MB base): has a shell, so it is easy to debug.
  2. `scratch` (0 MB base): smallest possible, no shell, needs CA certs copied in.
  3. Optionally `gcr.io/distroless/static`: middle ground, includes CA certs and a non-root user.
- **Database:** start with SQLite so the demo is truly one container. Mention
  Postgres/MySQL as an external service for real apps.

### Starting Dockerfile (verify against what Laravel Go actually generates)

```dockerfile
# --- build ---
FROM golang:1.27-alpine AS build
WORKDIR /src
COPY go.mod go.sum ./
RUN go mod download
COPY . .
# static binary, symbols stripped, paths trimmed
RUN CGO_ENABLED=0 GOOS=linux go build -trimpath -ldflags="-s -w" -o /out/app .

# --- run ---
FROM alpine:3.21
RUN apk add --no-cache ca-certificates \
 && adduser -D -u 10001 app
USER app
COPY --from=build /out/app /app
EXPOSE 8000
ENTRYPOINT ["/app"]
```

Notes on the Dockerfile:
- `CGO_ENABLED=0` is what makes the binary static and lets `scratch` work. If
  Laravel Go's SQLite driver needs CGO, the binary is not static. Check this
  first, and switch to a pure-Go SQLite driver if needed.
- The pinned Go and Alpine tags are placeholders. Use whatever is current.
- If the framework serves views, assets or migrations from disk, they must be
  embedded in the binary or copied into the image. Find out which.

## Where it is right now

Project scaffolded in this folder (2026-12-06) and the Docker build works for all
three runtime targets. Next action: record the video. Re-run
`scripts/capture-numbers.sh` on the day to get final numbers.

## Demo plan (the order to shoot it in)

1. **Baseline, 30 seconds.** Show what a typical PHP Laravel deploy needs:
   nginx, PHP-FPM, extensions, Composer. A list on screen is enough, or his
   own image size if he has one handy.
2. **Create the app.** `laravel new example-app --go`, add one route and one
   page so there is something to load.
3. **Build the binary locally.** Run `go build`, then `ls -lh` the output. Show
   the size and the build time.
4. **Write the Dockerfile** and run `docker build -t laravel-go-demo .`.
5. **Show the size.** `docker images laravel-go-demo`, and `docker history` to
   show there are only a few layers.
6. **Run it.** `docker run --rm -p 8000:8000 laravel-go-demo`, then open it in
   the browser.
7. **Show it is lean at runtime.** `docker stats` for idle memory and CPU.
8. **Comparison table on screen:** Alpine vs scratch vs distroless image size.
9. **Honest ending.** What the binary does not solve: database, queues, TLS,
   secrets, migrations, zero-downtime restarts, backups.

## Numbers to capture while recording

Record these during the real run so nothing on screen is invented:
- Binary size before and after `-ldflags="-s -w"`
- Build time, cold and cached
- Final image size for each runtime option
- Idle memory from `docker stats`
- Time from `docker run` to first successful response
- If he wants a PHP comparison: image size and idle memory of the same app on
  his usual PHP-FPM setup

## Constraints

- Beta software. APIs and commands may change, so check the docs the day he records.
- Launch benchmarks ("18x faster than Laravel PHP", 1,774 req/s) are
  Laravel's own figures. Do not present them as independent results. Quote them
  as claims, or run his own test.
- Reported launch figures for a hello-world style build: Go binary about
  34 MB, Rust about 43 MB, Go release build about 1 second vs about 55 seconds
  for Rust. Treat as reference only and replace with his own measurements.
- Keep the tone his: honest, no hype, no "PHP is dead" framing. His audience
  includes PHP/Laravel developers.

## Decisions

- **2026-12-05 — Go, not Rust, for the demo.** Chosen by Amitav. Cost: skips the
  Rust story, though Go's fast compile keeps the demo smooth. Rust could be a
  follow-up video.
- **2026-12-05 — Docker image as the proof, not a bare VPS.** An image size is
  an easy number to show on screen. Cost: Docker adds its own layer, so the
  "smallest Linux instance" claim from the first idea is shown indirectly.

## Open questions

- ~~Static binary?~~ Answered: yes, with the SQLite driver (see session log).
- ~~Embedded?~~ Answered: views and migrations yes; `public/` and `storage/` no.
- Which runtime image does he want as the headline: Alpine for familiarity or
  scratch for the smallest number?
- Does he want a PHP comparison on screen, and does he have an app to compare with?
- Talking-head explainer or screen-recorded demo? This file assumes demo.

## Idea backlog

- Follow-up: the same app on a 512 MB VPS with no Docker, just the binary and systemd.
- Follow-up: Laravel Rust version, with the longer compile time as the tradeoff.
- Follow-up: deploy the same image to Laravel Cloud and compare effort.
- Thumbnail: use `skills/thumbnail-prompt.md`, built around the image-size number.

## Session log

- **2026-12-06** — Scaffolded the project in this folder. Needed Laravel CLI 0.5.1
  (0.3.0 had no `--go`). Findings:
  - **Static build works.** `CGO_ENABLED=0` gives a statically linked binary. The
    default DB is Postgres; switched to the pure-Go `go.laravel.com/db/sqlite`
    driver (edit in `bootstrap/app.go`, `DATABASE_URL=sqlite:storage/database.sqlite`).
  - **Not truly one file.** Views, migrations and seeders are embedded. `public/`
    (Vite build output) and `storage/` are read from disk at runtime, so the image
    copies them in next to the binary. Honest framing for the video.
  - **Run needs env:** `APP_KEY` (from `go run . key:generate --show`), and
    `SERVER_HOST=0.0.0.0` (baked into the Dockerfile). Migrate with
    `docker exec <c> /app/app migrate --force` (works even on scratch).
  - **First numbers (this machine):** binary 51M default, 35M with `-s -w`; images
    alpine 64.5MB, scratch 51.3MB, distroless 57.1MB; idle memory about 4.4MiB;
    `docker run` to `/up` 200 in about 0.2 s. Full Go rebuild about 28 s here, not
    the ~1 s launch figure (that is probably an incremental build).
  - Dockerfile targets: `alpine`, `from-scratch`, `distroless`.

- **2026-12-05** — Checked the premise. Laravel Rust (beta 2026-12-01) and Laravel
  Go (beta 2026-12-02) both exist and target a single binary. Agreed the video
  claims should be softened to "deployment gets much simpler", not "no
  infrastructure needed". Agreed to demo with Docker image size.
