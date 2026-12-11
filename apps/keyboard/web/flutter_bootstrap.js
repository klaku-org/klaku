{{flutter_js}}
{{flutter_build_config}}

_flutter.loader.load({
  config: {
    // Emoji and the symbols Hanken Grotesk lacks, from beside the demo
    // rather than from Google's servers; site/scripts/fallback-fonts.mjs
    // puts them there.
    fontFallbackBaseUrl: "fonts/",
  },
});
