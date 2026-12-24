---
layout: page.njk
title: Agents
description: Let an AI agent use your Klaku apps, on your computer, when you allow it.
permalink: /agents/
---

An AI agent can use Klaku apps the way a screen reader does: it reads what
is on screen, and presses and types, without taking your pointer or
keyboard.

Off until you turn it on. The apps send nothing anywhere; see
[Privacy](/privacy/#agents).

## Turn it on

```
KLAKU_AGENT=1 klaku-calculator
```

## Connect your agent

Any agent that speaks MCP:

```json
{
  "mcpServers": {
    "klaku": { "command": "klaku-agent", "args": ["mcp"] }
  }
}
```
