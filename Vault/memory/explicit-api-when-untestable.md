---
name: explicit-api-when-untestable
description: "when Studio can't show the result (player list, multi-player UI), use Roblox's most explicit switch, not the implicit default"
metadata:
  node_type: memory
  type: feedback
  originSessionId: 79f3c519-d17a-4e5e-9412-d88826c320d6
  modified: 2026-10-17T05:11:49.102Z
---

Brice, 2026-10-17: "why didnt u do this before" — the player list kept ranking by Trolls after I only reordered the
leaderstats; the documented IsPrimary BoolValue (which I had seen in Roblox's PlayerList code) fixed it, one publish
late.

**Why:** Studio solo can't show some things (the CoreGui player list ordering, anything needing several players), so
an implicit behavior (creation order) goes live untested and costs Brice a publish.
**How to apply:** when a result can only be seen live, pick the most explicit API Roblox documents for it (IsPrimary /
Priority, explicit properties over defaults), and tell Brice exactly what to check after publishing. See
[[noob-not-a-real-player]].
