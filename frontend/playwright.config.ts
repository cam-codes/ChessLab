import { defineConfig, devices } from "@playwright/test";

const target = process.env.PLAYWRIGHT_BASE_URL;
const baseURL = new URL(target ?? "http://127.0.0.1:3200").origin;
const local = process.env.E2E_ENV === "local";

export default defineConfig({
  forbidOnly: true,
  use: {
    baseURL,
    trace: "retain-on-failure",
    screenshot: "only-on-failure",
  },
  webServer: target
    ? undefined
    : {
        command: local
          ? "npm run dev -- --hostname 127.0.0.1 --port 3200"
          : "npm start -- --hostname 127.0.0.1 --port 3200",
        url: baseURL,
        reuseExistingServer: false,
      },
  projects: [
    { name: "api", testDir: "e2e/api" },
    { name: "desktop", testDir: "e2e/web", use: devices["Desktop Chrome"] },
    { name: "mobile", testDir: "e2e/web", use: devices["Pixel 7"] },
  ],
});
