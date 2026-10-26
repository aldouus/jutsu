#!/usr/bin/env bun

const browserURL = process.env.JUTSU_BROWSER_URL || "http://127.0.0.1:9317";

const args = process.argv.slice(2);
const op = args.shift();
if (!op) {
  console.error(
    "usage: bun scripts/browser.mjs <goto|click|fill|press|wait|text|url|screenshot|snapshot> [flags]",
  );
  process.exit(2);
}

const flags = {};
for (let i = 0; i < args.length; i += 1) {
  const key = args[i];
  if (!key.startsWith("--")) continue;
  const name = key.slice(2);
  const next = args[i + 1];
  if (!next || next.startsWith("--")) {
    flags[name] = true;
  } else {
    flags[name] = next;
    i += 1;
  }
}

const body = { op, ...flags };
if (op === "goto" && !body.path && args[0] && !args[0].startsWith("--")) {
  body.path = args[0];
}

const response = await fetch(`${browserURL}/cmd`, {
  method: "POST",
  headers: { "content-type": "application/json" },
  body: JSON.stringify(body),
});
const json = await response.json();
if (!json.ok) {
  console.error(json.error || "browser command failed");
  process.exit(1);
}
console.log(JSON.stringify(json, null, 2));
