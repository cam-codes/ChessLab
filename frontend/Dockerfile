FROM node:24.24.0-bookworm-slim AS node-base

# Next compiles the Go routes for the image's OS and architecture.
FROM golang:1.27.5-bookworm AS build
COPY --from=node-base /usr/local/ /usr/local/
WORKDIR /app/frontend
ENV NEXT_TELEMETRY_DISABLED=1 GOTOOLCHAIN=local

COPY frontend/package.json frontend/package-lock.json frontend/.nvmrc ./
RUN --mount=type=cache,target=/root/.npm \
    test "$(node -v)" = "v$(cat .nvmrc)" && npm ci --no-audit --no-fund

COPY . /app
RUN --mount=type=cache,target=/root/.cache/go-build \
    --mount=type=cache,target=/go/pkg/mod \
    test "$(go env GOVERSION)" = "$(awk '/^toolchain / {print $2}' /app/go.mod)" && \
    mkdir -p public && CHESSLAB_STANDALONE=1 npm run build

FROM node-base AS runtime
WORKDIR /app
ARG GIT_COMMIT
ARG GIT_TAG
ARG LATEST_TAG
ENV NODE_ENV=production NEXT_TELEMETRY_DISABLED=1 HOSTNAME=0.0.0.0 PORT=3000
ENV CHESSLAB_GIT_COMMIT=$GIT_COMMIT CHESSLAB_GIT_TAG=$GIT_TAG CHESSLAB_LATEST_TAG=$LATEST_TAG


COPY --from=build /app/frontend/.next/standalone ./
COPY --from=build /app/frontend/.next/static ./frontend/.next/static
COPY --from=build /app/frontend/public ./frontend/public

RUN mkdir -p frontend/.next/cache && chown node:node frontend/.next/cache
USER node
EXPOSE 3000

HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
    CMD ["node", "-e", "fetch('http://127.0.0.1:3000/api/health').then(async r => process.exit(r.ok && (await r.json()).status === 'ok' ? 0 : 1)).catch(() => process.exit(1))"]

CMD ["node", "frontend/server.js"]
