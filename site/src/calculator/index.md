---
layout: base.njk
title: Klaku Calculator
description: A calculator.
---

<figure class="demo demo-single">
  <div class="desktop">
    <div class="desktop-panel" aria-hidden="true"><time id="demo-clock"></time></div>
    <div class="demo-frame">
      <iframe class="demo-window" src="/calculator/demo/" title="Klaku Calculator demo" loading="lazy"></iframe>
    </div>
  </div>
  <figcaption>The app, running in this page. Your sums stay here, and are gone when you leave it.</figcaption>
</figure>

<script>
  // The panel's clock, as a desktop's: the time here, to the minute.
  const clock = document.getElementById("demo-clock");
  const tick = () => clock.textContent = new Date().toLocaleTimeString([], { hour: "numeric", minute: "2-digit" });
  tick();
  setInterval(tick, 10000);
</script>
