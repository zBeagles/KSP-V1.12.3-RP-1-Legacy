# Mission scripts

All except LEM first wait for the booster to go (handoff table in `architecture.md`), then start at runmode 0.1. The avionics-equipped probes use 0.1 to move clear on RCS for 5 s. In most scripts the wait is outside the runmode blocks, so it also applies on a restart; in Apollo CSM it is the 0.1 block. Luna1-3 and Explorer1 `Stage` at 1.1 to activate the engine, which burn-time estimates need; Zeus1, ZeusGeo and ZeusMol do not, so the engine must already be active. "Node wait" means `ff_node_time(180)`: **the player must create or refine the node by hand**.

| Script | Libraries |
|---|---|
| Zeus | Util_Vessel, Util_Engine |
| Zeus1, Luna1, Luna2, Explorer1 | OrbRv, OrbMnvNode, Util_Vessel, Util_Engine |
| Luna3 | the same + Util_Orbit, Landing_vac |
| ZeusGeo, ZeusMol | OrbMnvs, OrbMnvNode, Util_Orbit, Util_Vessel, Util_Engine |
| Atlas1 | OrbRv, OrbMnvNode, Util_Launch, Util_Vessel, Util_Engine |
| Atlas2, Apollo CSM | the same + Docking |
| LEM | OrbMnvNode, Util_Vessel, Util_Orbit, Util_Engine, Util_Landing, Landing_vac |
| -F92, -Apollo LEM copy | none |

## Uncrewed

- **Zeus**: small upper stage on Bluebird. No GUI. Spin-stabilised; burns and stages on flameout.
- **Zeus1**: antennas, avionics off, node wait, burn.
- **Explorer1**: as Zeus1 with a separation. It ends after the burn at 3.1 because the line that moves on is commented out. To sun-point and spin, restart at 4.1.
- **Luna1**: antennas, separation, `ff_Hohmann(Moon)` printout, node wait, burn, sun-point and spin. **Luna2** is identical apart from the comment on line 1.
- **Luna3** (lander): as Luna1, then a second node wait and burn (6.1, 7.1), then landing: at 8.1, below 6000 m, three `ff_CAB` calls; at 9.1 a stage and three `ff_SuBurn` calls (to 750, 50 and 5 m).
- **ZeusGeo**: geostationary. Three planned burns, each followed by an alarm and `ff_Node_exec`: raise apoapsis to the GUI height [180,000 km] with zero inclination weight, then bring inclination to 0 and set periapsis to 35,793 km, then circularise. This is a supersynchronous transfer.
- **ZeusMol**: Molniya orbit, apoapsis [39,500 km], period [43,080 s]. Two automatic burns (raise apoapsis, then adjust the period at apoapsis); no node wait. Uses its own hill-climb copies rather than OrbMnvs, and assumes the search starts about 30 minutes after launch.
- **-F92**: Falcon 9 second stage. Waits for `F91`, then burns until periapsis passes 240 km.

## Crewed

Below 50 km they call `ff_CheckAbort` while waiting; `on abort` jumps to 10.1. Action groups: **AG2** drogue, **AG1** main, **AG3** landing.

| Script | AG2 | AG1 | AG3 |
|---|---|---|---|
| Atlas1 (Mercury), Atlas2 (Gemini) | below 7000 m | below 2500 m | below 5 m |
| Apollo CSM | below 20,000 m | below 3300 m | below 5 m |

- **Atlas1**: 0.1, 1.1, then straight to 10.1.
- **Atlas2**: goes from 1.1 to 10.1 by itself. Docking (2.1) and undocking (3.1) run only when typed in as the restart runmode. Needs a target vessel named `Hawk Mk3 - Zeus1-Target`, port tags `DockGem` (own) and `TarPort` (target).
- **Apollo CSM**: 2.1 docking is commented out. 3.1 is a node burn using parts tagged `AJ10-137`. 10.1 is re-entry; the file notes a return periapsis near 55 km.

The deorbit burn is not scripted in any of them.

## LEM

GUI: periapsis [15 km], restart location [0]. Runmode 0 does nothing, so pick one. Tags: `LEMD` descent, `LEMA` ascent.

| Runmode | Does |
|---|---|
| 0.1 | Landing site from a node placed above it (5 s to place it) |
| 0.2, 0.3 | Plan and fly the descent-orbit burn |
| 1.0 | Powered descent: four `ff_CAB` calls |
| 2.0 | Hand over to the player for a manual landing, then shut down |
| 3.0 | Automatic hover landing; does not work, see `known-issues.md` |
| 4.0 | Ascent. The CSM must be set as the target, in a 100 km orbit |
| 5.0 | Circularise |
| 6.0, 7.0 | Refine the node and burn; end |

It has its own hill-climb functions and its own three-argument `ff_FlightAzimuth(inc, V, dn)`.

`-Apollo LEM copy.ks` is an earlier self-contained version with different runmode numbers. Use `LEM.ks`.
