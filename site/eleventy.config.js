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
  // Where the site sends people to try Klaku: web.klaku.org, or, while
  // `npm start` serves the site, the web client `klaku dev web` serves.
  // KLAKU_WEB_URL overrides either.
  const serving = process.env.ELEVENTY_RUN_MODE === "serve";
  eleventyConfig.addGlobalData(
    "web",
    process.env.KLAKU_WEB_URL ??
      (serving ? `http://localhost:${process.env.KLAKU_WEB_PORT ?? 8090}` : "https://web.klaku.org"),
  );
}

export const config = {
  dir: { input: "src", output: "_site" },
};
