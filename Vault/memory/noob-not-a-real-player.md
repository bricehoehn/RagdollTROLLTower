---
name: noob-not-a-real-player
description: "the Studio test noob doesn't behave like a real player; test ragdoll/physics on your own character, with lag, and name what only a live test shows"
metadata:
  node_type: memory
  type: feedback
  originSessionId: 79f3c519-d17a-4e5e-9412-d88826c320d6
  modified: 2026-10-16T04:58:51.892Z
  verified: 2026-12-06
---

Brice, 2026-10-15: "i think the testing you do with the noob isnt accurate testing ... that humanoid doesnt act the
same way a real player would". He's right: the server simulates the noob, a real player's body is simulated by their
own game and reaches others over a real network (his live clip showed a lying player shaking far more than any Studio
test).

**Why:** Studio solo has no real network delay and the noob skips the player paths (hand-back, client ownership).
**How to apply:** test ragdoll, throw and grab feel on your own character (DevSwatMe = "Noob" knocks you), turn on
`settings().Network.IncomingReplicationLag = 0.2` for live-like delay (back to 0 after), and in the report say what
still needs a live or 2-player check. See [[stop-his-play-to-test]].
