import { expect, test } from "@playwright/test";

test("build information is available from the API", async ({ request }) => {
  const response = await request.get("/api/build-info");
  expect(response.ok()).toBeTruthy();
  expect(response.headers()["cache-control"]).toContain("no-store");

  const build = await response.json();
  expect(build.commit).toEqual(expect.any(String));
  expect(build.commit.length).toBeGreaterThan(0);
  expect(build.sourceUrl).toBe("https://github.com/cam-codes/ChessLab");
  expect(build).toHaveProperty("tag");
  expect(build).toHaveProperty("latestTag");
});
