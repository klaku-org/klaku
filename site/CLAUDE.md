# klaku.org

**klaku.org**, built with 11ty (Node comes with the flake). Pages
are markdown in `site/src`, set in `src/_includes/page.njk` (a title
and a column of words) inside `base.njk` (the header and footer); the
home page (`index.njk`) and the apps' list (`apps.njk`) are laid out
in HTML of their own. `src/img/` holds screenshots of the apps, light
and dark, at twice the size shown, which `npm run screenshots`
(`scripts/screenshots.mjs`) takes again from the apps' web builds,
pressing what it needs by name in their accessibility tree; run it when
how the apps look changes, and change its scenes when what they press
is renamed. From
`site`: `npm install` once, `npm start` to serve with reload, `npm run
build` into `_site/`. Links to the web client go to web.klaku.org in a
build, and to `klaku dev web`'s `localhost:8090` (or `KLAKU_WEB_PORT`)
while `npm start` serves; `KLAKU_WEB_URL` overrides both. `klaku dev
site` runs `npm start` and `klaku dev web` together, and Ctrl+C stops
both. Before a
build, `npm run demo` builds the apps' web demos into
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
- Keep copy short. Apps are named plainly ("Files", not "Klaku Files"),
  and the apps' list gives each one line. An app that explains itself,
  such as the calculator, gets only its demo. No feature lists unless
  asked.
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
- The site is for people, with a corner for developers: the header
  leads to the apps, getting Klaku, privacy and `/developers/`, which
  leads to the design system, agents, the API reference and the
  source. "Open in your browser" always goes to web.klaku.org. The
  owner's name appears only in the footer's copyright line.
