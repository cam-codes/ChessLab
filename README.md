# ChessLab

ChessLab is the planned chess review and training platform for [chesswith.cam](https://chesswith.cam). It will help players and coaches turn completed games into interactive reviews, player insights and targeted practice.

## Planned experience

1. Paste or upload a PGN file containing one or more games.
2. Replay a game on an interactive board.
3. Request Stockfish analysis and follow its progress.
4. Review mistakes, evaluations and suggested continuations.
5. Explore patterns across games and create training collections.

The initial release focuses on standard chess and PGN imports. The current foundation includes a starter web app and a Go health endpoint. The features above describe the intended product.

## Architecture

| Component     | Planned technology                                  |
| ------------- | --------------------------------------------------- |
| Web interface | Next.js App Router, TypeScript, Tailwind CSS        |
| Web API       | Experimental Next.js Go Route Handlers (`route.go`) |
| Analysis      | Go background worker and Stockfish via UCI          |
| Persistence   | PostgreSQL and SQL migrations                       |
| Deployment    | Docker Compose on a Google Cloud Compute Engine VM  |
| Delivery      | GitHub Actions workflows                            |

Go packages will contain the shared chess, analysis and storage logic. The Next.js application will handle web requests while a separate worker runs long analysis jobs.

Next.js Go routes are experimental. They require Turbopack, `experimental.goRoutes` and Go 1.24 or newer for development and builds. React and TypeScript continue to run on Node.js. The [Go route reference](https://nextjs.org/docs/app/api-reference/file-conventions/route-go) describes the current limitations.

## Roadmap

- PGN import, legal replay and an interactive board
- Single-position Stockfish analysis
- Persistent background jobs and progress
- Game review and mistake classification
- Player insights and training collections
- VM deployment through GitHub Actions

See [chesslab.plan.md](docs/chesslab.plan.md) for the architecture, milestones, testing approach and deployment plan.

## Getting started

The starter app serves the ChessLab homepage and a Go health check. Use Node.js 24.24.0 (`frontend/.nvmrc`) and Go 1.27.5 (`go.mod`). With Go on your PATH and [nvm](https://github.com/nvm-sh/nvm) installed, run the following from the repository root.

```sh
cd frontend
nvm install
npm ci
npm run dev
```

Open [localhost:3000](http://localhost:3000) and follow **Check API health**. A working Go route returns `{"status":"ok"}` from [`GET /api/health`](http://localhost:3000/api/health). This checks the Next.js and Go integration without requiring a database or Stockfish.

### Checks and production build

From `frontend/` run

```sh
npm run check:go
npm run check:web
npx playwright install chromium
npm run test:e2e
```

The Go check runs formatting, module, vet and race checks and requires 80% statement coverage. The web check runs Biome, TypeScript, the production build and the smoke test. Playwright checks the API and the homepage on desktop and mobile. Run `npm run build` before `npm run test:e2e` when running the browser tests independently.

The container check requires Docker and Docker Compose. Run `npm run test:image` to build and exercise the web image with the browser suite. The workflow also runs the deployment script's local simulation with `bash tests/deploy.sh`.

On pushes to `main`, the workflow publishes the tested image. Automated staging and production deployments are pending a deployment workflow and a configured host. The local deployment script is in `infra/deploy.sh`.

CI reuses Go compilation results and Docker build layers through GitHub Actions caches. The first run populates the caches. Hosted runners still install Playwright's Chromium shell and system dependencies for browser tests on each run. The publishing job loads the tested image with Docker, pushes it to the registry, and records the resulting digest.

`npm test` uses Bash, curl and jq to start the production build on loopback port 3100, check the homepage and Go route, then stop the server. Set `PORT` to use a different port. Run `npm start` to serve the build yourself.

### Local PostgreSQL

From the repository root, use `docker compose -f infra/compose.dev.yaml up -d --wait postgres` to start PostgreSQL 18. The default development connection is `postgresql://chesslab:chesslab@127.0.0.1:5432/chesslab`. Set `POSTGRES_PORT` to change the host port or `POSTGRES_PASSWORD` before the first start to choose a password. Use the same Compose file with `down` to stop the service and preserve the data volume.

### Run with Docker

From the repository root, `./scripts/dev-up.sh` builds and starts the web app and PostgreSQL. The app listens on port 3000 by default. Stop both services with

```sh
docker compose -p chesslab-dev -f infra/compose.dev.yaml -f infra/compose.local.yaml down
```

For the prebuilt image used by CI, `./scripts/ci-up.sh` starts `chesslab:tested` on port 3310. Set `CHESSLAB_IMAGE` and `CHESSLAB_PORT` to use another local image or port. Stop it with

```sh
CHESSLAB_IMAGE=chesslab:tested CHESSLAB_PORT=3310 docker compose -p chesslab-ci -f infra/compose.yaml down
```

### GitHub Actions

`ci.yml` runs Go and web checks, calls `build.yml` to build and test the container, and reports the ChessLab merge gate. After a successful push to `main`, it publishes the tested image. `build.yml` uses the shared Docker build cache and uploads the image archive for publishing.

VM creation, staging and release deployment, and rollback workflows are planned. `infra/deploy.sh` already provides deployment and rollback on a configured host, with local simulation checks in `tests/deploy.sh`.

### Repository layout

- `frontend/` holds the Next.js app, Go HTTP handlers, React components and browser tests.
- `backend/internal/` reserves Go packages for chess, PGN replay, engine analysis, jobs, reports and storage. The curated replay fixture is [tests/fixtures/game1.pgn](tests/fixtures/game1.pgn). Personal PGN exports can go in the ignored `tests/local/` directory.
- `backend/cmd/worker/` and `backend/migrations/` are reserved for the background worker and database schema. Directories containing only `.gitkeep` mark future work.
- `infra/` contains the Docker build and Compose files, `scripts/` holds development checks, and `tests/` contains shell checks and fixtures.
- `go.mod` stays at the root to provide one Go module for both the Next.js handlers and the backend packages. The `go 1.24.0` line sets the minimum Go version and language behavior. `toolchain go1.27.5` selects the preferred toolchain when automatic toolchain selection is enabled.
