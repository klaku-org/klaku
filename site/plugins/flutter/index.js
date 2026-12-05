// Flutter for the build, which Netlify's image does not have: the pinned
// release, checked against its published checksum, kept in the build cache
// so it is downloaded once and not on every deploy.
import { createHash } from "node:crypto";
import { createReadStream, existsSync } from "node:fs";
import { rename, rm } from "node:fs/promises";
import { homedir, tmpdir } from "node:os";
import { join } from "node:path";

const sdk = ({ version }) => join(homedir(), `flutter-${version}`);

export const onPreBuild = async ({ inputs, utils }) => {
  const dir = sdk(inputs);
  await utils.cache.restore(dir);
  if (!existsSync(join(dir, "bin", "flutter"))) {
    const archive = join(tmpdir(), `flutter_linux_${inputs.version}-stable.tar.xz`);
    const url = `https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_${inputs.version}-stable.tar.xz`;
    await utils.run("curl", ["-fsSL", "--retry", "3", "-o", archive, url]);
    const sum = await sha256(archive);
    if (sum !== inputs.sha256) {
      return utils.build.failBuild(`Flutter ${inputs.version}: checksum ${sum}, expected ${inputs.sha256}`);
    }
    const unpacked = join(tmpdir(), `flutter-${inputs.version}-unpacked`);
    await rm(unpacked, { recursive: true, force: true });
    await utils.run("mkdir", ["-p", unpacked]);
    await utils.run("tar", ["-xJf", archive, "-C", unpacked]);
    await rename(join(unpacked, "flutter"), dir);
    await rm(archive, { force: true });
  }
  // Seen by the build command, which runs after this.
  process.env.PATH = `${join(dir, "bin")}:${process.env.PATH}`;
  await utils.run("flutter", ["--disable-analytics"]);
  await utils.run("flutter", ["--version"]);
};

// After the build, so what it fetched (the web engine, the packages) is
// kept too.
export const onPostBuild = async ({ inputs, utils }) => {
  await utils.cache.save(sdk(inputs));
};

const sha256 = (path) =>
  new Promise((resolve, reject) => {
    const hash = createHash("sha256");
    createReadStream(path)
      .on("data", (chunk) => hash.update(chunk))
      .on("end", () => resolve(hash.digest("hex")))
      .on("error", reject);
  });
