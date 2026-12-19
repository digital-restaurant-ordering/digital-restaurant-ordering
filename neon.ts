import { defineConfig } from "@neon/config/v1";

// Seeded by `neon config init --from-branch` from production.
// The AI Gateway is not readable from a branch (always available, credential-gated), so add
// `aiGateway: true` if the policy should declare it.
export default defineConfig({
  preview: {
    realtime: true,
  },
  auth: true,
  dataApi: true,
  buckets: {
    "restaurant-private": { access: "private" },
    "restaurant-public": { access: "public_read" },
    uploads: { access: "private" },
  },
  // production has 1 deployed function.
  // Declaring one needs the local source path, which the branch does not know:
  // functions: {
  //   hello: { name: "Hello World", source: "./hello.ts" },
  // },
});
