# klaku.org

**klaku.org**, built with 11ty (Node comes with the flake). Pages
are markdown in `site/src`, the layout `src/_includes/base.njk`. From
`site`: `npm install` once, `npm start` to serve with reload, `npm run
build` into `_site/`; `npm run demo` first builds the apps' web demos into
`src/<app>/demo/`, and `npm run api` the API reference into
`src/api/<package>/` (neither kept in git). Netlify builds both, from
`netlify.toml` at the root, with Flutter from `plugins/flutter`: the
flake's release, pinned in its `manifest.yml` too, so a Flutter update
changes both. web.klaku.org (`apps/desktop/netlify.toml`) builds with the
same plugin.

The site is written for people who use the apps, not for developers.
Klaku makes apps that are well designed, work on desktop and phone with
Linux first, and are open source, private, local-first and independent.

- Say what a person gets (plain files, no accounts, works with other
  apps), never how it is built: no frameworks, file formats, paths or
  implementation detail. That belongs in the READMEs.
- Keep copy short. Apps are listed by plain name ("Files", not "Klaku
  Files") with no description after. An app that explains itself, such as
  the calculator, gets only its demo. No feature lists unless asked.
- No roadmap ("next", "coming", "for now"), no rationale paragraphs, and
  no vendor names.
- The exception is `/api/`, the API reference for people writing apps:
  dartdoc's pages for `klaku_app` and `klaku_connect`, from their doc
  comments and `dartdoc_options.yaml`, which fails the build on a broken
  reference. `scripts/check-categories.mjs` fails the build on a
  declaration in `klaku_app`'s reference with no `{@category …}`; the
  categories, their order and what each holds
  (`packages/klaku_app/doc/categories/`) are in its options.
  `src/api/index.md` lists them; the footer on dartdoc's
  pages is `dartdoc/footer.html`. A package third-party apps import is
  added to `npm run api`, the passthrough in `eleventy.config.js`,
  `.gitignore` and that list.
- There is no top navigation. The owner's name appears only in the
  footer's copyright line.
