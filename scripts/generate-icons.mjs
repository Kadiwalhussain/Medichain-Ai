/**
 * Generate favicon / PWA PNGs from public/favicon.svg using sharp.
 */
import fs from "fs";
import path from "path";
import { fileURLToPath } from "url";
import sharp from "sharp";

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const root = path.join(__dirname, "..");
const svgPath = path.join(root, "public", "favicon.svg");
const svg = fs.readFileSync(svgPath);

const targets = [
  { name: "favicon-16x16.png", size: 16 },
  { name: "favicon-32x32.png", size: 32 },
  { name: "apple-touch-icon.png", size: 180 },
  { name: "android-chrome-192x192.png", size: 192 },
  { name: "android-chrome-512x512.png", size: 512 },
];

for (const t of targets) {
  await sharp(svg)
    .resize(t.size, t.size)
    .png()
    .toFile(path.join(root, "public", t.name));
  console.log("wrote", t.name);
}

// Multi-size ICO: use 32x32 PNG as favicon.ico (browsers accept PNG in .ico name often;
// also write a real multi-res via sharp png as favicon.ico fallback)
await sharp(svg).resize(32, 32).png().toFile(path.join(root, "public", "favicon.ico"));
console.log("wrote favicon.ico (png)");
