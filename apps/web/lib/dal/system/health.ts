import "server-only";
import { query } from "@/lib/api/runner";

export function getHealthCheck() {
  return query((client) => client.GET("/health"));
}

export function getHealthPing() {
  return query((client) => client.GET("/health/ping"));
}
