# Todo

- **Every app's folders from one place.** `configHome` is shared, but
  Notes' `AppDirs` still resolves its own folders, and nothing about them is
  Notes' alone: it was only the first app to need them.
  - `stateHome` beside `configHome`: `$XDG_STATE_HOME`, or
    `~/.local/state`. Notes keeps its window layout there today; any app
    that remembers where its windows were, or what was open, needs it too.
  - Windows decided once, here. `AppDirs` falls back from `HOME` to
    `USERPROFILE`, which puts settings in `C:\Users\…\.config`, not where
    Windows keeps them (`%APPDATA%`, and `%LOCALAPPDATA%` for state).
    Notes and the Calculator both have Windows runners. Until Windows is
    supported, drop the fallback rather than half-handle it; when it is,
    resolve the two folders properly in `configHome` and `stateHome`.
  - Notes' `AppDirs` on top of them, keeping only what is Notes' own: the
    `klaku/notes` folder in each, moving files from where earlier versions
    kept them (`adoptOld`), and the folder for its single-instance socket.
