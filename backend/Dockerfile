# Go build environment for future ChessLab backend services.
FROM golang:1.27.5-bookworm AS base

WORKDIR /app
ENV GOTOOLCHAIN=local

COPY go.* ./
RUN go mod download
COPY backend/ ./backend/

# Inject build info into the site
ARG GIT_COMMIT

# Empty git tag by default, only set on tagged releases
ARG GIT_TAG

# Latest tag, for building compare URL
ARG LATEST_TAG

ENV GIT_COMMIT=$GIT_COMMIT
ENV LATEST_TAG=$LATEST_TAG
ENV GIT_TAG=$GIT_TAG
LABEL org.opencontainers.image.revision=$GIT_COMMIT

CMD ["go", "version"]
