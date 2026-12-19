# klaku.org

**klaku.org**, built with 11ty (Node comes with the flake). Pages
are markdown in `site/src`, the layout `src/_includes/base.njk`. From
`site`: `npm install` once, `npm start` to serve with reload, `npm run
build` into `_site/`; `npm run demo` first builds the apps' web demos into
`src/<app>/demo/` (not kept in git). Netlify builds both, from
`netlify.toml` at the root, with Flutter from `plugins/flutter`: the
flake's release, pinned there too, so a Flutter update changes both.

The site is written for people who use the apps, not for developers.
Klaku makes apps that are well designed, work on desktop and phone with
Linux first, and are open source, private, local-first and independent.

- Say what a person gets (plain files, no accounts, works with other
  apps), never how it is built: no frameworks, file formats, paths or
  implementation detail. That belongs in the READMEs.
- Keep copy short. Apps are listed by plain name ("Notes", not "Klaku
  Notes") with no description after. An app that explains itself, such as
  the calculator, gets only its demo. No feature lists unless asked.
- No roadmap ("next", "coming", "for now"), no rationale paragraphs, and
  no vendor names.
- There is no top navigation. The owner's name appears only in the
  footer's copyright line.
