// Assemble the static Pages artifact.
//
// Tailwind writes dist/assets/app.css before this runs. Everything else is a
// copy, so the uploaded artifact contains no source maps, no node_modules and
// nothing that is not meant to be public.
import { cp, mkdir, readdir } from "node:fs/promises";
import { existsSync } from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const root = path.dirname(fileURLToPath(import.meta.url));
const dist = path.join(root, "dist");

await mkdir(path.join(dist, "assets"), { recursive: true });

const files = ["index.html", "404.html", "robots.txt", "sitemap.xml", "site.webmanifest", ".nojekyll"];
for (const file of files) {
  const source = path.join(root, file);
  if (existsSync(source)) {
    await cp(source, path.join(dist, file));
  }
}

const staticDirs = ["assets"];
for (const dir of staticDirs) {
  const source = path.join(root, dir);
  if (existsSync(source)) {
    await cp(source, path.join(dist, dir), { recursive: true });
  }
}

const entries = await readdir(dist, { withFileTypes: true });
console.log(
  "built dist/ ->",
  entries.map((entry) => entry.name).join(", ")
);
