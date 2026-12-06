# syntax=docker/dockerfile:1
#
# One build, three runtime images. Pick one with --target:
#   docker build --target alpine     -t laravel-go-demo:alpine .
#   docker build --target from-scratch -t laravel-go-demo:from-scratch .
#   docker build --target distroless -t laravel-go-demo:distroless .

# --- 1. frontend assets (writes public/build) ---
FROM node:22-slim AS assets
WORKDIR /src
COPY package.json package-lock.json ./
RUN npm ci
COPY tsconfig.json vite.config.ts ./
COPY resources ./resources
COPY public ./public
RUN npm run build

# --- 2. static Go binary ---
FROM golang:1.27-alpine AS build
RUN apk add --no-cache ca-certificates
WORKDIR /src
COPY go.mod go.sum ./
RUN go mod download
COPY . .
RUN CGO_ENABLED=0 GOOS=linux go build -trimpath -ldflags="-s -w" -o /out/app .

# --- 3. runtime filesystem: binary + public/ + empty storage/ tree ---
# The binary embeds views and migrations, but still reads public/ and storage/
# from disk at runtime (see go.laravel.com docs/deployment.md).
FROM build AS rootfs
RUN mkdir -p /rootfs/app/storage/logs \
             /rootfs/app/storage/framework/sessions \
             /rootfs/app/storage/app/public \
             /rootfs/app/storage/app/private \
 && cp /out/app /rootfs/app/app
COPY --from=assets /src/public /rootfs/app/public
RUN chown -R 10001:10001 /rootfs/app

# --- runtime A: alpine (has a shell, easy to debug) ---
FROM alpine:3.21 AS alpine
RUN apk add --no-cache ca-certificates
COPY --from=rootfs /rootfs/app /app
ENV APP_ENV=production APP_DEBUG=false SERVER_HOST=0.0.0.0 SERVER_PORT=8000 DATABASE_URL=sqlite:storage/database.sqlite
WORKDIR /app
USER 10001:10001
EXPOSE 8000
ENTRYPOINT ["/app/app"]

# --- runtime B: scratch (smallest, no shell) ---
FROM scratch AS from-scratch
COPY --from=build /etc/ssl/certs/ca-certificates.crt /etc/ssl/certs/ca-certificates.crt
COPY --from=rootfs /rootfs/app /app
ENV APP_ENV=production APP_DEBUG=false SERVER_HOST=0.0.0.0 SERVER_PORT=8000 DATABASE_URL=sqlite:storage/database.sqlite
WORKDIR /app
USER 10001:10001
EXPOSE 8000
ENTRYPOINT ["/app/app"]

# --- runtime C: distroless static (CA certs + tzdata, no shell) ---
FROM gcr.io/distroless/static-debian12 AS distroless
COPY --from=rootfs /rootfs/app /app
ENV APP_ENV=production APP_DEBUG=false SERVER_HOST=0.0.0.0 SERVER_PORT=8000 DATABASE_URL=sqlite:storage/database.sqlite
WORKDIR /app
USER 10001:10001
EXPOSE 8000
ENTRYPOINT ["/app/app"]
