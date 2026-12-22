import { expect, test } from "@playwright/test";

const health = "/api/health";

test("GET returns a fresh JSON health result", async ({ request }) => {
  const response = await request.get(health);
  expect(response.status()).toBe(200);
  expect(response.headers()["content-type"]).toContain("application/json");
  expect(response.headers()["cache-control"]).toContain("no-store");
  expect(await response.json()).toEqual({ status: "ok" });
});

test("HEAD uses the Go handler headers and omits the body", async ({ request }) => {
  const response = await request.head(health);
  expect(response.status()).toBe(200);
  expect(response.headers()["content-type"]).toContain("application/json");
  expect(response.headers()["cache-control"]).toContain("no-store");
  expect(await response.text()).toBe("");
});

test("the generated Go route advertises read-only methods and rejects POST", async ({
  request,
}) => {
  const options = await request.fetch(health, { method: "OPTIONS" });
  expect(options.status()).toBe(204);
  expect(options.headers().allow).toBe("GET, HEAD, OPTIONS");

  const post = await request.post(health);
  expect(post.status()).toBe(405);
});
