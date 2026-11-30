import { Files } from "files-sdk";
import { neon } from "files-sdk/neon";
import { env } from "@/lib/env";

// Reading the parsed env makes a missing credential fail here, with a clear
// error, before the S3 client sends a request.
void env.storage;

export const files = new Files({
  adapter: neon({
    bucket: "assets",
    endpoint: env.storage.endpoint,
    region: env.storage.region,
    accessKeyId: env.storage.accessKeyId,
    secretAccessKey: env.storage.secretAccessKey,
  }),
});
