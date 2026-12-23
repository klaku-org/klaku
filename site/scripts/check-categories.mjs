// Fails when a library's top-level declaration in a built API reference has
// no category, so the reference's sidebar keeps every name in a group. Each
// declaration names its category in its doc comment, `{@category Theme}`,
// from those listed in the package's dartdoc_options.yaml.
//
//   node scripts/check-categories.mjs src/api/klaku_app klaku_app
import { readFile } from "node:fs/promises";
import { join } from "node:path";

const [api, library] = process.argv.slice(2);
const read = async (file) => JSON.parse(await readFile(join(api, file), "utf8"));
// In dartdoc's index, an element enclosed by kind 9 is enclosed by a library.
const all = (await read("index.json")).filter((e) => e.enclosedBy?.name === library && e.enclosedBy.kind === 9);
const categorized = new Set((await read("categories.json")).map((e) => e.qualifiedName));
const missing = all.filter((e) => !categorized.has(e.qualifiedName)).map((e) => e.name);
if (missing.length > 0) {
  console.error(`${library}: no {@category} on ${[...new Set(missing)].sort().join(", ")}`);
  process.exit(1);
}
