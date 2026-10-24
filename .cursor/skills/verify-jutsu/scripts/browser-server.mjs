import { createServer } from "node:http";
import { mkdir } from "node:fs/promises";
import { chromium } from "playwright";

const host = "127.0.0.1";
const port = Number(process.env.JUTSU_BROWSER_PORT || 9317);
const baseURL = process.env.JUTSU_WEB_URL || "http://127.0.0.1:3000";
const userDataDir =
  process.env.JUTSU_BROWSER_PROFILE || "/tmp/jutsu-verify/run/browser-profile";

await mkdir(userDataDir, { recursive: true });

const context = await chromium.launchPersistentContext(userDataDir, {
  headless: true,
  viewport: { width: 1280, height: 800 },
  locale: "en-US",
});
const page = context.pages()[0] || (await context.newPage());

const locatorFor = (body) => {
  if (body.role && body.name) {
    return page.getByRole(body.role, { name: body.name, exact: body.exact !== false });
  }
  if (body.label) {
    return page.getByLabel(body.label, { exact: body.exact !== false });
  }
  if (body.placeholder) {
    return page.getByPlaceholder(body.placeholder, { exact: body.exact !== false });
  }
  if (body.text) {
    return page.getByText(body.text, { exact: body.exact !== false });
  }
  if (body.testId) {
    return page.getByTestId(body.testId);
  }
  throw new Error("need role+name, label, placeholder, text, or testId");
};

const handle = async (body) => {
  switch (body.op) {
    case "goto": {
      const url = body.path.startsWith("http") ? body.path : `${baseURL}${body.path}`;
      const response = await page.goto(url, { waitUntil: "domcontentloaded" });
      return { url: page.url(), status: response?.status() ?? null };
    }
    case "click": {
      await locatorFor(body).first().click();
      return { url: page.url() };
    }
    case "fill": {
      await locatorFor(body).first().fill(body.value ?? "");
      return { url: page.url() };
    }
    case "press": {
      await page.keyboard.press(body.key);
      return { url: page.url() };
    }
    case "wait": {
      if (body.url) {
        await page.waitForURL(body.url, { timeout: body.timeout ?? 15000 });
      } else if (body.text) {
        await page.getByText(body.text, { exact: body.exact !== false }).first().waitFor({
          timeout: body.timeout ?? 15000,
        });
      } else if (body.role && body.name) {
        await locatorFor(body).first().waitFor({ timeout: body.timeout ?? 15000 });
      } else {
        await page.waitForTimeout(body.ms ?? 500);
      }
      return { url: page.url() };
    }
    case "text": {
      const text = await page.locator("body").innerText();
      return { url: page.url(), text };
    }
    case "url":
      return { url: page.url() };
    case "screenshot": {
      await mkdir(body.path.replace(/\/[^/]+$/, ""), { recursive: true });
      await page.screenshot({ path: body.path, fullPage: Boolean(body.fullPage) });
      return { url: page.url(), path: body.path };
    }
    case "snapshot": {
      const { writeFile } = await import("node:fs/promises");
      await mkdir(body.path.replace(/\/[^/]+$/, ""), { recursive: true });
      const snapshot = await page.locator("body").ariaSnapshot();
      await writeFile(body.path, `${page.url()}\n${snapshot}\n`);
      return { url: page.url(), path: body.path };
    }
    default:
      throw new Error(`unknown op ${body.op}`);
  }
};

const server = createServer(async (req, res) => {
  if (req.url === "/health") {
    res.writeHead(200, { "content-type": "application/json" });
    res.end(JSON.stringify({ ok: true, url: page.url(), baseURL }));
    return;
  }
  if (req.method !== "POST" || req.url !== "/cmd") {
    res.writeHead(404);
    res.end();
    return;
  }
  const chunks = [];
  for await (const chunk of req) chunks.push(chunk);
  try {
    const body = JSON.parse(Buffer.concat(chunks).toString("utf8") || "{}");
    const result = await handle(body);
    res.writeHead(200, { "content-type": "application/json" });
    res.end(JSON.stringify({ ok: true, ...result }));
  } catch (error) {
    res.writeHead(400, { "content-type": "application/json" });
    res.end(JSON.stringify({ ok: false, error: String(error.message || error) }));
  }
});

server.listen(port, host, () => {
  console.log(`browser harness on http://${host}:${port}`);
});
