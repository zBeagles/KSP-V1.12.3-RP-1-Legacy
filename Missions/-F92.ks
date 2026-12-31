CORE:PART:GETMODULE("kOSProcessor"):DOEVENT("Open Terminal").
SET TERMINAL:HEIGHT TO 65.
SET TERMINAL:WIDTH TO 45.
SET TERMINAL:BRIGHTNESS TO 0.8.
SET TERMINAL:CHARHEIGHT TO 10.

// Get Booster Values
Print core:tag.
local wndw is gui(300).
set wndw:x to 400. //window start position
set wndw:y to 120.

//Liftoff

RUNONCEPATH("0:/Library/Util_Vessel.ks").
Global boosterCPU is "F91".

Print "Waiting for activation".
//wait for active
ff_waitForSep(list(boosterCPU)).
Print "F92 active".
RCS on.
SAS on.
wait 5.
Lock Throttle to 0.2.
Wait 5.
Lock Throttle to 1.
//Stage.//start engine
until ship:periapsis > 240000{
	// if AVAILABLETHRUST < 0.1{
	// 	Stage.
	// }
	Wait 0.01.
}
lock throttle to 0.
rcs off.
wait 5.
