//Lander moon shot

CORE:PART:GETMODULE("kOSProcessor"):DOEVENT("Open Terminal").
SET TERMINAL:HEIGHT TO 65.
SET TERMINAL:WIDTH TO 45.
SET TERMINAL:BRIGHTNESS TO 0.8.
SET TERMINAL:CHARHEIGHT TO 10.

Global RunMode is 0.0.

//Hawk values 86, 200, 200

local wndw is gui(300).
set wndw:x to 400. //window start position
set wndw:y to 120.
local label is wndw:ADDLABEL("Enter Values").
  	set label:STYLE:ALIGN TO "CENTER".
  	set label:STYLE:HSTRETCH TO True. // Fill horizontally
local box_RunMode is wndw:addhlayout().
  	local RunMode_label is box_RunMode:addlabel("Runmode").
  	local RunModevalue is box_RunMode:ADDTEXTFIELD("0.1").
  	set RunModevalue:style:width to 100.
  	set RunModevalue:style:height to 18.
local box_pe is wndw:addhlayout().
  	local pe_label is box_pe:addlabel("PE (km)").
  	local pevalue is box_pe:ADDTEXTFIELD("50").
  	set pevalue:style:width to 100.
  	set pevalue:style:height to 18.
local somebutton is wndw:addbutton("Confirm").
set somebutton:onclick to Continue@.

// Show the GUI.
wndw:SHOW().
LOCAL isDone IS FALSE.
UNTIL isDone {
	WAIT 1.
}
Function Continue {
local val is RunModevalue:text.
	set val to val:tonumber(0).
	set RunMode to val.

set val to pevalue:text.
	set val to val:tonumber(0).
	set gv_pe to val.
	wndw:hide().
	set isDone to true.
}

Global gv_ext is ".ks".

PRINT ("Initialising libraries").
//Initialise libraries first

FOR file IN LIST(
	"OrbRv" + gv_ext,
	"OrbMnvNode" + gv_ext,
	"Util_Vessel"+ gv_ext,
	"Util_Orbit"+ gv_ext,
	"Util_Engine"+ gv_ext,
	"Launch_vac"+ gv_ext,
	"Landing_vac"+ gv_ext)
	{ 
		RUNONCEPATH("0:/Library/" + file).
		wait 0.001.	
	}

Global boosterCPU is "Hawk3".
ff_partslist(). //standard partslist create

Print "Waiting for activation".
//wait for active

Local holdload is false. 
until holdload = true {
	Set holdload to true. //reset to true and rely on previous stage to turn false
	local PROCESSOR_List is list().
	LIST PROCESSORS IN PROCESSOR_List. // get a list of all connected cores
	for Processor in PROCESSOR_List {
		if Processor:TAG = boosterCPU{ //checks to see if previous stage is present
			Set holdload to false.
		}
	}
	wait 0.2.
}
Print "Luna4 active".
wait 0.25.
	Set SHIP:CONTROL:PILOTMAINTHROTTLE to 0.

if runMode = 0.1 { 
	Print "Run mode is:" + runMode.
	ff_COMMS().
	ff_avionics_on().
	RCS on.
	SET SHIP:CONTROL:FORE to 1.0.
	wait 1. //move away from booster.
	RCS off.
	set runMode to 1.1.
}

if runMode = 1.1 { 
	Print "Run mode is:" + runMode.
	SET SHIP:CONTROL:FORE to 0.0.
	ff_avionics_off().
	Stage. //Activate engine for mnv planning.
	set runMode to 2.1.
}
if runMode = 2.1 { 
	Print "Run mode is:" + runMode.
	ff_Hohmann(body("Moon"), gv_pe).
	set runMode to 3.1.
}
if runMode = 3.1 { 
	Print "Run mode is:" + runMode.
	ff_node_time(180).
	set runMode to 4.1.
}
if runMode = 4.1 {  //3150m/s transfer needed. 270 m/s captures otherwise too much DV loss due to length of burn then more 3 minute burn tops at each orbit
	Print "Run mode is:" + runMode.
	Local Starttime is time:seconds + nextnode:eta - ff_burn_time(nextnode:burnvector:mag/2).
	Print "Start time is: " + Starttime.
	ff_Alarm(Starttime).
	Until Starttime < (time:seconds + 60){
		wait 1.
	}
	ff_avionics_on().
	ff_Node_exec(Starttime, 1.5).
	ff_avionics_off().
	set runMode to 5.1.
}
if runMode = 5.1 { 
	Print "Run mode is:" + runMode.
	ff_avionics_on().
	RCS on.
	Print "Pointing to Sun".
	lock steering to sun:position.//lock pointed towards the sun to maximise solar
	Wait 30.
	Print "spinning".
	set ship:control:roll to 1.//spin stabilise in orbit
	wait 10.
	ff_avionics_off().
	RCS off.
}
if runMode = 6.1 { //used for direct descent
	Print "Run mode is:" + runMode.
	until ALT:RADAR < 300000{
		wait 10.
	}
	Print "Starting landing burn".
	ff_avionics_on().
	RCS on.
	Local engine_count is 0.
	Local thrust is 0.
	Local isp is 0.
	list engines in all_engines.
	for en in all_engines {
		if en:ignition and not en:flameout {
			set thrust to thrust + en:possiblethrust.
			set isp to isp + en:ISPAT(0).
			set engine_count to engine_count + 1.
		}
	}
	set isp to isp/engine_count. //assumes only one type of engine in cluster
	set thrust to thrust * 1000. // Engine Thrust (kg * m/s²)
	ff_SuBurn(isp, thrust, 1.5, 30000, -1.5, 1).//Parameter EngISP, EngThrust, ThrottelStartUp is 0.1, SafeAlt is 5, EndVelocity is (-1.5). // end velocity must be negative to land
	set runMode to 7.1.
}
if runMode = 7.1 { 
	Print "Run mode is:" + runMode.
	wait 1.0.
	Stage. //move to RCS stage
	Local engine_count is 0.
	Local thrust is 0.
	Local isp is 0.
	list engines in all_engines.
	for en in all_engines {
		if en:ignition and not en:flameout {
			set thrust to thrust + en:possiblethrust.
			set isp to isp + en:ISPAT(0).
			set engine_count to engine_count + 1.
		}
	}
	set isp to isp/engine_count. //assumes only one type of engine in cluster
	set thrust to thrust * 1000. // Engine Thrust (kg * m/s²)
	Print engine_count. //DEBUG
	Print isp. //DEBUG
	print thrust. //DEBUG
	ff_SuBurn(isp, thrust, 0.1, 5000).//Parameter EngISP, EngThrust, ThrottelStartUp is 0.1, SafeAlt is 5, EndVelocity is (-1.5). // end velocity must be negative
	ff_SuBurn(isp, thrust, 0.1, 750).//Parameter EngISP, EngThrust, ThrottelStartUp is 0.1, SafeAlt is 5, EndVelocity is (-1.5). // end velocity must be negative
	ff_SuBurn(isp, thrust, 0.1, 50).//Parameter EngISP, EngThrust, ThrottelStartUp is 0.1, SafeAlt is 5, EndVelocity is (-1.5). // end velocity must be negative
	Gear on.
	ff_SuBurn(isp, thrust).//Parameter EngISP, EngThrust, ThrottelStartUp is 0.1, SafeAlt is 5, EndVelocity is (-1.5). // end velocity must be negative
	set runMode to 10.1.
}
if runMode = 6.2 { //for use on flat lands
	Print "Run mode is:" + runMode.
	Local Starttime is time:seconds + nextnode:eta - ff_burn_time(nextnode:burnvector:mag/2).
	Print "Start time is: " + Starttime.
	ff_Alarm(Starttime).
	Until Starttime < (time:seconds + 60){
		wait 1.
	}
	ff_avionics_on().
	ff_Node_exec(Starttime, 2).
	ff_avionics_off().
	set runMode to 7.2.
}
if runMode = 7.2 { 
	Print "Run mode is:" + runMode.
	LOCK radar_altitude TO ship:altitude - ship:geoposition:terrainheight.
	until radar_altitude < 20000{ //note: too high for alt:radar to work above about 40km
		wait 0.1.
	}
	ff_avionics_on().
	RCS on.
	ff_CAB(time:seconds-1, 10000, 750, -125, 45, 5).//BurnStartTime, EndHeight, EndSp, VertStp , maxpitch, ThrottelStartTime.
	ff_CAB(time:seconds-1, 6500, 500, -75, 45, 5).//BurnStartTime, EndHeight, EndSp, VertStp , maxpitch, ThrottelStartTime.
	ff_CAB(time:seconds-1, 2500, 250, -50, 60, 5).//BurnStartTime, EndHeight, EndSp, VertStp , maxpitch, ThrottelStartTime.
	ff_CAB(time:seconds-1, 1500, 100, -25, 60, 5).//BurnStartTime, EndHeight, EndSp, VertStp , maxpitch, ThrottelStartTime.
	ff_CAB(time:seconds-1, 750, 10, -10, 60, 5).//BurnStartTime, EndHeight, EndSp, VertStp , maxpitch, ThrottelStartTime.
	lock throttle to 0.
	wait 0.1.
	set runMode to 7.5.
}
if runMode = 7.5 { 
	Print "Run mode is:" + runMode.
	wait 1.0.
	Stage.
	Local engine_count is 0.
	Local thrust is 0.
	Local isp is 0.
	list engines in all_engines.
	for en in all_engines {
		if en:ignition and not en:flameout {
			set thrust to thrust + en:possiblethrust.
			set isp to isp + en:ISPAT(0).
			set engine_count to engine_count + 1.
		}
	}
	set isp to isp/engine_count. //assumes only one type of engine in cluster
	set thrust to thrust * 1000. // Engine Thrust (kg * m/s²)
	ff_SuBurn(isp, thrust, 0.1, 750).//Parameter EngISP, EngThrust, ThrottelStartUp is 0.1, SafeAlt is 5, EndVelocity is (-1.5). // end velocity must be negative
	ff_SuBurn(isp, thrust, 0.1, 50).//Parameter EngISP, EngThrust, ThrottelStartUp is 0.1, SafeAlt is 5, EndVelocity is (-1.5). // end velocity must be negative
	Gear on.
	ff_SuBurn(isp, thrust).//Parameter EngISP, EngThrust, ThrottelStartUp is 0.1, SafeAlt is 5, EndVelocity is (-1.5). // end velocity must be negative
	set runMode to 10.1.
}

if runMode = 6.3 { //for use on poles or big hils
	Print "Run mode is:" + runMode.
	Local Starttime is time:seconds + nextnode:eta - ff_burn_time(nextnode:burnvector:mag/2).
	Print "Start time is: " + Starttime.
	ff_Alarm(Starttime).
	Until Starttime < (time:seconds + 60){
		wait 1.
	}
	ff_avionics_on().
	ff_Node_exec(Starttime, 2).
	ff_avionics_off().
	set runMode to 7.3.
}
if runMode = 7.3 { //for use on poles or big hils
	Print "Run mode is:" + runMode.
	LOCK radar_altitude TO ship:altitude - ship:geoposition:terrainheight.
	until radar_altitude < 30000{ //note: too high for alt:radar to work above 40km
		wait 0.1.
	}
	ff_avionics_on().
	RCS on.
	
	ff_CAB(time:seconds-1, 12000, 1000, -125, 45).//BurnStartTime, EndHeight, EndSp, VertStp , maxpitch, ThrottelStartTime.
	ff_CAB(time:seconds-1, 8000, 750, -70, 45).//BurnStartTime, EndHeight, EndSp, VertStp , maxpitch, ThrottelStartTime.
	ff_CAB(time:seconds-1, 5000, 500, -50, 60).//BurnStartTime, EndHeight, EndSp, VertStp , maxpitch, ThrottelStartTime.
	ff_CAB(time:seconds-1, 2500, 250, -25, 60).//BurnStartTime, EndHeight, EndSp, VertStp , maxpitch, ThrottelStartTime.
	ff_CAB(time:seconds-1, 200, 10, -7.5, 60).//BurnStartTime, EndHeight, EndSp, VertStp , maxpitch, ThrottelStartTime.
	lock throttle to 0.
	wait 0.1.
	set runMode to 7.6.
}
if runMode = 7.6 { 
	Print "Run mode is:" + runMode.
	wait 1.0.
	Stage.
	Local engine_count is 0.
	Local thrust is 0.
	Local isp is 0.
	list engines in all_engines.
	for en in all_engines {
		if en:ignition and not en:flameout {
			set thrust to thrust + en:possiblethrust.
			set isp to isp + en:ISPAT(0).
			set engine_count to engine_count + 1.
		}
	}
	set isp to isp/engine_count. //assumes only one type of engine in cluster
	set thrust to thrust * 1000. // Engine Thrust (kg * m/s²)
	ff_SuBurn(isp, thrust, 0.1, 1000).//Parameter EngISP, EngThrust, ThrottelStartUp is 0.1, SafeAlt is 5, EndVelocity is (-1.5). // end velocity must be negative
	ff_SuBurn(isp, thrust, 0.1, 250).//Parameter EngISP, EngThrust, ThrottelStartUp is 0.1, SafeAlt is 5, EndVelocity is (-1.5). // end velocity must be negative
	ff_SuBurn(isp, thrust, 0.1, 50).//Parameter EngISP, EngThrust, ThrottelStartUp is 0.1, SafeAlt is 5, EndVelocity is (-1.5). // end velocity must be negative
	Gear on.
	ff_SuBurn(isp, thrust).//Parameter EngISP, EngThrust, ThrottelStartUp is 0.1, SafeAlt is 5, EndVelocity is (-1.5). // end velocity must be negative
	set runMode to 10.1.
}


///// Take off routine
If runmode = 9.1{
	Print "Run mode is:" + runMode.
	Clearscreen.
	ff_Avionics_on().
	RCS on.
	lock throttle to 1.
	Print "lift off: "+ altitude.
	LOCK STEERING to HEADING(90,90). // Lock in upright posistion and fixed rotation
	until ALT:RADAR > 50{
		wait 1.
	}
	Stage. //drop legs
	Print "Move to 45: "+ altitude.
	LOCK STEERING to HEADING(270,45).
	until ((ALT:RADAR > 4000) or (altitude > 10000)) and (SHIP:GROUNDSPEED > 150){
		wait 1.
	}
	Print "Move to 30: "+ altitude.
	LOCK STEERING to HEADING(270,30).
	until ((ALT:RADAR > 9000) or (altitude > 17000)) and (SHIP:GROUNDSPEED > 300) {
		wait 1.
	}
	Print "Move to 10: "+ altitude.
	LOCK STEERING to HEADING(270,10).
	until (Ship:apoapsis > 30000) and (SHIP:GROUNDSPEED > 1200){
		wait 1.
	}
	Print "Move to Circ: "+ altitude.
	lock throttle to 0.
	Set runmode to 9.2.
}

If runmode = 9.2{
	local Cirdv is ff_CircOrbitVel(ship:orbit:apoapsis) - ff_EccOrbitVel(ship:orbit:apoapsis, ship:orbit:semimajoraxis).
	Set n to Node(time:seconds + ETA:APOAPSIS,0,0,Cirdv).
	Add n.
	local startTime is time:seconds + nextnode:eta - (ff_Burn_Time(nextnode:deltaV:mag / 2)).//, 296.1, 4, 1)).
	lock steering to nextnode:burnvector.
	wait until time:seconds > startTime.
	lock throttle to 1.
	Local originalVector is n:burnvector.
	wait 0.3.
	until hf_isManeuverComplete(originalVector, nextnode:burnvector) {
		wait 0.001.
	}
	lock throttle to 0.
	unlock steering.
	RCS off.
	wait 1.0.
	remove nextnode.
	ff_Avionics_off().
	Set runmode to 10.1.
}
if runMode = 10.1 { 
	Print "Run mode is:" + runMode.
	Wait 15.
	ff_avionics_off().
	Wait 1.
	Shutdown.
}