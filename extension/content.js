// Puts this page's sticky notes on it, and moves them when they ask.
//
// Each note is an iframe of the extension's note.html, which shows the note's
// view of the one Flutter engine in the offscreen document. Flutter draws
// the whole note, handles included; when one is grabbed the frame reports the
// drag here as `remote-embedder:host-drag` messages and this script moves or
// resizes the frame. Where a note sits is this script's to store; what it
// says is the app's.
(() => {
  if (window.top !== window) return;

  const HOST_DRAG = "remote-embedder:host-drag";
  const MIN_SIZE = 160;
  const pageUrl = () => location.origin + location.pathname;
  const notes = new Map(); // id -> { frame, place, drag }
  let url = pageUrl();

  const newId = () => {
    const t = new Date().toISOString().replace(/[-:]/g, "").replace("T", "-").slice(0, 15);
    return `${t}-${crypto.randomUUID().slice(0, 5)}`;
  };

  function position(frame, place) {
    Object.assign(frame.style, {
      left: `${place.x}px`,
      top: `${place.y}px`,
      width: `${place.width}px`,
      height: `${place.height}px`,
    });
  }

  function mount(id, place) {
    const existing = notes.get(id);
    if (existing) {
      existing.place = place;
      if (!existing.drag) position(existing.frame, place);
      return;
    }
    const frame = document.createElement("iframe");
    frame.src = `${chrome.runtime.getURL("note.html")}#key=${encodeURIComponent(id)}`;
    frame.title = "Sticky note";
    // Positioned against the document, so a note stays beside what it was
    // stuck to as the page scrolls.
    Object.assign(frame.style, {
      position: "absolute",
      margin: "0",
      padding: "0",
      border: "0",
      zIndex: "2147483646",
      background: "transparent",
      colorScheme: "normal",
      boxShadow: "0 6px 18px rgba(0, 0, 0, 0.18)",
    });
    position(frame, place);
    document.documentElement.append(frame);
    notes.set(id, { frame, place, drag: null });
  }

  function unmount(id) {
    notes.get(id)?.frame.remove();
    notes.delete(id);
  }

  async function load() {
    const all = await chrome.storage.local.get(null);
    for (const [key, place] of Object.entries(all)) {
      if (key.startsWith("note:") && place.url === url) mount(key.slice(5), place);
    }
  }

  chrome.storage.onChanged.addListener((changes, area) => {
    if (area !== "local") return;
    for (const [key, { newValue }] of Object.entries(changes)) {
      if (!key.startsWith("note:")) continue;
      const id = key.slice(5);
      if (newValue?.url === url) mount(id, newValue);
      else unmount(id);
    }
  });

  const CURSORS = { n: "ns-resize", s: "ns-resize", e: "ew-resize", w: "ew-resize", ne: "nesw-resize", sw: "nesw-resize", nw: "nwse-resize", se: "nwse-resize" };

  // A note's frame hands over its pointer when a handle is grabbed, with a
  // "start" giving the edge and where on screen the drag began. The frame
  // cannot follow the pointer past its own edge, so this page does, with a
  // transparent sheet over everything else to keep the page from reacting.
  window.addEventListener("message", (e) => {
    if (e.data?.type !== HOST_DRAG) return;
    const entry = [...notes.entries()].find(([, n]) => n.frame.contentWindow === e.source);
    if (!entry) return;
    const [id, note] = entry;
    // Screen coordinates mean the same in the frame as here, while the frame
    // moves under the pointer.
    const at = { x: e.data.screenX, y: e.data.screenY };
    if (e.data.phase === "start") startDrag(id, note, e.data.edge, at);
    // Moves come from this page once the drag has begun (see startDrag); the
    // frame's own end is kept in case the release reached it first, and ends
    // the drag where it already is.
    else if (e.data.phase === "end") note.drag?.finish(null);
  });

  function startDrag(id, note, edge, from) {
    if (note.drag) return;
    const start = { ...note.place };
    const sheet = document.createElement("div");
    Object.assign(sheet.style, {
      position: "fixed",
      inset: "0",
      zIndex: "2147483645",
      cursor: edge ? CURSORS[edge] : "grabbing",
    });
    document.documentElement.append(sheet);
    // The frame lets the pointer through for the length of the drag, so every
    // event comes to this page. A frame that moves under the pointer reports
    // positions against where it has already moved to, which wobbles.
    note.frame.style.pointerEvents = "none";

    let next = start;
    const follow = (at) => {
      next = resized(start, edge, at.x - from.x, at.y - from.y);
      position(note.frame, next);
    };
    const finish = (at) => {
      if (at) follow(at);
      sheet.remove();
      note.frame.style.pointerEvents = "";
      note.drag = null;
      note.place = next;
      chrome.storage.local.set({ [`note:${id}`]: next });
    };
    // Whatever on this page the pointer lands on, the sheet or not: listen on
    // the window, ahead of the page's own handlers, for as long as the drag.
    const screenAt = (ev) => ({ x: ev.screenX, y: ev.screenY });
    const onMove = (ev) => follow(screenAt(ev));
    const onUp = (ev) => note.drag?.finish(screenAt(ev));
    const listening = [
      ["pointermove", onMove],
      ["pointerup", onUp],
      ["pointercancel", onUp],
    ];
    for (const [type, listener] of listening) window.addEventListener(type, listener, true);
    note.drag = {
      follow,
      finish: (at) => {
        for (const [type, listener] of listening) window.removeEventListener(type, listener, true);
        finish(at);
      },
    };
  }

  // Where a drag of [edge] by [dx], [dy] leaves a note that started at [start].
  function resized(start, edge, dx, dy) {
    const next = { ...start };
    if (edge == null) {
      next.x = start.x + dx;
      next.y = start.y + dy;
    } else {
      if (edge.includes("e")) next.width = Math.max(MIN_SIZE, start.width + dx);
      if (edge.includes("s")) next.height = Math.max(MIN_SIZE, start.height + dy);
      if (edge.includes("w")) {
        next.width = Math.max(MIN_SIZE, start.width - dx);
        next.x = start.x + start.width - next.width;
      }
      if (edge.includes("n")) {
        next.height = Math.max(MIN_SIZE, start.height - dy);
        next.y = start.y + start.height - next.height;
      }
    }
    next.x = Math.max(0, next.x);
    next.y = Math.max(0, next.y);
    return next;
  }

  // Where a note asked for "here" goes: under the pointer for the context
  // menu, and the top right of what is on screen for the toolbar button.
  let lastContextMenu = null;
  document.addEventListener("contextmenu", (e) => (lastContextMenu = { x: e.pageX, y: e.pageY }), true);

  chrome.runtime.onMessage.addListener((msg) => {
    if (msg?.type !== "sticky:add-here") return;
    const at =
      msg.at === "pointer" && lastContextMenu
        ? lastContextMenu
        : { x: scrollX + Math.max(16, innerWidth - 320), y: scrollY + 80 };
    chrome.storage.local.set({
      [`note:${newId()}`]: { url, x: at.x, y: at.y, width: 280, height: 280, created: Date.now() },
    });
  });

  // Single-page apps change the address without loading a page; each address
  // keeps its own notes.
  setInterval(() => {
    if (pageUrl() === url) return;
    url = pageUrl();
    for (const id of [...notes.keys()]) unmount(id);
    load();
  }, 1000);

  load();
})();
