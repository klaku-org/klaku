// klaku.org: Markdown pages in src/, built to _site/.
export default function (eleventyConfig) {
  eleventyConfig.addPassthroughCopy("src/css");
  eleventyConfig.addPassthroughCopy("src/fonts");
  // Screenshots of the apps, taken from their web builds.
  eleventyConfig.addPassthroughCopy("src/img");
  // The web demos are Flutter builds, copied as they are; `npm run demo`
  // makes them.
  for (const app of ["calculator", "files", "keyboard", "design"]) {
    eleventyConfig.addPassthroughCopy(`src/${app}/demo`);
    eleventyConfig.ignores.add(`src/${app}/demo/**`);
  }
  // The API reference is dartdoc's, copied as it is; `npm run api` makes it.
  for (const pkg of ["klaku_app", "klaku_connect"]) {
    eleventyConfig.addPassthroughCopy(`src/api/${pkg}`);
    eleventyConfig.ignores.add(`src/api/${pkg}/**`);
  }
  // Copied for --serve too: the dev server will not serve what git ignores.
  eleventyConfig.setServerPassthroughCopyBehavior("copy");
  eleventyConfig.addPassthroughCopy("src/**/*.png");
  // For the copyright line; the year moves on with each build.
  eleventyConfig.addGlobalData("year", new Date().getFullYear());
}

export const config = {
  dir: { input: "src", output: "_site" },
};
