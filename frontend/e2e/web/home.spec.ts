import { expect, test } from "@playwright/test";

test("the homepage links to the live Go health endpoint", async ({ page }) => {
  const errors: Error[] = [];
  page.on("pageerror", (error) => errors.push(error));

  await page.goto("/");
  await expect(page).toHaveTitle("ChessLab");
  const main = page.getByRole("main");
  await expect(main.getByRole("heading", { name: "ChessLab", level: 1 })).toBeVisible();
  const link = main.getByRole("link", { name: "Check API health" });
  await expect(link).toBeInViewport();
  const overflow = await page.evaluate(
    () => document.documentElement.scrollWidth > window.innerWidth,
  );
  expect(overflow).toBe(false);

  const [response] = await Promise.all([
    page.waitForResponse("/api/health"),
    link.click(),
  ]);
  await expect(page).toHaveURL("/api/health");
  expect(await response.json()).toEqual({ status: "ok" });
  expect(errors).toEqual([]);
});

test("the footer shows build information and links to the source", async ({ page }) => {
  await page.goto("/");
  await expect(page.getByRole("link", { name: "Source code" })).toHaveAttribute(
    "href",
    "https://github.com/cam-codes/ChessLab",
  );
  await page.getByText("Build information").click();
  await expect(page.getByText("Commit", { exact: true })).toBeVisible();
  await expect(page.getByRole("link", { name: "Build info API" })).toHaveAttribute(
    "href",
    "/api/build-info",
  );
});
