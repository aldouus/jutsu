import { defineConfig } from "@hey-api/openapi-ts";

export default defineConfig({
  input: "./openapi.json",
  output: {
    path: "./lib/api/generated",
    format: "biome",
  },
  plugins: [
    "@hey-api/typescript",
    {
      name: "@hey-api/typescript",
      enums: "typescript",
    },
  ],
});
