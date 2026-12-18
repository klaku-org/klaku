# klaku.org

**klaku.org**, built with 11ty (Node comes with the flake). Pages
are markdown in `site/src`, the layout `src/_includes/base.njk`. From
`site`: `npm install` once, `npm start` to serve with reload, `npm run
build` into `_site/`; `npm run demo` first builds the apps' web demos into
`src/<app>/demo/` (not kept in git). Netlify builds both, from
`netlify.toml` at the root, with Flutter from `plugins/flutter`: the
flake's release, pinned there too, so a Flutter update changes both.
