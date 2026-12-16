// klaku.org: Markdown pages in src/, built to _site/.
export default function (eleventyConfig) {
  eleventyConfig.addPassthroughCopy("src/css");
  eleventyConfig.addPassthroughCopy("src/fonts");
  // The web demos are Flutter builds, copied as they are; `npm run demo`
  // makes them.
  for (const app of ["notes", "calculator", "files", "launcher", "keyboard", "design"]) {
    eleventyConfig.addPassthroughCopy(`src/${app}/demo`);
    eleventyConfig.ignores.add(`src/${app}/demo/**`);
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
