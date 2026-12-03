// Shows the note named in this frame's address (`note.html#key=<id>`) at
// the frame's size, and follows the frame when the page resizes it.
const key = new URLSearchParams(location.hash.slice(1)).get("key");
const view = document.createElement("remote-flutter-view");
view.setAttribute("view", "note");
view.setAttribute("key", key);
view.setAttribute("width", String(innerWidth));
view.setAttribute("height", String(innerHeight));
document.body.append(view);

addEventListener("resize", () => {
  view.setAttribute("width", String(innerWidth));
  view.setAttribute("height", String(innerHeight));
});
