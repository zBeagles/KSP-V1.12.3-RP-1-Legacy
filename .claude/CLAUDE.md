# KSP RP-1 kOS scripts

kOS (kerboscript, `.ks`) flight scripts and craft for KSP 1.12.3 with RP-1 / Realism Overhaul. There is no build and no test suite: scripts only run inside the game. Anything marked "from reading" in these notes has not been confirmed in flight.

## How a flight starts

1. A kOS part on the craft has a boot file (`boot/*.ks`) and a **name tag**.
2. The boot file runs `0:/<folder>/<name tag>.ks`. The name tag IS the script filename, so renaming a script breaks every craft tagged with the old name.
3. The script shows a GUI, loads libraries from `0:/Library/`, then falls through `if runMode = X.1 {...}` blocks.
4. On multi-stage craft the upper stage's script starts at the same time and waits until the booster's name tag disappears from the vessel.

`0:/` is the kOS archive (`Ships/Script`), which corresponds to the root of this repository.

## Where to look

Read the one file you need, not all of them.

| Question | File |
|---|---|
| Boot, linking, runmodes, handoff, shared globals, kOS conventions | `reference/architecture.md` |
| What a library does, its traps, and what it depends on | `reference/libraries.md` |
| Function signature, line number and callers | `reference/function-index.md` |
| Boosters and sounding rockets | `reference/launch-vehicles.md` |
| Upper stages, probes, crewed craft, LEM | `reference/missions.md` |
| Which craft file runs which script, part tags needed | `reference/craft.md` |
| Suspected bugs and dead code (none fixed yet) | `reference/known-issues.md` |

All paths are under `.claude/`.

## Rules when changing scripts

- Formatting: follow `.claude/skills/ks-format/formatting.md`. Pull requests are checked by `.github/workflows/ks-format.yml`.
- Check `known-issues.md` first. Some odd code is correct (`ff_quadraticPlus`), and some plausible code has never worked.
- Library functions are shared: check "Called by" in the function index before changing a signature or a default.
- Changing a booster's name tag or filename also means changing `boosterCPU` in each payload script that waits for it.
- Do not treat `Library/File Structure.txt` as current. It dates from an older script set; only its naming prefixes still hold.
- When a change makes a note here wrong, update the note in the same commit.

The reference was written from commit `84cf4fd` (26 Dec 2023).
