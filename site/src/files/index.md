---
layout: base.njk
title: Klaku Files
description: Your files, as tiles or a list. Your desktop is a folder.
---

Your files, as tiles or a list. Your desktop is a folder.

## Try it

<figure class="demo">
  <div class="desktop">
    <div class="desktop-panel" aria-hidden="true"><time id="demo-clock"></time></div>
    <div class="demo-frame">
      <iframe src="/files/demo/" title="Klaku Files demo" loading="lazy"></iframe>
      <img src="/files/demo-poster.png" alt="A folder of notes and a PDF, listed by name, kind and date, with places down the side" width="960" height="560">
    </div>
  </div>
</figure>

<script>
  // The panel's clock, as a desktop's: the time here, to the minute.
  const clock = document.getElementById("demo-clock");
  const tick = () => clock.textContent = new Date().toLocaleTimeString([], { hour: "numeric", minute: "2-digit" });
  tick();
  setInterval(tick, 10000);
</script>
