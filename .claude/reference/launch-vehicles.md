# Launch vehicles

GUI defaults are in brackets.

## Sounding rockets

| Script | Libraries | Sequence |
|---|---|---|
| Sprint | Launch_atm, Util_Vessel | No GUI. Liftoff at 0.8 thrust margin, drop the solid, arm chutes on descent |
| Archer | + Util_Engine | Heading [90], pitch [75]. Two `Hot` stagings at 1.75 s, using tank tags `BoostTank` then `Tank2`, then chutes |
| Hammer | + Util_Engine | Heading [90], pitch [87]. Gravity turn, coast to 125 s before apoapsis, antennas, spin, drop avionics and ignite, stage on flameout |
| Javelin | + Util_Engine | As Hammer, coast to 145 s, longer spin wait |

## Bluebird

Small launcher with a spin-stabilised upper part. Heading [90], pitch [87], apoapsis wait [125 s]. First stage to flameout, coast, spin, fire stage 2, stage on flameout. Payload scripts take over when its avionics are dropped.

## Hawk and Hawk3

Two stages with a PEG second stage. GUI: heading [90], pitch, apoapsis and periapsis in km.

| | Hawk | Hawk3 |
|---|---|---|
| Default pitch, Ap, Pe | 87, 160, 160 | 86, 200, 200 |
| Gravity-turn stage offset | 1 | 0 |

Everything else matches, including the PEG estimates (150 s, 119 kg/s, 24,500 kg, 3067 m/s, tau 150). Change one, check the other. After insertion they release the payload and shut down.

## SaturnIB

GUI: heading [90], pitch [88], Ap/Pe [190 km], stages [1], restart [0]. Holds attitude at 6% fuel, cuts off at 1.2%, then one-stage PEG.

- Callbacks `first`, `second`, `third`, `forth` are passed to `ff_Orbit_Steer`.
- Part tags: `J-2F` (upper engine), `APS` (ullage motors).
- Mixture-ratio shift at 329 s is commented out; only the counter and message remain.

## SaturnV

Same GUI with heading [93], pitch [87.75], Ap/Pe [191.1], stages [3]. Tags: `F1-C`, `F1-1` to `F1-4`, `J-2C`, `J-2`, `J-2F`, `APS`.

First stage: centre engine cutoff at 15% fuel, tilt arrest at 6%, cutoff at 1.2%. Then three-stage PEG, tracked by `PEG_I`:

| PEG_I | Event (seconds after PEG start) |
|---|---|
| 0 to 1 | 300: S-II centre engine cutoff |
| 1 to 2 | 335: freeze estimates, end PEG stage 1 |
| 2 to 3 | 338: mixture ratio to 4.34 |
| 3 to 4 | 345: unfreeze |
| 4 to 5 | S-II at 1.2% fuel: cutoff, stage, S-IVB start |
| 5 | S-IVB burn, then APS trim |

Runmodes 1 and 1.1 are the translunar injection: 240 s for the player to refine the node, ullage, burn with mixture shift at 116 s.

## SaturnVAp11

Self-contained copy following the Apollo 11 timeline with tilt polynomials and fixed event times. No libraries, so it has its own PEG (`f_Orbit_Steer`, `f_PEG`) and launch-window code. `f_FlightAzimuth` is defined twice in the file. Appears to be the older parent of SaturnV (inferred).

## F91 (Falcon 9 first stage)

Self-contained. `F91.ks` is the current one; `F91 v1.0`, `v1.1`, `v1.2` are earlier snapshots. v1.1 and v1.2 differ only in the version they print.

GUI: heading [88], pitch [85], desired delta-v [8200], second-stage delta-v [8110], runmode [0].

Landing mode comes from the shortfall (desired minus second-stage delta-v):

| Shortfall (m/s) | Mode |
|---|---|
| under 1000 | 0: return to launch site |
| 1000 to 1700 | 1: return to launch site, more aggressive landing burn |
| over 1700 | 2: droneship |
| over 2100 | 3: droneship, more aggressive landing burn |

- The droneship must be a vessel named exactly `ASDS`.
- Engine tags: `1DC` (centre), `1DEC` and `1DE` (the rest).
- Runmodes: 0 prelaunch, 1 liftoff, 2 gravity turn to a target mass, 3 boostback, 4 re-entry burn, 5 glide on grid fins (the brakes group), 6 landing burn, 7 finish.
- `ff_landing` and the functions after it look like leftovers and use undefined names.
- Tuning values (`up_trim`, `leg_trim`, `radarOffset`, `RTLS_off`, `ASDS_off`, ...) are globals at the top.
