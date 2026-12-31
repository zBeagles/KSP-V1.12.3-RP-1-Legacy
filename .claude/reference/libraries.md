# Libraries

Signatures and callers are in `function-index.md`. This file covers behaviour and traps.

## What each needs loaded alongside it

| Library | Needs | State |
|---|---|---|
| Launch_atm | Util_Vessel, Util_Engine | in use |
| Util_Vessel | nothing | in use |
| Util_Engine | nothing, but call `ff_partslist()` (Util_Vessel) before delta-v functions | in use |
| Util_Orbit | nothing | in use |
| Util_Launch | nothing | abort functions in use |
| OrbMnvNode | Util_Engine, and `ff_partslist()` called | in use |
| OrbMnvs | Util_Orbit, Util_Vessel | in use |
| OrbRv | Util_Vessel; rendezvous part also OrbMnvs, OrbMnvNode | only `ff_Hohmann` works |
| Docking | nothing | used by Atlas2 |
| Landing_vac | Util_Orbit, Util_Vessel, Util_Engine | `ff_CAB`, `ff_SuBurn`, `ff_ESTProfileLand` in use |
| Util_Landing | Util_Orbit | loaded by LEM, but Landing_vac loads after it and redefines the shared helpers |
| Landing_atm, Flight, Launch_vac | - | not loaded by any script |
| Untested/ | - | empty files and a stub |

## Launch_atm

Usual sequence: `ff_preLaunch` -> `ff_liftoff` -> `ff_liftoffclimb` -> `ff_GravityTurnAoA` -> `ff_CoastT` or `ff_Orbit_Steer`.

- `ff_liftoff(thrustMargin, MaxStartTime)`: stages the engines, checks thrust, then stages the clamps. On failure it shuts the processor down.
- `ff_liftoffclimb`: climbs vertically past the clearance height and until Q > 0.015, pitches over, holds 10 s.
- `ff_GravityTurnAoA`: follows surface prograde until `ff_FLAMEOUT` returns true. Its last four parameters are passed straight to `ff_FLAMEOUT`.
- `ff_CoastT` / `ff_CoastH`: throttle zero, hold prograde, drop fairings when thin enough, until a time to apoapsis or an apoapsis height.

### ff_Orbit_Steer (PEG insertion, up to three stages)

- Stages are numbered from the END. A one-stage burn uses the **stage 3** arguments, two stages use 2 and 3. Unused stages get T = 0 and 1 for the rest.
- `tgt_pe` and `tgt_ap` are metres above the surface. `HSL` is the seconds left when terminal guidance takes over.
- Per stage it takes estimated burn time, mass flow (kg/s), start mass (kg), exhaust velocity (m/s) and tau (s). Poor estimates stop it converging.
- Callbacks: `Funct1` once before the loop, `Funct2` at the loop start, `Funct3` before the thrust check, `Funct4` before cutoff.
- If available thrust falls below 5 kN it stages twice and moves on a stage. A callback that shuts engines down must allow for this.
- `SteerLex` flags: `T1_lock`, `T2_lock` (stage finished), `tau_lock` (freeze estimates), `chiTilde` (stop using A and B near cutoff), `loop_break` (exit), `fairlock`. `T3` is output only.
- Pitch is limited to 45 degrees either way.

## Util_Engine

`ff_FLAMEOUT(Ullage, stagewait, ResFrac, Stage_offset)` returns true once it has acted. **The meaning of `stagewait` changes with the mode:**

| Mode | Trigger | Action | `stagewait` |
|---|---|---|---|
| `RCS` | all engines in the stage are out | stage, RCS ullage, stage | seconds between stagings |
| `boost` | that many engines are out | stage, thrust limits to 100% | **number of boosters** |
| `boostkeep` | any engine out | none, reports only | unused |
| `hot` | burn time left < `stagewait` | stage, wait, stage | **seconds of burn left** |
| `half` | burn time left < `stagewait` | stage once | **seconds of burn left** |
| `fuel` | lowest resource fraction < `ResFrac` | stage, wait, stage | seconds between stagings |
| `fuelnostage` | same as `fuel` | none, reports only | unused |

- An engine counts as in the stage if `eng:STAGE + Stage_offset >= STAGE:NUMBER`.
- `ff_stage_delta_v` uses the tanks in `RSS_partlist`. It treats the vessel as RealFuels only if the current stage holds HTP; see `known-issues.md`.
- `ff_burn_time`, `ff_Vel_Exhaust` and `ff_mdot` count only ignited engines. `ff_burn_time` returns 1 when there are none, which is why missions activate the engine before planning a burn.
- `ff_RCS` is unused and looks broken.

## Util_Vessel

- `ff_announceBooster()` / `ff_waitForSep(boosters, whileWaiting)`: the booster/payload handoff; see `architecture.md`.
- `ff_partslist(tag)`: collects parts whose name tag equals `tag`. The default `""` means **all untagged parts**, so tagging a tank removes it from the default delta-v figure.
- `ff_Avionics_on/off`: acts on the first part with the same part name as the core, which may not be the core itself if the craft has two alike.
- `ff_COMMS`: activates RemoteTech antennas and extends deployable ones. Does nothing if dynamic pressure is still above the limit at the moment of the call; it does not wait.
- `ff_Alarm(time, offset 180)`: Kerbal Alarm Clock alarm, by default 3 minutes early.
- `ff_SpinStab`: points, then rolls for spin stabilisation.
- `ff_Gravity`: lexicon with `SLG`, `G`, `AVG`.

## OrbMnvNode

- `ff_node_time(sec)`: a countdown that gives the player time to create or refine a node **by hand**. Nothing checks that a node exists afterwards.
- `ff_Node_exec(starttime, tol)`: steers, ullages on RCS for 10 s, burns until the remaining vector is under `tol` or reverses, then deletes the node. It removes and re-adds the node first (a workaround for Principia). Missions pass `tol` 2.
- `hf_isManeuverComplete` takes both vectors here. The copies in SaturnVAp11 and the LEM copy take a node instead.

## OrbMnvs

Hill climb over (time, radial, normal, prograde), scoring candidate nodes.

- Scoring **deletes every existing node**. Do not call these with a node you want to keep.
- `hf_freeze(value)` holds one of the four values constant during the search.
- `ff_AdjOrbGeo(inc, ap, pe, inc_mod, ap_mod, pe_mod)`: the last three are score weights; 0 ignores that term. The file header calls it `ff_AdjOrbIncGeo`.
- The result is left as a node on the flight plan, ready for `ff_Node_exec`.
- LEM and ZeusMol carry their own older copies, named `ff_seek`, `ff_optimize`, `ff_freeze`.

## OrbRv

- `ff_Hohmann(target, t_pe)`: prints the time and delta-v of a transfer but **does not add a node**. The player makes it during the `ff_node_time(180)` that follows.
- `ff_CraftTransfer` and its helpers were never ported from the 2018 scripts and cannot run. `ff_BodyTransfer` is empty.

## Docking

- `ff_dok_dock(port, targetPort, targetVessel, Safe_dist, SpeedMod)`: cancels relative velocity, checks range, moves around the exclusion zone, then approaches in stages.
- `ff_undock`: separates and backs away in three speed steps.

## Landing_vac

- `ff_CAB(BurnStartTime, EndHeight, EndHorzSp, VertStp, maxpitch)`: constant-altitude burn that kills horizontal speed. It **leaves the throttle on** so calls can be chained.
- `ff_SuBurn(EngISP, EngThrust, ThrottelStartUp, SafeAlt, EndVelocity)`: suicide burn to `SafeAlt`. Below 6 m it switches to touchdown mode. The first two arguments are ignored.
- `ff_ESTProfileLand`: estimates the braking burn time.
- `ff_hoverLand`, `ff_BestLand`, `ff_LandingPointSetup`: unfinished; see `known-issues.md`.

## Util_Orbit

Orbital formulas. Two things to know:

- `ff_quadraticPlus` returns `(b - sqrt(..)) / 2a`. This looks wrong but matches its callers, which pass `b = -verticalspeed`. **Do not "correct" it.**
- `ff_EccAnom` only covers 0 to 180 degrees, and `ff_MeanAnom` mixes degrees with radians, so times from true anomaly are approximate.

## Util_Launch

- `ff_CheckAbort`: called repeatedly during ascent by the crewed scripts; triggers `ff_Abort` when falling near the ground, when more than 5 degrees off prograde with Q above 0.05, or when an engine gives under 95% of available thrust.
- `ff_Abort`: disables the other processors, shuts engines down and fires the abort group.
- Azimuth and launch-window functions are not called by any script; SaturnVAp11 and LEM have their own versions.
