FROM node:24.24.0-bookworm-slim@sha256:57701ab7c5e907b8a28c043c4ae5dad66156fc2016bc05602f07d688cf2c0202 AS node-base

# Next compiles the Go routes for the image's OS and architecture.
FROM golang:1.27.5-bookworm@sha256:d545147393d9f53226bb60624f0f53a6173493c9d3eb456ec800e15b9152036e AS build
COPY --from=node-base /usr/local/ /usr/local/
WORKDIR /app
ENV NEXT_TELEMETRY_DISABLED=1 GOTOOLCHAIN=local

COPY package.json package-lock.json .nvmrc ./
RUN --mount=type=cache,target=/root/.npm \
    test "$(node -v)" = "v$(cat .nvmrc)" && npm ci --no-audit --no-fund

COPY . .
RUN --mount=type=cache,target=/root/.cache/go-build \
    --mount=type=cache,target=/go/pkg/mod \
    test "$(go env GOVERSION)" = "$(awk '/^toolchain / {print $2}' go.mod)" && \
    mkdir -p public && CHESSLAB_STANDALONE=1 npm run build

FROM node-base AS runtime
WORKDIR /app
ENV NODE_ENV=production NEXT_TELEMETRY_DISABLED=1 HOSTNAME=0.0.0.0 PORT=3000
COPY --from=build /app/.next/standalone ./
COPY --from=build /app/.next/static ./.next/static
COPY --from=build /app/public ./public
RUN mkdir -p .next/cache && chown node:node .next/cache
USER node
EXPOSE 3000
HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
    CMD ["node", "-e", "fetch('http://127.0.0.1:3000/api/health').then(async r => process.exit(r.ok && (await r.json()).status === 'ok' ? 0 : 1)).catch(() => process.exit(1))"]
CMD ["node", "server.js"]
