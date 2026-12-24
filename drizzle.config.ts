import { mkdirSync } from "node:fs";
import { defineConfig } from "drizzle-kit";
mkdirSync("./storage/db", { recursive: true });
export default defineConfig({
  dialect: "postgresql",
  driver: "pglite",
  schema: "./src/db/schema.ts",
  dbCredentials: { url: "./storage/db" },
});
