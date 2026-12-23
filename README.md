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

The Go check runs module, vet and race checks and requires 95% statement coverage. The web check runs Biome, TypeScript, the production build and the smoke test. Playwright checks the API and the homepage on desktop and mobile. Run `E2E_ENV=local npx playwright test` from `frontend/` to start the development server automatically. For `npm run test:e2e` without `E2E_ENV=local`, build first.

The browser suite runs against the local Next.js server. The deployment script's local simulation runs with `bash tests/deploy.sh`.

On pushes to `main`, the build workflow publishes the tested image and deploys it to staging. Version tags starting with `v` publish a release and promote it through staging to production. The deployment workflows create and bootstrap the target VM and support manual deployment and rollback.

Follow the [Google Cloud deployment guide](docs/google-cloud-deployment.md) for the runner and project prerequisites, VM creation, domain registration and DNS records. Staging and production share one VM and have separate deployment histories.

CI reuses Go compilation results and Docker build layers through GitHub Actions caches. The first run populates the caches. Hosted runners still install Playwright's Chromium shell and system dependencies for browser tests on each run. The publishing job loads the tested image with Docker, pushes it to the registry, and records the resulting digest.

`npm test` uses Bash, curl and jq to start the production build on loopback port 3100, check the homepage and Go route, then stop the server. Set `PORT` to use a different port. Run `npm start` to serve the build yourself.

### Local PostgreSQL

From the repository root, use `docker compose -f infra/compose.dev.yaml up -d --wait postgres` to start PostgreSQL 18. The default development connection is `postgresql://chesslab:chesslab@127.0.0.1:5433/chesslab`. The development database uses host port 5433 to avoid the usual PostgreSQL port 5432. Set `POSTGRES_PORT` to change the host port or `POSTGRES_PASSWORD` before the first start to choose a password. Use the same Compose file with `down` to stop the service and preserve the data volume.

### Run with Docker

The frontend and backend have separate Dockerfiles. Both use the repository root as the build context.

```sh
docker build -f frontend/Dockerfile -t chesslab-frontend:local .
docker build -f backend/Dockerfile -t chesslab-backend:base .
```

The backend image provides the Go toolchain and backend sources for future services. It currently runs `go version` by default. No backend server is started by the development Compose project yet. The frontend image still includes the Go toolchain at build time because Next.js compiles the Go health route.

From the repository root, `./scripts/dev-up.sh` builds and starts the web app and PostgreSQL in the `chesslab-dev` Compose project. The local web image is `chesslab-frontend:local`. The app listens on port 3000 by default. Stop both services with

```sh
docker compose -p chesslab-dev -f infra/compose.dev.yaml -f infra/compose.local.yaml down
```

To stop only PostgreSQL without deleting its data, run `docker compose -p chesslab-dev -f infra/compose.dev.yaml stop postgres`. If you started the older setup under the `infra` project, use `-p infra` for its containers instead. The old and new project names have separate volumes.

After building `chesslab-frontend:local`, `./scripts/ci-up.sh` starts it on port 3310. Set `CHESSLAB_IMAGE` and `CHESSLAB_PORT` to use another local image or port. Stop it with

```sh
CHESSLAB_IMAGE=chesslab-frontend:local CHESSLAB_PORT=3310 docker compose -p chesslab-ci -f infra/compose.yaml down
```

### GitHub Actions

`build.yml` runs on pull requests to `main`, pushes to `main`, tags and merge groups. It calls `ci.yml` for Go and web checks, builds and tests the container, and uploads the tested image archive. The merge gate requires both sets of checks to pass. Pushes publish the tested image using Docker and record its digest.

The manual **Manage ChessLab VM** workflow offers create, recreate and delete actions. **Deploy to staging**, **Promote release to production** and **Roll back deployment** can also be run from the Actions tab. Deployment requires a configured Linux runner with the `chesslab-deployer` label and access to the Google Cloud project. See the deployment guide for details.

### Build information

The footer on every page links to the source code and shows the commit, exact tag and latest reachable tag. [`GET /api/build-info`](http://localhost:3000/api/build-info) returns the same values as JSON, along with the source URL. Container builds embed Git metadata and local development reads it from the checkout when available.


### Repository layout

- `frontend/` holds the Next.js app, Go HTTP handlers, React components and browser tests.
- `backend/internal/` reserves Go packages for chess, PGN replay, engine analysis, jobs, reports and storage. The curated replay fixture is [tests/fixtures/game1.pgn](tests/fixtures/game1.pgn). Personal PGN exports can go in the ignored `tests/local/` directory.
- `backend/cmd/worker/` and `backend/migrations/` are reserved for the background worker and database schema. Directories containing only `.gitkeep` mark future work.
- `infra/` contains the Docker build and Compose files, `scripts/` holds development checks, and `tests/` contains shell checks and fixtures.
- `go.mod` stays at the root to provide one Go module for both the Next.js handlers and the backend packages. The `go 1.24.0` line sets the minimum Go version and language behavior. `toolchain go1.27.5` selects the preferred toolchain when automatic toolchain selection is enabled.
