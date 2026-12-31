# Architecture

## Boot files

| Boot file | Runs |
|---|---|
| `SoundingBoot.ks` | `0:/Sounding_Rockets/<tag>.ks` |
| `BoosterBoot.ks` | `0:/Boosters/<tag>.ks` |
| `MissionBoot.ks` | `0:/Missions/<tag>.ks` |
| `MissionBootStored.ks` | copies `0:/Missions/<tag>.ks` to `1:/` if there is a KSC connection, then runs the local copy |

`<tag>` is `CORE:Part:Tag`. Each boot file waits for the vessel to unpack first.

`MissionBootStored` copies only the mission file. The mission still loads its libraries from `0:/Library/`, so it needs a connection for those. No craft in the repo uses this boot file.

## Script layout

Nearly every script follows this order:

1. Open and size the terminal.
2. Show a GUI. `Confirm` calls `Continue`, which copies the text fields into globals and ends the wait.
3. Set `Global gv_ext is ".ks"` and load libraries with a `FOR file IN LIST(...) { RUNONCEPATH("0:/Library/" + file). }` loop.
4. Run the `runMode` blocks in order. Each block sets the next runmode, so execution falls through.

Exceptions: the `F91*` files, `SaturnVAp11.ks`, `-F92.ks` and `-Apollo LEM copy.ks` load no libraries and carry their own copies of functions. A library fix does not reach them.

**Libraries do not load other libraries.** The calling script must list everything needed; see the dependency table in `libraries.md`.

## Runmodes

- Numbered `0.1, 1.1, 2.1, ...` in most scripts; `0, 0.1, 1, 1.1` in Saturns; `0` to `7` in F91; `0.1` to `7.0` in LEM.
- Nothing is saved. After a reboot or reload, resume by typing the runmode into the GUI ("Runmode" or "Restart Location"). Scripts with no such field (sounding rockets, Bluebird, Hawk, Hawk3, Zeus) always start from the beginning.
- `10.1` is the final or abort runmode (chutes) in the crewed scripts.

## Handoff between processors

Every booster calls `ff_announceBooster()` (Util_Vessel) at start-up, which sends `lexicon("booster", tag)` to the other processors. `SaturnVAp11` loads no libraries and has the same lines inline. `LunaReturnDescent` also announces, because `LunaReturn` waits for it.

Payload scripts call `ff_waitForSep(list(boosterCPU, ...))`. It returns once no announced or listed tag is aboard. On the pad with other processors aboard it also waits until something has been announced or a listed tag is present. Manual staging is detected the same way. Tag comparison is exact apart from case.

The listed tags are a safety net for the case where no message arrives:

| Payload script | Waits for tag |
|---|---|
| Zeus | `Bluebird` |
| Atlas1, Atlas2, Luna1, Luna2, Luna3 | `Hawk` |
| Explorer1 | `Hawk`, `SaturnIB` |
| Zeus1, ZeusGeo, ZeusMol | `Hawk3` |
| Apollo CSM | `Hawk`, `SaturnIB`, `SaturnV` |
| -F92 | `F91` |
| -Apollo LEM copy | `Atlas3` (no such script) |
| LEM | none; started by hand from a runmode |

A new booster script must call `ff_announceBooster()`; payload lists then need no change. Not yet run in KSP (from reading).

## Flow by vehicle

```
Sounding:  SoundingBoot -> Sprint | Archer | Hammer | Javelin
Small:     BoosterBoot -> Bluebird ----> MissionBoot -> Zeus
Medium:    BoosterBoot -> Hawk --------> Atlas1 | Atlas2 | Luna1-3 | Explorer1 | Apollo CSM
           BoosterBoot -> Hawk3 -------> Zeus1 | ZeusGeo | ZeusMol
Saturn:    BoosterBoot -> SaturnIB ----> Explorer1 | Apollo CSM
           BoosterBoot -> SaturnV -----> Apollo CSM (+ LEM started by hand)
           BoosterBoot -> SaturnVAp11 -> no payload script waits for this tag
Falcon:    BoosterBoot -> F91 ---------> -F92 (boot file not recorded; no craft in the repo)
```

## Naming prefixes

`ff_` library function for outside use, `hf_` helper, `gf_` old global function (mostly gone), `gl_` global lock or value, `gv_` global variable, `sv_` ship variable. SaturnVAp11 uses plain `f_`.

## Globals passed between files

| Global | Set by | Used by |
|---|---|---|
| `gv_ext` | every script | library load loop |
| `RSS_partlist`, `partlist` | `ff_partslist(tag)` | `ff_stage_delta_v` default argument, so also `ff_Node_exec` and hot staging |
| `engList` | `LIST ENGINES IN engList` in `ff_preLaunch` and elsewhere | SaturnV/SaturnIB callbacks (inferred to rely on it) |
| `SteerLex` | `ff_Orbit_Steer` | Saturn callbacks read and set its flags |
| `PEG_I`, `pegbasetime`, `HSL`, `tgt_pex`, `s_vx_offset` | Saturn scripts | their own callbacks |
| `gl_TargetLatLng`, `gl_shipLatLng` | LEM | `Landing_vac` hover code |

## Kerboscript points that matter here

- Identifiers and string comparison ignore case (`runmode` = `runMode`).
- `SET` on an unknown name creates a global. A misspelt variable fails silently.
- A library function's parameters are local. Setting a global of the same name from a callback does not change them; use `SteerLex`.
- Trigonometry is in degrees.
- `ship:mass` is in tonnes and thrust in kN; several functions convert to kg and N.
- RealFuels engines need ullage and have few ignitions, hence RCS forward thrust before each burn.
- Missions switch avionics off to save power. Steering and RCS need `ff_avionics_on()` first.

## Mods the scripts call

RemoteTech (`ff_COMMS`), Kerbal Alarm Clock (`ff_Alarm`), procedural avionics (`ff_Avionics_*`), RealChute (`ff_R_chutes`), EMRController (SaturnV mixture ratio), RealFuels.

## History

- `KSP-Script` (2018): origin of the libraries and of `File Structure.txt`. It had saved runmodes and a separate hill-climb file, which explains leftover calls such as `gf_set_runmode`.
- `KSP-V1.10.1-RP-1` (to Aug 2022): same layout as this repo's first commit.
- This repo: Dec 2023 added Hawk3, the F91 v1.0 to v1.2 snapshots, `ff_OrbLAN` and `ff_GetLNG`, and refreshed the craft.
