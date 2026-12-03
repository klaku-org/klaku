// The runtime keeps the offscreen engine alive and stores snapshots.
importScripts("remote_embedder/config.js", "remote_embedder/background.js");

// Page notes live in chrome.storage.local as two records each, so no two
// writers ever share one:
//
//   note:<id>  { url, x, y, width, height, created }  where it sits; the content script's
//   text:<id>  { text, color, modified }              what it says; the Flutter app's
//
// The app runs in the offscreen document, which has chrome.runtime and no
// chrome.storage, so its reads and writes come through here.

const placeKey = (id) => `note:${id}`;
const textKey = (id) => `text:${id}`;

const newId = () => {
  const t = new Date().toISOString().replace(/[-:]/g, "").replace("T", "-").slice(0, 15);
  return `${t}-${crypto.randomUUID().slice(0, 5)}`;
};

// A new note on the page [url], at document position [x], [y].
async function addNote(url, x, y) {
  const id = newId();
  await chrome.storage.local.set({ [placeKey(id)]: { url, x, y, width: 280, height: 280, created: Date.now() } });
  return id;
}

chrome.runtime.onMessage.addListener((msg, _sender, sendResponse) => {
  switch (msg?.type) {
    case "sticky:read":
      chrome.storage.local.get(textKey(msg.id)).then((r) => sendResponse(r[textKey(msg.id)] ?? null));
      return true;
    case "sticky:write":
      chrome.storage.local
        .set({ [textKey(msg.id)]: { text: msg.text, color: msg.color, modified: Date.now() } })
        .then(() => sendResponse({ ok: true }));
      return true;
    case "sticky:delete":
      chrome.storage.local.remove([placeKey(msg.id), textKey(msg.id)]).then(() => sendResponse({ ok: true }));
      return true;
    case "sticky:spawn": {
      // A new note beside an existing one, from that note's + button.
      chrome.storage.local.get(placeKey(msg.from)).then(async (r) => {
        const from = r[placeKey(msg.from)];
        sendResponse(from ? { id: await addNote(from.url, from.x + 24, from.y + 24) } : null);
      });
      return true;
    }
  }
});

// The toolbar button and the page's context menu ask the content script,
// which knows where the reader is looking.
async function askPageForNote(tab, at) {
  if (!tab?.id) return;
  try {
    await chrome.tabs.sendMessage(tab.id, { type: "sticky:add-here", at });
  } catch {
    // No content script: a chrome:// page, the web store, or a tab opened
    // before the extension was installed and not reloaded since.
  }
}

chrome.action.onClicked.addListener((tab) => askPageForNote(tab, null));

chrome.runtime.onInstalled.addListener(() => {
  chrome.contextMenus.create({ id: "sticky-add", title: "Add sticky note here", contexts: ["page", "selection", "image", "link"] });
});
chrome.contextMenus.onClicked.addListener((info, tab) => {
  if (info.menuItemId === "sticky-add") askPageForNote(tab, "pointer");
});
