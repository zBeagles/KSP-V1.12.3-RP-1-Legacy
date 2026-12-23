# Suspected issues

Found by reading, at commit `84cf4fd`. **Nothing here has been run in kOS and nothing has been fixed.** Confirm in game before relying on an entry, and delete entries once fixed.

## Likely to affect a flight

| Where | Problem | Effect |
|---|---|---|
| `Missions/Apollo CSM.ks` runmode 0.1 (73-90) | Never sets runmode 1.1 | After the booster separates the script ends: no antennas, no later steps |
| `Missions/Apollo CSM.ks` 67-69 | `SaturnVAp11` missing from the booster tags | On that booster the CSM does not wait |
| `Missions/LEM.ks` 88, 133 | `positionAt(ship, nextnode:eta)` and `eta:periapsis` need `time:seconds +` | Landing site worked out for the wrong time |
| `Missions/LEM.ks` 3.0, `Landing_vac` `hf_LandingPIDControlLoop` | `sv_PIDThrott`, `sv_PIDNorth`, `sv_PIDEast`, `gl_GRAV`, `gl_surfaceElevation` never defined; `hf_fall()` called without its required argument; ship position read only once | Automatic hover landing stops with an error |
| `Util_Engine` `ff_stage_delta_v` | RealFuels detected only if the stage holds HTP; otherwise it looks for stock fuels and finds none | Delta-v near zero, so `hot` and `half` staging trigger at once. Archer Mk1's second hot stage (XASR-1, no HTP once the RD-100 stage is gone) looks exposed |
| same | No check for zero ignited engines | Divide by zero. Archer Mk1-Bio and Mk1-Film have one engine, so runmode 2.1 may stop the script before chutes |
| `Library/Docking.ks` 66 `ff_undock` | Uses `dockingPort`; the parameter is `undockingPort` | Undocking stops with an error |
| `Luna1`, `Luna2`, `Luna3` | `gv_pe` is entered as 50 (km) and passed to `ff_Hohmann`, which works in metres | Negligible offset in the printed estimate |

## Saturn guidance

- `SaturnIB.ks` `forth` needs `PEG_I > 1`, but `PEG_I` only reaches 1. The J-2/APS cutoff sequence never runs and the library's own cutoff is used.
- `SaturnV.ks` 450 `Set T1 to 38` and 514 `set peg_step to 1000` (also in SaturnIB) set globals, not the variables inside `ff_Orbit_Steer`. Probably no effect.

## Code that cannot run as written

- `Library/Launch_vac.ks`: syntax errors (for example `set twr to .....`). Fails if loaded.
- `Library/OrbRv.ks` `ff_CraftTransfer` chain: calls removed functions (`gf_set_runmode`, `ff_Seek_low`, `ff_freeze`).
- `Library/Landing_vac.ks` `hf_findNextPass`: calls `ff_optimize`, which is not in any library. Affects `ff_LandingPointSetup` and `ff_BestLand`. `ff_BestLand` also calls `hf_fall()` without its argument.
- `Library/Util_Orbit.ks` `ff_GetLNG`: calls `OrbLAN`; the function is `ff_OrbLAN`.
- `Library/Util_Vessel.ks` `ff_Science`: calls undefined `resetMod`.
- `Library/Util_Launch.ks` `ff_launchwindow`: `shiplon` and `offset` are local to inner blocks and lost.
- `Library/Landing_atm.ks`: work in progress.
- `Craft/Aethon Mk1.craft`: boots a script that does not exist.

## Minor

- `ff_MeanAnom` mixes degrees and radians; `ff_EccAnom` covers 0 to 180 degrees only. `ta_to_ma` in F91 does this correctly.
- `ff_Orbit_Ang_Mom` has `ApR - ApR` where `ApR - PeR` was meant.
- `hf_seek_low` and `hf_seek_verylow` with `fine` true do not restore the best node after the last search.
- `hf_gs_distance` feeds radians to trig functions that expect degrees, so it is only a rough flat approximation. `hf_geoDistance` is a straight line, meant for short distances.
- `ff_Abort` locks `PILOTMAINTHROTTLE`, which probably does nothing.

## Looks wrong but is right

- `ff_quadraticPlus` returns `(b - sqrt(..)) / 2a`; callers pass `b` negated.
