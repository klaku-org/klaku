// The fonts a web demo falls back on for emoji and symbols, put beside it,
// so the demo loads them from klaku.org and not from Google's servers
// (fonts.gstatic.com, Flutter's default). The demo's flutter_bootstrap.js
// points Flutter here, with fontFallbackBaseUrl: "fonts/".
//
//   node scripts/fallback-fonts.mjs src/keyboard/demo
//
// Noto's fonts are under the SIL Open Font License. Only the families a
// keyboard needs are fetched; any other script falls back to nothing.
import { mkdir, readFile, writeFile } from "node:fs/promises";
import { dirname, join } from "node:path";

const families = ["notocoloremoji", "notosanssymbols", "notosanssymbols2", "notosansmath"];
const demo = process.argv[2];
const js = await readFile(join(demo, "main.dart.js"), "utf8");
const paths = [...new Set(js.match(/"noto[a-z0-9]+\/v\d+\/[^"]+\.(?:woff2|ttf)"/g) ?? [])]
  .map((quoted) => quoted.slice(1, -1))
  .filter((path) => families.includes(path.split("/")[0]));
if (paths.length === 0) throw new Error(`No fallback fonts named in ${demo}/main.dart.js`);

for (const path of paths) {
  const response = await fetch(`https://fonts.gstatic.com/s/${path}`);
  if (!response.ok) throw new Error(`${path}: ${response.status}`);
  const file = join(demo, "fonts", path);
  await mkdir(dirname(file), { recursive: true });
  await writeFile(file, Buffer.from(await response.arrayBuffer()));
}
console.log(`${paths.length} fallback fonts in ${demo}/fonts`);
