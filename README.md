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

See [chesslab.plan.md](chesslab.plan.md) for the architecture, milestones, testing approach and deployment plan.

## Getting started

The starter app serves the ChessLab homepage and a Go health check. Use Node.js 24.24.0 (`.nvmrc`) and Go 1.27.5 (`go.mod`). With Go on your PATH and [nvm](https://github.com/nvm-sh/nvm) installed, run the following from the repository root.

```sh
nvm install
npm ci
npm run dev
```

Open [localhost:3000](http://localhost:3000) and follow **Check API health**. A working Go route returns `{"status":"ok"}` from [`GET /api/health`](http://localhost:3000/api/health). This checks the Next.js and Go integration without requiring a database or Stockfish.

### Checks and production build

```sh
npm run check:go
npm run check:web
npx playwright install chromium
npm run test:e2e
```

The Go check runs formatting, module, vet and race checks and requires 80% statement coverage. The web check runs Biome, TypeScript, the production build and the smoke test. Playwright checks the API and the homepage on desktop and mobile. Run `npm run build` before `npm run test:e2e` when running the browser tests independently.

The container check requires Docker and Docker Compose. Run `npm run test:image` to build and exercise the web image with the browser suite. The workflow also runs the deployment script's local simulation with `bash tests/deploy.sh`.

On pushes to `main`, the workflow publishes the tested image. Automated staging and production deployments are pending a deployment workflow and a configured host. The local deployment script is in `infra/deploy.sh`.

`npm test` uses Bash, curl and jq to start the production build on loopback port 3100, check the homepage and Go route, then stop the server. Set `PORT` to use a different port. Run `npm start` to serve the build yourself.

### Local PostgreSQL

Use `docker compose up -d --wait postgres` to start PostgreSQL 18. The default development connection is `postgresql://chesslab:chesslab@127.0.0.1:5432/chesslab`. Set `POSTGRES_PORT` to change the host port or `POSTGRES_PASSWORD` before the first start to choose a password. `docker compose down` stops the service and preserves the data volume.

### Repository layout

- `app/` holds Next.js pages and Go HTTP handlers. Shared React components live in `components/`.
- `internal/` reserves the Go packages for chess, PGN replay, engine analysis, jobs, reports and storage. The curated replay fixture is [testdata/game1.pgn](testdata/game1.pgn). Personal PGN exports at the repository root stay local.
- `cmd/worker/` and `migrations/` are reserved for the background worker and database schema. Directories containing only `.gitkeep` mark future work.
