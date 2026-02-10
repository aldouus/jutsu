import * as fs from "node:fs";
import * as path from "node:path";

interface OpenAPIOperation {
  security?: Array<{ bearer?: string[] }>;
  operationId?: string;
}

interface OpenAPIPathItem {
  get?: OpenAPIOperation;
  post?: OpenAPIOperation;
  patch?: OpenAPIOperation;
  put?: OpenAPIOperation;
  delete?: OpenAPIOperation;
}

interface OpenAPISpec {
  paths: Record<string, OpenAPIPathItem>;
}

const HTTP_METHODS = ["get", "post", "patch", "put", "delete"] as const;

function extractAuthenticatedPaths(spec: OpenAPISpec): string[] {
  const authenticatedPaths: string[] = [];

  for (const [apiPath, pathItem] of Object.entries(spec.paths)) {
    for (const method of HTTP_METHODS) {
      const operation = pathItem[method];
      if (operation?.security?.some((s) => "bearer" in s)) {
        authenticatedPaths.push(apiPath);
        break;
      }
    }
  }

  return authenticatedPaths.sort();
}

function generateOutput(authenticatedApiPaths: string[]): string {
  return `// Auto-generated from openapi.json by scripts/generate-protected-routes.ts
// Do not edit manually - run 'pnpm generate:api' to regenerate

/**
 * API paths that require authentication (have security: [{"bearer": []}])
 * This is extracted from the backend's OpenAPI spec
 */
export const AUTHENTICATED_API_PATHS = [
${authenticatedApiPaths.map((p) => `  "${p}",`).join("\n")}
] as const;

/**
 * Frontend route prefixes that require authentication.
 * These are routes where an unauthenticated user should be redirected to login.
 *
 * The mapping is based on which pages make calls to authenticated API endpoints.
 * Update this list when adding new protected pages.
 */
export const PROTECTED_ROUTE_PREFIXES = [
  "/settings",
  "/new",
] as const;

/**
 * Check if a pathname requires authentication
 */
export function isProtectedRoute(pathname: string): boolean {
  return PROTECTED_ROUTE_PREFIXES.some((prefix) => pathname.startsWith(prefix));
}
`;
}

function main() {
  const specPath = path.join(process.cwd(), "openapi.json");
  const outputPath = path.join(
    process.cwd(),
    "lib",
    "auth",
    "protected-routes.ts",
  );

  if (!fs.existsSync(specPath)) {
    console.error(`Error: OpenAPI spec not found at ${specPath}`);
    process.exit(1);
  }

  const spec: OpenAPISpec = JSON.parse(fs.readFileSync(specPath, "utf-8"));
  const authenticatedPaths = extractAuthenticatedPaths(spec);

  const outputDir = path.dirname(outputPath);
  if (!fs.existsSync(outputDir)) {
    fs.mkdirSync(outputDir, { recursive: true });
  }

  fs.writeFileSync(outputPath, generateOutput(authenticatedPaths));

  console.log(`Generated ${outputPath}`);
  console.log(`Found ${authenticatedPaths.length} authenticated API paths`);
}

main();
