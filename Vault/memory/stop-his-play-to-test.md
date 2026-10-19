---
name: stop-his-play-to-test
description: If Studio is in a Play session when you need to test, you may stop or restart it yourself
metadata:
  type: feedback
  verified: 2026-10-13
---

When Studio is in a Play session you didn't start and you need it for a test, stop it (or restart it) and test.

**Why:** Brice, 2026-10-13: "if u ever see im in testing, ur welcome to stop or reset it for ur own testing, i often
will forget to stop testing." He kept apologizing for leaving Play running while work waited on it.

**How to apply:** check get_studio_state; if it's Play and you need Studio, start_stop_play false, then test as usual.
This overrides "a Play session you didn't start is his" for this game. Still don't touch the Blocky Wheels Studio.
