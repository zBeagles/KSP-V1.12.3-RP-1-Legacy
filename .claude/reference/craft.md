# Craft and the scripts they run

Read from the `.craft` files: kOS part name tag and boot file.

| Craft | Processors (tag, boot file) | Other part tags |
|---|---|---|
| Sprint Mk1, Mk2, Mk2-R | `Sprint`, SoundingBoot | |
| Archer Mk1 | `Archer`, SoundingBoot | `BoostTank`, `Tank2` |
| Archer Mk1-Bio, Mk1-Film | `Archer`, SoundingBoot | `BoostTank` only |
| Hammer Mk1, Mk1-Bio, Mk1-Bio2, Mk2 | `Hammer`, SoundingBoot | |
| Javelin Mk1, Mk2 | `Javelin`, SoundingBoot | |
| Bluebird Mk1, Mk1-Bio | `Bluebird`, BoosterBoot | |
| Bluebird Mk1-Zeus, Mk2 | `Bluebird`, BoosterBoot + `Zeus`, MissionBoot | |
| Hawk Mk1, Mk1-Luna1 | `Hawk`, BoosterBoot + `Luna1`, MissionBoot | |
| Aethon Mk1 | `Aethon`, BoosterBoot (**no `Aethon.ks` exists**); second part tagged `Hammer` with no boot file | |
| W-3D, X-1, X-1U, X-15 | aircraft; no tag, no boot file | |

Many craft have a further avionics part with no tag or boot file. It runs nothing.

**No craft in this repo** for Hawk3, the Saturns, F91/F92, Atlas1/2, Luna2/3, Explorer1, Zeus1, ZeusGeo, ZeusMol, Apollo CSM or LEM. The part tags those scripts need (listed in `launch-vehicles.md` and `missions.md`) come from the code and could not be checked against a craft.

`Tech Tree Vehicles.xlsx` marks which RP-1 tech nodes each vehicle needs, columns per vehicle, with a formula in row 1 joining them. It is a planning sheet; no script reads it. It also names vehicles with no script or craft here (Hawk Mk2, Outreach, Cygnus).
