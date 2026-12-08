---
layout: base.njk
title: Klaku Notes
description: Sticky notes, as plain files.
---

Sticky notes, as plain files.

## Try it

<figure class="demo">
  <div class="desktop">
    <div class="desktop-panel" aria-hidden="true"><time id="demo-clock"></time></div>
    <div class="demo-frame">
      <iframe src="/notes/demo/" title="Klaku Notes demo" loading="lazy"></iframe>
      <img src="/notes/demo-poster.png" alt="Sticky notes and the list of notes, each in its colour, on a grey desktop" width="960" height="560">
    </div>
  </div>
  <figcaption>The app as it runs on Linux, with sample notes. What you type stays in this page, and is gone when you leave it.</figcaption>
</figure>

<script>
  // The panel's clock, as a desktop's: the time here, to the minute.
  const clock = document.getElementById("demo-clock");
  const tick = () => clock.textContent = new Date().toLocaleTimeString([], { hour: "numeric", minute: "2-digit" });
  tick();
  setInterval(tick, 10000);
</script>
