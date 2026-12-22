# Todo

- **Every app's folders from one place.**
  - `stateHome` beside `configHome`: `$XDG_STATE_HOME`, or
    `~/.local/state`, for any app that remembers where its windows were,
    or what was open.
  - Windows decided once, here: the Calculator has a Windows runner.
    Settings belong in `%APPDATA%`, and state in `%LOCALAPPDATA%`, not in
    `C:\Users\…\.config`. Until Windows is supported, nothing falls back
    from `HOME` to `USERPROFILE`; when it is, resolve the two folders
    properly in `configHome` and `stateHome`.
