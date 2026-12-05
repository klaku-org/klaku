// klaku.org: Markdown pages in src/, built to _site/.
export default function (eleventyConfig) {
  eleventyConfig.addPassthroughCopy("src/css");
  eleventyConfig.addPassthroughCopy("src/fonts");
  // For the copyright line; the year moves on with each build.
  eleventyConfig.addGlobalData("year", new Date().getFullYear());
}

export const config = {
  dir: { input: "src", output: "_site" },
};
