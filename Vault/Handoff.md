# Handoff: TROLL Ragdoll Tower
What's live + game-wide warnings only (under ~20 lines). Each topic's status: Vault/work/<topic>.md.

## Live
- LIVE = no game code. Brice published the blank baseplate place on 2026-10-12, before any code existed.

## Watch out
- Every pass / product / badge Id is 0 until Brice creates them (docs/LAUNCH_CHECKLIST.md): live buttons then say
  "coming soon"; Studio gives them free as tests. Never publish with test values other than 0 Ids.
- Saves (DataStore Players_v1) start with the first publish that has game code: no migration yet, schema v1.
