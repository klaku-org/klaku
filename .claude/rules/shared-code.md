# Shared code

Code is written once. Before writing a helper in an app, look in
`packages/` for one that already does the job. When a second app needs
something that lives in the first, move it into a shared package in the
same change, and make both apps use it. Never copy and paste between
apps: copies drift, and fixes land in only one of them.

Where shared code goes:

- What every app draws with: `klaku_ui`. A UI piece an app is missing is
  added there and the apps moved onto it, never built as a one-off in an
  app.
- I/O and platform glue every app needs, such as a settings or layout
  file, config folders, or asking the system for a permission:
  `klaku_app`.
- Test helpers every app runs, such as `testAppRules` or `agentNodes`:
  `klaku_ui/testing.dart` or `klaku_agent/testing.dart`.

What is specific to one app stays in that app: its own wording, its own
data, and its platform channels until a second app needs the same one.
