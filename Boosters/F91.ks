CORE:PART:GETMODULE("kOSProcessor"):DOEVENT("Open Terminal").
SET TERMINAL:HEIGHT TO 65.
SET TERMINAL:WIDTH TO 45.
SET TERMINAL:BRIGHTNESS TO 0.8.
SET TERMINAL:CHARHEIGHT TO 10.
SET CONFIG:IPU to 150.

Global gv_ext is ".ks".
FOR file IN LIST(
	"Launch_atm"+ gv_ext,
	"Util_Vessel"+ gv_ext,
	"Util_Engine"+ gv_ext,
	"Landing_atm"+ gv_ext,
	"Util_Orbit"+ gv_ext,
	"Util_Landing"+ gv_ext)
	{ 
		RUNONCEPATH("0:/Library/" + file).
		wait 0.001.	
	}

///preset trim values
	global up_trim is -30. // m/s when to stick only upright on landing-30
	global leg_trim is 200. // height to deploy legs
	global stop_trim is 0. // target distance below surface to force landing (noramlly negative for underground but plus for drone ships).20
	global dist_trim is 2000. // dist from landing to target margin in which can stop boost back.
	Global radarOffset is -48.	 // The value of alt:radar when landed (on gear)
	Global grndOffset is 0. //Distance above the ground of the landing spot (ie. bulding).
	Global EngineStartTime is TIME:SECONDS.
	Global Start_mass is ship:mass.
	Global LndMode is 0.
	Global ASDS_limit is 1700.
	Global ASDS_limit_max is 2100.
	Global burn_stt is 0.008.//800Pa //CRS-11 50.2km and 1250 m/s at 06:10 mm:ss;
	Global burn_Alt is 50000.
	Global burn_stp is 34.
	Global burn_stps is 800.
	Global overshoot is 0.
	Global CoD is 0.8.
	Global SurfArea is 10.

//Landing values
	local landFrac is 0.75.   // throttle fraction planned for the burn ideally 0.75 but can be adjusted to 0.8 for more agressive landing
	local landCdA is 15.      // drag area m2, tune to the craft specifics
	local landSpool is 1.5.   // engine start-up seconds specific to the engines

	local landIsp is 285.                 // fallback if the engine is not found
	LIST ENGINES IN landEngs.
	FOR e IN landEngs {
		IF e:TAG = "1DC" { set landIsp to e:SLISP. }
	}
	print "landIsp = " + landIsp.


//Target Offsets
	Global RTLS_off is 5. //RTLS low alt
	Global ASDS_off is 25. //ASDS low alt

	//Global gl_TargetLatLng is SHIP:GEOPOSITION.
	//Print SHIP:GEOPOSITION.
	//lock pitch to 90 - vectorangle(ship:up:forevector, ship:facing:forevector). //navball pitch (read only)

//RTLS co-ords
	Global gl_TargetLatLng is latlng(28.49751, -80.53525). // Spacex LZ-1, long bigger negative goes west

//Droneship co-ords
	//Global gl_ALT_TargetLatLng is latlng(28.45, -74.30). //11 tonne
	Global gl_ALT_TargetLatLng is latlng(28.45, -73.75). //16.5 tonne

// Get Booster Values
	Print core:tag.
	local wndw is gui(300).
	set wndw:x to 400. //window start position
	set wndw:y to 120.

	Print "v1.4".
	local label is wndw:ADDLABEL("Enter Booster Values").
	set label:STYLE:ALIGN TO "CENTER".
	set label:STYLE:HSTRETCH TO True. // Fill horizontally
	Print gl_TargetLatLng.

	//LEO 22.8 expendable, 15.6 ASDS (68%), 9.5(42%) 
	//GTO 8.3 expendable, 5.5 ASDS (68%), 3.5(42%) 

	local box_azi is wndw:addhlayout().
		local azi_label is box_azi:addlabel("Heading").
		local azivalue is box_azi:ADDTEXTFIELD("88").
		set azivalue:style:width to 100.
		set azivalue:style:height to 18.

	local box_pitch is wndw:addhlayout().
		local pitch_label is box_pitch:addlabel("Start Pitch").
		local pitchvalue is box_pitch:ADDTEXTFIELD("85"). // RTLS 85 for all mode 1, ASDS: 11 tonne = 84(if using mode 2), ASDS 16.5 tonne = 84.75
		set pitchvalue:style:width to 100.
		set pitchvalue:style:height to 18.

	local box_RTLS is wndw:addhlayout().
		local RTLS_label is box_RTLS:addlabel("Desired Dv"). //NROL-76 and CRS 11 provides first stage RTLS telem
		local RTLSvalue is box_RTLS:ADDTEXTFIELD("8200").// //8200 LEO, 9250 GTO, give a 500 m/s margin so second stage can deorbit
		set RTLSvalue:style:width to 100.
		set RTLSvalue:style:height to 18.

	local box_RTLSMax is wndw:addhlayout().
		local RTLSMax_label is box_RTLSMax:addlabel("Second Stage DV"). //NROL-76 and CRS 11 provides first stage RTLS telem
		local RTLSMaxvalue is box_RTLSMax:ADDTEXTFIELD("6850").//5.5tonne = 8,110, 11 tonne = 6,850, 16.5 tonne 6,000 
		set RTLSMaxvalue:style:width to 100.
		set RTLSMaxvalue:style:height to 18.

	local box_runmode is wndw:addhlayout().
		local runmode_label is box_runmode:addlabel("Runmode"). //NROL-76 and CRS 11 provides first stage RTLS telem
		local runmodevalue is box_runmode:ADDTEXTFIELD("0").
		set runmodevalue:style:width to 100.
		set runmodevalue:style:height to 18.

	local somebutton is wndw:addbutton("Confirm").
	set somebutton:onclick to Continue@.

// Show the GUI.
	wndw:SHOW().
	LOCAL isDone IS FALSE.
	UNTIL isDone {
		WAIT 1.
	}
// Get GUI Values
	Function Continue {
		set val to azivalue:text.
		set val to val:tonumber(0).
		Global sv_intAzimith is val.

		set val to pitchvalue:text.
		set val to val:tonumber(0).
		Global sv_anglePitchover is val.

		set val to RTLSvalue:text.
		set val to val:tonumber(0).
		Global sv_RTLS is val.
		
		set val to RTLSMaxvalue:text.
		set val to val:tonumber(0).
		Global sv_RTLSMax is val.

		set val to runmodevalue:text.
		set val to val:tonumber(0).
		Global Runmode is val.

		wndw:hide().
		set isDone to true.
	}

//DESCENT LOGGER (added): one row a second to 0:/f91_descent.csv from runmode 4 on. Does not steer or throttle.
//cda_m2 is only valid when thrust_kN is 0. Delete down to "END LOGGER" to remove.
GLOBAL dl_file IS "0:/f91_descent.csv".
GLOBAL dl_next IS TIME:SECONDS + 1.
GLOBAL dl_started IS FALSE.
GLOBAL dl_engs IS LIST().
GLOBAL dl_lastV IS 0.
GLOBAL dl_lastT IS 0.
GLOBAL dl_lastQ IS 0.

WHEN TIME:SECONDS > dl_next THEN {
	SET dl_next TO TIME:SECONDS + 1.
	// writing to the archive without a connection would stop the landing script, so skip the row
	IF Runmode >= 4 AND Runmode < 7 AND HOMECONNECTION:ISCONNECTED {
		IF NOT dl_started {
			SET dl_started TO TRUE.
			LIST ENGINES IN dl_engs.
			LOG "time_s,runmode,alt_m,radar_m,speed_ms,vspeed_ms,gspeed_ms,mass_t,q_kPa,thrust_kN,aoa_deg,fins,drag_kN,cda_m2,decel_g" TO dl_file.
		}
		LOCAL dl_t IS TIME:SECONDS.
		LOCAL dl_v IS SHIP:VELOCITY:SURFACE:MAG.
		LOCAL dl_vs IS SHIP:VERTICALSPEED.
		LOCAL dl_m IS SHIP:MASS.
		LOCAL dl_q IS SHIP:Q * 101.325.
		LOCAL dl_th IS 0.
		FOR dl_e IN dl_engs { SET dl_th TO dl_th + dl_e:THRUST. }
		LOCAL dl_d IS 0.
		LOCAL dl_c IS 0.
		LOCAL dl_a IS 0.
		IF dl_lastT > 0 AND dl_t - dl_lastT < 3 AND dl_v > 1 {
			SET dl_a TO (dl_lastV - dl_v) / (dl_t - dl_lastT).
			LOCAL dl_g IS BODY:MU / (BODY:RADIUS + SHIP:ALTITUDE)^2.
			SET dl_d TO dl_m * (dl_a - dl_g * dl_vs / dl_v).
			LOCAL dl_qm IS (dl_q + dl_lastQ) / 2. // drag is an average over the last second, so use the average q
			IF dl_qm > 0.1 { SET dl_c TO dl_d / dl_qm. }
		}
		LOG ROUND(dl_t,2) + "," + Runmode + "," + ROUND(SHIP:ALTITUDE) + "," + ROUND(ALT:RADAR) + "," + ROUND(dl_v,1) + "," + ROUND(dl_vs,1) + "," + ROUND(SHIP:GROUNDSPEED,1) + "," + ROUND(dl_m,2) + "," + ROUND(dl_q,2) + "," + ROUND(dl_th) + "," + ROUND(VANG(SHIP:FACING:FOREVECTOR, -SHIP:VELOCITY:SURFACE),1) + "," + BRAKES + "," + ROUND(dl_d,1) + "," + ROUND(dl_c,2) + "," + ROUND(dl_a/9.80665,2) TO dl_file.
		SET dl_lastV TO dl_v.
		SET dl_lastT TO dl_t.
		SET dl_lastQ TO dl_q.
	}
	PRESERVE.
}
//END LOGGER




//DEBUG and Global variables	
	Print "Start Heading: " + sv_intAzimith.
	Print "Start Pitch: " + sv_anglePitchover. 
	Global sv_ClearanceHeight is 130. //tower clearance height

	Print "sv_RTLS: " + sv_RTLS.
	Print "sv_RTLSMax: " + sv_RTLSMax.
	Global sv_Stage1_dV is max((sv_RTLS - sv_RTLSMax),0).//difference first stage needs to make up
	Print "sv_Stage1_dV: " + sv_Stage1_dV.

// Set up stage values based on landing mode
	If sv_Stage1_dV < 1000 {
		// do nothing LndMode = 0
		Global gl_TargetLatLngBoost is ff_GeoConv(1.5,90,gl_TargetLatLng:lat,gl_TargetLatLng:lng).// Just short of landing pad for boost back (atm will make stop short but if angle is wrong it can glide by about 2km)
		Global gl_TargetLatLngSafe is ff_GeoConv(-0.05,90,gl_TargetLatLng:lat,gl_TargetLatLng:lng).// overshoot landing pad to help with landing burn and drag
		set burn_Alt to 51000.	
		set burn_end to 196. //196 at full throttle is 2:15
		set burn_stp to 37.
		set burn_stps to 800.
		Set AltstopDist to 1.5.
		set overshoot to 0.
	} else {
		set LndMode to 1. // move to more agressive landing burn profile
		Global gl_TargetLatLngBoost is ff_GeoConv(1.5,90,gl_TargetLatLng:lat,gl_TargetLatLng:lng).// Just short of landing pad for boost back (atm will make stop short but if angle is wrong it can glide by about 2km)
		Global gl_TargetLatLngSafe is ff_GeoConv(-0.15,90,gl_TargetLatLng:lat,gl_TargetLatLng:lng).// overshoot landing pad
		set burn_Alt to 51000.
		set burn_end to 192. //190 at full throttle is 2:19
		set burn_stp to 35.5.
		set burn_stps to 1200.
		Set AltstopDist to 1.
		set overshoot to 40.
	}

	if sv_Stage1_dV > ASDS_limit{
		set LndMode to 2. // move to more regular ASDS landing burn profile
		SET TARGET TO "ASDS".
		Set gl_TargetLatLng to target:GEOPOSITION.
		Global gl_TargetLatLngSafe is ff_GeoConv(0.1,90,gl_TargetLatLng:lat,gl_TargetLatLng:lng).
		Print "gl_TargetLatLng" + target:GEOPOSITION.
		set burn_Alt to 60000.
		set burn_end to 160.
		set burn_stp to 35.5.
		set burn_stps to 1250.//700
		Set AltstopDist to 0.8.
		set radarOffset to -53.
	}
	If sv_Stage1_dV > ASDS_limit_max{
		set LndMode to 3. // move to more agressive ASDS landing burn profile
		SET TARGET TO "ASDS".
		Set gl_TargetLatLng to target:GEOPOSITION.
		Global gl_TargetLatLngSafe is ff_GeoConv(0.1,90,gl_TargetLatLng:lat,gl_TargetLatLng:lng).
		Print "gl_TargetLatLng" + target:GEOPOSITION.
		set burn_Alt to 65000.
		set burn_end to 155.
		set burn_stp to 34.
		set burn_stps to 1250.//700
		Set AltstopDist to 0.4.
		set radarOffset to -53.
	}

//DEBUG
	Print "Geo Targets".
	Print gl_TargetLatLng.
	Print gl_TargetLatLngBoost.
	Print "Lnd Mode".
	Print LndMode.

//Infinate loop
Until Runmode = 100 {

//Prelaunch
	if runmode = 0{
		Wait 1. //Alow Variables to be set and Stabilise pre launch
		PRINT "Prelaunch.".
		SET SHIP:CONTROL:PILOTMAINTHROTTLE TO 0.
		Lock Throttle to 1.
		LOCK Steering to r(up:pitch,up:yaw,facing:roll).
		wait 1.
		Set runmode to 1.
	}

//Liftoff
	if runmode = 1{
		STAGE. //Ignite main engines
		Print "Starting engines".
		wait 0.2.
		Set EngineStartTime to TIME:SECONDS.
		Local MaxEngineThrust is 0. 
		Local englist is List().
	
	//List Engines.
		LIST ENGINES IN engList. //Get List of Engines in the vessel
		FOR eng IN engList {  //Loops through Engines in the Vessel
			//Print "eng:STAGE:" + eng:STAGE.
			//Print STAGE:NUMBER.
			IF eng:STAGE >= STAGE:NUMBER { //Check to see if the engine is in the current Stage
				SET MaxEngineThrust TO MaxEngineThrust + eng:MAXTHRUST. 
				//Print "Stage Full Engine Thrust:" + MaxEngineThrust. 
			}
		}
		Print "Checking thrust ok".
		Local CurrEngineThrust is 0.
		Local EngineStartFalied is False.
		until CurrEngineThrust > 0.99*MaxEngineThrust{ 
			Set CurrEngineThrust to 0.
			FOR eng IN engList {  //Loops through Engines in the Vessel
				IF eng:STAGE >= STAGE:NUMBER { //Check to see if the engine is in the current Stage
					SET CurrEngineThrust TO CurrEngineThrust + eng:THRUST. //add thrust to overall thrust
				}
			}
			if (TIME:SECONDS - EngineStartTime) > 5 {
				Lock Throttle to 0.
				Set SHIP:CONTROL:PILOTMAINTHROTTLE TO 0.
				Print "Engine Start up Failed...Making Safe".
				Shutdown. //ends the script
			}
		}
		Print "Releasing Clamps".
		STAGE. // Relase Clamps
		Global LOtime is time:seconds.
		PRINT "Lift off!!".
		local Lch_Alt is ALT:RADAR.

	// Clear tower
		Wait UNTIL ALT:RADAR > sv_ClearanceHeight + Lch_Alt.
		Wait UNTIL SHIP:Q > 0.015. 

	//Pitchover
		LOCK Steering TO HEADING(sv_intAzimith, sv_anglePitchover).
		Wait 20.//settle pitchover
		lock pitch to 90 - VANG(SHIP:UP:VECTOR, SHIP:VELOCITY:SURFACE).
		Set runmode to 2.
	}

//Gravity turn
	if runmode = 2{
		LOCK Steering TO heading(sv_intAzimith, pitch) .
		wait 2.
		until SHIP:Q > 0.20 {
			wait 0.1.
		}
		Print "Throttle down: " + (TIME:SECONDS - LOtime).
		// Local englist is List().
		// FOR eng IN engList {  
		// 	IF eng:TAG ="1DC" { 
		// 		set eng:THRUSTLIMIT to 70. 
		// 		Print "Engine". 
		// 	}
		// }
		Lock throttle to 0.85.
		wait 15.
		until SHIP:Q < 0.3 {
			wait 0.1.
		}
		Print "Throttleup: " + (TIME:SECONDS - LOtime).
		// Local englist is List().
		// FOR eng IN engList {  
		// 	IF eng:TAG ="1DC" { 
		// 		set eng:THRUSTLIMIT to 100.  
		// 		Print "Engine". 
		// 	}
		// }
		Lock throttle to 1.0.
	
	// MECO Shutdown loop
		local change  is 10000000.
		until (ship:mass < burn_end){//((ship:mass < 155) and (LndMode > 1)) or ((LndMode < 2) and (ship:mass < 205) and (sv_Stage1_dV < ship:velocity:orbit:mag)){//Start_mass - 362{//(TIME:SECONDS - LOtime) > 148 { //RTLS time Start_mass(570) - 362 = 208
				Wait 0.1. 
				//lower peak acceleration if ASDS
				//If (ship:velocity:orbit:mag > ASDS_limit) and (sv_Stage1_dV < ship:velocity:orbit:mag){
				If (ship:mass < 200) and (sv_Stage1_dV < ship:velocity:orbit:mag){
					Lock Throttle to 0.75.
				}
				// Check how close to ASDS if ASDS landing
				If (LndMode > 1){
					Set impactData to ff_impact_UTs(). //orbit only impact time in UT
					Set impact to ff_ground_track(impactData["time"]). //GeoCord rotation adjusted
					Set Diff to hf_geoDistance(impact,gl_TargetLatLngSafe).
					Print"Diff: " + Diff.
					if Diff < change {Set change to Diff.}
					If ((Diff < 1000) or (Diff > change))and (sv_Stage1_dV < ship:velocity:orbit:mag){
						Wait 1.
						Break.
					}
				}
		}
		Lock Throttle to 0.
	
	//Reference information	
		Print "MECO and Release: " + (TIME:SECONDS - LOtime).
		Print "Mass:"+ ship:mass.//RTLS 208 tonnes, ASDS 190 tonnes
		Print "Speed: " + ship:airspeed.
		Print "orbit speed: " + ship:velocity:orbit:mag.

	//stage
		SET NAVMODE TO "Orbit".
		Stage.//Release first stage
		If (LndMode < 2) {
			Set runmode to 3.
			Print "Boostback Phase".
		} Else{
			Set runmode to 4.
			Print "Droneship Phase".
			Set impactData to ff_impact_UTs(). //orbit only impact time in UT
			Print ff_ground_track(impactData["time"]). //GeoCord rotation adjusted
			Set gl_TargetLatLng to target:GEOPOSITION. // Landing Pad Coords
			Set gl_TargetLatLngBoost to target:GEOPOSITION. // Same as above as no need to provide extra safety
		}
		RCS on.
		Local englist is List().
		LIST ENGINES IN engList. 
		FOR eng IN engList {  
			IF eng:TAG ="1DC" { 
				eng:activate. 
				//Print "Engine". 
			}
			IF eng:TAG ="1DEC" { 
				eng:shutdown. 
				//Print "Engine". 
			}
			IF eng:TAG ="1DE" { 
				eng:shutdown. 
				//Print "Engine". 
			}
		}
	}

//Boostback Setup
	if runmode = 3{
	//Allow seperation distance
		wait 3.
		
	//limit the apoapsis on boost back to make more shallow
		Global boost_pitch is 0.
		If ship:apoapsis > 120000{ 
			lock boost_pitch to (120000 -ship:apoapsis)/750.
		}Else{
			Set boost_pitch to 0.
		}
		LOCK Steering TO HEADING(ff_mAngle(hf_geoDir(gl_TargetLatLngBoost, SHIP:GEOPOSITION)), boost_pitch).
		
	//Boost control for flip
		set steeringmanager:maxstoppingtime to 40.
		set steeringmanager:pitchts to (steeringmanager:pitchts * 5).
		set steeringmanager:yawts to (steeringmanager:yawts * 5).
		set steeringmanager:pitchpid:ki to (steeringmanager:pitchpid:ki * 5).
		set steeringmanager:yawpid:ki to (steeringmanager:yawpid:ki * 5).
		Print hf_geoDir(gl_TargetLatLngBoost, SHIP:GEOPOSITION).
		Print gl_TargetLatLng:HEADING.
		Print hf_geoDistance(gl_TargetLatLngBoost, SHIP:GEOPOSITION).
		Print Ship:heading.
		Print Ship:bearing.
		SET SHIP:CONTROL:FORE to 1.0.
		SET SHIP:CONTROL:Yaw to 1.0.
		Wait 8.
		SET SHIP:CONTROL:FORE to 0.
		SET SHIP:CONTROL:Yaw to 0.
		Lock Throttle to 1.
		
	//reset to normal Steering control
		SteeringManager:RESETTODEFAULT().
		SteeringManager:RESETPIDS().

	//Variables Setup
		local burn_lnt is TIME:SECONDS.
		Print "Boostback: " + (TIME:SECONDS - EngineStartTime).
		local change is false. //see if there is an inflection in the distance
		local lastdist is 1000000000. //first test value must be impossibly big to allow one loop
		local calc_dist is 0.
		local diff is 0.
		local freectrl is true. //used to trim the number of engines

	// provide enough time for booster to start flip around
		Wait 5.
		
	//increase to 3 engines
		ff_engineTagOn("1DEC").
		RCS off.
		wait 10.// provide enough time for booster to settle in direction before measuring location of impact point
		
	//Lock Variables Setup
		lock impactData to ff_impact_UTs(). //orbit only impact time in UT
		lock impact to ff_ground_track(impactData["time"]).  //GeoCord rotation adjusted
		
	//Checking loop
		until change = True {
			If ship:apoapsis < 120000{ //limit the apoapsis on boost back to make more shallow
				unlock boost_pitch.
				Lock Steering TO ff_getSteeringBoost(gl_TargetLatLngBoost, impact).//, boost_pitch).// * ANGLEAXIS(boost_pitch,SHIP:FACING:STARVECTOR).//* v(tan(boost_pitch),0,0). //+ R(boost_pitch,0,0).
			}
			local northPole is latlng(90,0).
			local head is mod(360 - northPole:bearing,360). //navball heading (read only)
			Set ground to ff_ground_track(impactData["time"]). //GeoCord rotation adjusted
			Set Diff to hf_geoDistance(ground,gl_TargetLatLngBoost). //Distance between impact point and target
			//Print "Diff:" + Diff. //DEBUG

	// catches when apoaps is still above 120km
			if (diff < (150000)) and freectrl{
				Lock Steering TO ff_getSteeringBoost(gl_TargetLatLngBoost, impact).
			}

	// Stops update potential errors if distance too big 
			if (diff > (60000)){
				Set lastdist to 1000000.
			}

	//reduce to one engine allow more accurate shutoff
			if (diff < (20000)) {
				Print "Triming shutdown".
				Print "Diff:" + Diff.
				Lock Throttle to 0.4.
				ff_engineTagOff("1DEC").
				set freectrl to false.
				set final_ster to ship:facing:vector. //maintain current alignment
				Lock steering to final_ster.
			}

	//Check for inside range
			if (diff < (dist_trim)) {
				Set change to true.
				print "exit loop dist".
				break.
			}	

	//Check for inflection point (hopefully is not used)
			if (diff < lastdist) and (diff > dist_trim){
				Set lastdist to Diff.
			} else{
				Set change to true.
				print "exit loop change".
				break.
			}

	//The following ensure the target spot not will not be burnt passed.
			if (head > 315) and (head < 45){// check for north quarter
				if ground:lat > gl_TargetLatLngBoost:lat{
					print "exit loop lat".
					print ground:lat.
					print gl_TargetLatLngBoost:lat.
					Break.
				}
			}
			if (head > 45) and (head < 135){// check for east quarter
				if ground:lng > gl_TargetLatLngBoost:lng{
					print "exit loop lng".
					print ground:lng.
					print gl_TargetLatLngBoost:lng.
					Break.
				}
			}
			if (head > 135) and (head < 225){// check for south quarter
				if ground:lat < gl_TargetLatLngBoost:lat{
					print "exit loop lat".
					print ground:lat.
					print gl_TargetLatLngBoost:lat.
					Break.
				}
			}
			if (head > 225) and (head < 315){// check for west quarter
				if ground:lng < gl_TargetLatLngBoost:lng{
					Set change to true.
					print "exit loop lng".
					print ground:lng.
					print gl_TargetLatLngBoost:lng.
					break.
				}
			}
	//DEBUG
			//Print head.
			//Print ground:lng.
			//Print gl_TargetLatLngBoost:lng.
			//Print boost_pitch.

			wait 0.001.

			set vd2 to vecdraw(v(0,0,0), gl_TargetLatLngBoost:position:vec, blue, "Target", 1.0, true, 0.2).
			set vd3 to vecdraw(v(0,0,0), SHIP:GEOPOSITION:position:vec, green, "shadow", 1.0, true, 0.2).
		}

	//Engine Stop	
		Lock Throttle to 0.

	//DEBUG and reference
		Set impactData to ff_impact_UTs().//orbit only impact time in UT
		Print ff_ground_track(impactData["time"]).
		Print "Boostback End: " + (TIME:SECONDS - EngineStartTime).
		Print "Diff:" + hf_geoDistance(ground,gl_TargetLatLngBoost).
		
		RCS on.

	//Allow movement to settle and debug printed values
		wait 15.
		LOCK Steering TO r(up:pitch,up:yaw,facing:roll). // pitch straight up to start pitch over to retro grade until apoapsis

	//allow movement to settle
		wait 5.
		Set runmode to 4.
	}

//Re-entry burn

	if runmode = 4{
		
	//Change controls for big movements to orient in space
		Set SteeringManager:PITCHTORQUEADJUST to 50.
		Set SteeringManager:YAWTORQUEADJUST to 50.
		Set SteeringManager:ROLLTORQUEADJUST to 1.

		lock L_impact to ff_Last_impact(radarOffset + grndOffset).
		Set impactData to ff_impact_UTs().//orbit only impact time in UT
		Print "Diff:" + hf_geoDistance(ff_ground_track(impactData["time"]),gl_TargetLatLngBoost). //see were the impact point difference is at start of runmode
		
	//set up steering
		set ster TO r(up:pitch,up:yaw,facing:roll). //point stright up, called a second time incase runmode 3 is bypassed.
		lock Steering to ster.
		
	//Coasting phase orientation	
		If (LndMode < 2) {
			until ship:verticalspeed < -200 {
				wait 1.
			}
		} Else{
			lock ster to -ship:velocity:surface.
		}

		Print "Re-entry prep and landing point: " + (TIME:SECONDS - EngineStartTime).
		Print hf_geoDistance(gl_TargetLatLng, SHIP:GEOPOSITION).//see were the impact point difference is at start oif runmode

		Set impactData to ff_impact_UTs().//orbit only impact time in UT
		Print "Diff:" + hf_geoDistance(ff_ground_track(impactData["time"]),gl_TargetLatLng).

	//check in atmosphere before deploying
		until (ship:altitude < 140000){
			wait 0.1.
		}

	//deploy grid fins
		Brakes on.

	//set up when the energy builds up enough to start slowing down for the entry burn, or altitude high enough to slow down and reach terminal velocity
		until (ship:altitude < burn_alt){
			set impactData to ff_impact_UTs(1,0).//orbit only impact time in UT (1,0) used on vector drawings
			set impact to ff_ground_track(impactData["time"]).
			set vd1 to vecdraw(v(0,0,0), impact:position:vec, green, "Landing", 1.0, true, 0.25).
			set vd2 to vecdraw(v(0,0,0), gl_TargetLatLng:position:vec, blue, "Target", 1.0, true, 0.25).
			lock ster to -ship:velocity:surface. //lock to retrograde to reduce AOA.
			wait 0.1.
		}

	//DEBUG and Check
		Print "Booster entry burn:"+ (TIME:SECONDS - EngineStartTime).
		Print "Start Airspeed:" + ship:airspeed.
		Print "Start Altitude: " + ship:altitude.
		set impactData to ff_impact_UTs(1,0). //orbit only impact time in UT (1,0) used on vector drawings
		set impact to ff_ground_track(impactData["time"]).
		Print "Diff:" + hf_geoDistance(ff_ground_track(impactData["time"]),gl_TargetLatLng).

	//Change control authourity
		Set SteeringManager:PITCHTORQUEADJUST to 0.01. //was 0.01
		Set SteeringManager:YAWTORQUEADJUST to 0.01. //was 0.01
		Set SteeringManager:ROLLTORQUEADJUST to 0.001. //was 0.01

	//Start the burn
		Lock Throttle to 1.
		set startburn to TIME:SECONDS.

	//G-force limiting
		wait 3.
	
	//increase to 3 engines
		ff_engineTagOn("1DEC").
	
	//check for minimum conditions for stopping the entry burn
		Until (ship:mass < burn_stp) or (ship:airspeed < burn_stps){ //check for max entry burn time, energy, or stop if not enough fuel left to land.
			set impactData to ff_impact_UTs(1,0). //orbit only impact time in UT (1,0) used on vector drawings
			set impact to ff_ground_track(impactData["time"]).
			set vd1 to vecdraw(v(0,0,0), impact:position:vec, green, "Landing", 1.0, true, 0.25).
			set vd2 to vecdraw(v(0,0,0), gl_TargetLatLng:position:vec, blue, "Target", 1.0, true, 0.25).
			wait 0.1.
		}

	//Reduce to one engine allow more accurate shutoff
		ff_engineTagOff("1DEC").
		wait 2.
		Lock throttle to 0.

	//DEBUG and Check
		Print "Booster entry burn end:"+ (TIME:SECONDS - EngineStartTime).
		Print "Finish Airspeed:" + ship:airspeed.
		Print "Finish Altitude: " + ship:altitude.
		Print "Finsh Calc:" + (((ship:airspeed)^3)/ship:altitude).
		set impactData to ff_impact_UTs(1,0). //orbit only impact time in UT (1,0) used on vector drawings
		set impact to ff_ground_track(impactData["time"]).
		set vd1 to vecdraw(v(0,0,0), impact:position:vec, green, "Landing", 1.0, true, 0.25).
		set vd2 to vecdraw(v(0,0,0), gl_TargetLatLng:position:vec, blue, "Target", 1.0, true, 0.25).

		Set runmode to 5.
	}

//Landing Glide

		
	if runmode = 5{
		
		SET CONFIG:IPU to 500.//increase computation
		lock trueRadar to alt:radar + radarOffset.			// Offset radar to get distance from gear to ground
		lock g to constant:g * body:mass / body:radius^2.		// Gravity (m/s^2)
		lock pitch to 90 - vectorangle(ship:up:forevector, ship:facing:forevector).
		lock maxDecel to abs(((ship:availablethrust / ship:mass) - g)*(sin(pitch))).	// Maximum deceleration possible (m/s^2), the sin pitch is an offset for the current angle.
		lock stopDist to ship:verticalspeed^2 / (2 * maxDecel).		// The distance the burn will require
		lock idealThrottle to (stopDist / (trueRadar-Stop_trim)).	// Throttle required for perfect hoverslam, the stop_trim is because we want to actually land so need to target slightly under surface
		lock impactData to ff_impact_UTs(1,0). //orbit only impact time in UT (1,0) used on vector drawings
		//lock impact to ff_ground_track(impactData["time"]).
		
		set mheading to 0.
		set mpitch to 0.//start at an angle this may need to change to ASDS
		set dist_offset to 100000.
		Set ster to -ship:velocity:surface. //lock to retrograde to reduce AOA.	
		lock Steering to ster. 
		set TimeOnTgt to 100.
		RCS off.
		
		///First part of glide settings (earth rotation still counts)

		//Change control authourity
		Set SteeringManager:PITCHTORQUEADJUST to 50.   // full torque for the first 10 s
		Set SteeringManager:YAWTORQUEADJUST to 50.
		set glideT0 to time:seconds.

		set steeringmanager:maxstoppingtime to 30. // was 10

// PID setup: starts off leaning about 10 deg toward the target while the PID responds

		set northPID to PIDLOOP(8, 0.15, 0.05, -15, 15).   // output is sideways push in m/s^2
		set eastPID to PIDLOOP(8, 0.15, 0.05, -15, 15). //(5, 0.3, 0, -15, 15).
		lock steering to ster.

		local aoaTilt is 15 * constant:degtorad.                                    // starting lean
		local aoaAuth is (ship:availablethrust * landFrac - ship:q * 101.325 * 25) / ship:mass * constant:degtorad.
		local aoaPush is aoaTilt * aoaAuth.                                         // sideways push in m/s^2 that gives that lean
		local aoaDir is vxcl(up:vector, gl_TargetLatLngSafe:altitudeposition(0)):normalized.
		set northPID:setpoint to -aoaPush * vdot(aoaDir, heading(0,0):vector).      // setpoint sets the starting output
		set eastPID:setpoint to -aoaPush * vdot(aoaDir, heading(90,0):vector).

	//high altitude glide and fixed attitude for braking
		until (trueRadar < 6000) {//or ( dist_offset < 100){ //set at 25000 or when landing point is within 100m

			// if time:seconds - glideT0 > 10 and steeringmanager:pitchtorqueadjust > 1 {
			// 	Set SteeringManager:PITCHTORQUEADJUST to 1.
			// 	Set SteeringManager:YAWTORQUEADJUST to 1.
			// }

			if (LndMode > 1){
				Print "ASDS Tgt".			
			}else{
				Print "RTLS Tgt".
			}

			If (LndMode > 1){
				//Set gl_TargetLatLng to target:GEOPOSITION.
				set grndOffset to gl_TargetLatLngSafe:TERRAINHEIGHT.//inverse if over ocean
				Print grndOffset.
			}
			local velVector is -ship:velocity:surface.
			Print "AOA: " +vang(SHIP:FACING:FOREVECTOR, velVector).
			//set ster to heading(ff_srfretrogradehdg() + mheading, ff_srfretrogradepitch()-20).//make pitch surface retrograde - minus a fixed amount to ensure speed is bleed off
			set ster to ff_pidSteer(gl_TargetLatLng, trueRadar, false).
			set dist_offset to hf_geoDistance(gl_TargetLatLngSafe,L_impact).

	//DEBUG
			Print "trueRadar: "+trueRadar.
			Print "maxDecel: "+maxDecel.
			Print L_impact.
			Print gl_TargetLatLngSafe.
			Print stopDist.
			Print idealThrottle.
			set vd1 to 0.
			set vd2 to vecdraw(v(0,0,0), gl_TargetLatLngSafe:ALTITUDEPOSITION(0):vec, blue, "Target", 1.0, true, 0.2).
			set vd3 to vecdraw(v(0,0,0), SHIP:GEOPOSITION:position:vec, yellow, "shadow", 1.0, true, 0.2).
			set vd4 to vecdraw(v(0,0,0), L_impact:ALTITUDEPOSITION(0):vec, red, "L_Landing", 1.0, true, 0.2).
			//set vd5 to vecdraw(v(0,0,0), L_impactLong["Geo"]:ALTITUDEPOSITION(0):vec, green, "L_Landing_Long", 1.0, true, 0.2).			
			//LOG MISSIONTIME + "," + ship:altitude + "," + airSpeed + "," + Groundspeed + "," + verticalSpeed + "," + pitch + hf_geoDistance(SHIP:GEOPOSITION,gl_TargetLatLng) + "," + ship:mass + "," + ship:availableThrust TO "0:/dataoutput.csv".
			wait 0.15.
		}
		//DATA LOGGER
		IF EXISTS("0:/f91_burn.csv") { DELETEPATH("0:/f91_burn.csv"). }
		LOG "time_s,radar_m,vspeed_ms,speed_ms,mass_t,throttle,avail_kN,thrust_kN,stopDist_m,maxDecel_ms2,idealThr,burnStop_m,target_err_m" TO "0:/f91_burn.csv".

				
		until ff_burnStopAlt(trueRadar, ship:availablethrust * landFrac, landIsp, landCdA, landSpool) < 10 {
			//CRS-11 4.5km and 305 m/s at 07:10 mm:ss
			//AX-2 4000 and 345 m/s at 07:17

			If (LndMode > 1){
				//Set gl_TargetLatLng to target:GEOPOSITION.
				set grndOffset to gl_TargetLatLngSafe:TERRAINHEIGHT.//inverse if over ocean
				Print grndOffset.
			}

			if (LndMode > 1){	
				Print "ASDS Tgt".	
			}else{

				Print "RTLS Tgt".
			}

			set downrange to hf_geoDistance(SHIP:GEOPOSITION, gl_TargetLatLngSafe).
			Set TimeOnTgt to downrange/ship:Groundspeed.
			Print gl_TargetLatLngSafe:distance.

			Print "med".
			Print "trueRadar: " + trueRadar.
			Print "maxDecel: " + maxDecel.
			Print "Stop Dist: " + stopDist.
			Print TimeOnTgt.
			Print (impactData["time"]-time:seconds).
			Print TimeOnTgt-(impactData["time"]-time:seconds).

			Print "trueRadar: "+ trueRadar.
			Print "maxDecel: "+ maxDecel.
			Print "stopDist:" + stopDist.
			Print "Pitch:" + Pitch.
			Print "idealThrottle: " + idealThrottle.
			Print "Head" + gl_TargetLatLngSafe:HEADING.
			Print "AltstopDist: " + AltstopDist.
			Print "Downrange: " + downrange.
			Print overshoot.
			Print TimeOnTgt.
			Print (impactData["time"]-time:seconds).
			Print TimeOnTgt-(impactData["time"]-time:seconds).

			set vd2 to vecdraw(v(0,0,0), gl_TargetLatLngSafe:ALTITUDEPOSITION(0):vec, blue, "Target", 1.0, true, 0.2).
			set vd3 to vecdraw(v(0,0,0), SHIP:GEOPOSITION:position:vec, yellow, "shadow", 1.0, true, 0.2).
			set vd4 to vecdraw(v(0,0,0), L_impact:ALTITUDEPOSITION(0):vec, red, "L_Landing", 1.0, true, 0.2).
			
			LOG (round(time:seconds,2)) + "," + round(trueRadar,1) + "," + round(ship:verticalspeed,1) + "," + round(ship:velocity:surface:mag,1) + "," + round(ship:mass,2) + "," + round(throttle,3) + "," + round(ship:availablethrust,0) + "," + round(ship:thrust,0) + "," + round(stopDist,1) + "," + round(maxDecel,2) + "," + round(idealThrottle,3) + "," + round(ff_burnStopAlt(trueRadar, ship:availablethrust*landFrac, landIsp, landCdA, landSpool),1) + "," + round(hf_geoDistance(SHIP:GEOPOSITION, gl_TargetLatLngSafe),1) TO "0:/f91_burn.csv".

			wait 0.1.
		}
		unlock impactData.
		Set runmode to 6.
	}

 

//Landing burn
lock steering to ster.
	if runmode = 6{
		lock L_impact to ff_Last_impact(radarOffset + grndOffset).
		//Global throt_lim is 0.9.
		Print "Booster landing burn:"+ (TIME:SECONDS - EngineStartTime).

		set counter to 0.
		set fullthrust to 0.

		lock shipAoA to VANG(SHIP:FACING:FOREVECTOR,VXCL(SHIP:FACING:STARVECTOR,-SHIP:VELOCITY:SURFACE)).
		lock throttle to ff_landThrottle(trueRadar).
		//lock Throttle to min(max(0.1,idealThrottle),throt_lim).//ensure engine does not turn off

		until (0 > trueRadar) or (Ship:Status = "LANDED") or (ship:verticalspeed > 0) {
			set ster to ff_pidSteer(gl_TargetLatLng, trueRadar, true).
			Set faltm to ff_AtmFall(radarOffset + grndOffset).


			/// AIRSPEED BASED CODE
			If (airspeed < 350) and counter = 0{
				set counter to 1.
			}
			If (airspeed < 190) and counter = 1{
				set counter to 2.
			}
			If (airspeed < 190){ // Steering inputs from engine is main controller (~190 m/s)
				Print "Engine Main Steering".
			}

			Print "mheading: " + mheading.

			set downrange to hf_geoDistance(SHIP:GEOPOSITION, gl_TargetLatLng).
			Set TimeOnTgt to downrange/ship:Groundspeed.

			Print min(1, sqrt(shipAoA)*ship:Q).
			Print gl_TargetLatLng:distance.
			
			
			/// THREE ENGINE MONITORING CODE
			If (idealThrottle > 1.3) and ((Ship:Q <0.5) or (faltm["fallTime"] < 6)) and (trueRadar > (200 + grndOffset)){
				//start outter engines
				ff_engineTagOn("1DEC").
				Print "outter engines start".
				set throt to 1. //needs to be one to start outter engines.
				lock throttle to throt. //temporary while engines start up				
				set fullthrust to 1.
				wait 1.0.//ensures engines actually start
			}


			/// HEIGHT BASED CODE
			If (trueRadar > (1500)){
				//local dist is hf_geoDistance(ff_ground_track(impactData["time"]),gl_TargetLatLng).
				//Set throt_lim to (idealThrottle*0.9).
				Print "Limited".
			} Else	If (trueRadar < (1500)) { // under 1500m full throttle range
				//Set throt_lim to 1.
				Print "unlimited".
			}
			if (ship:verticalspeed > (Up_trim/2)) or (Leg_trim > trueRadar){ ////CRS-11 0.3km and 70 m/s at 07:34 mm:ss
				Gear on.
			}
			// if ((faltm["fallTime"]/sin(pitch) < 3) and (faltm["fallTime"]/sin(pitch) > 2) ) or ((trueRadar < 300) and (trueRadar > 25)) { //cancel out ground speed when within 4 seconds of landing
			// 	Print "Locked retro pitch".
			} 
			if ((faltm["fallTime"]/sin(pitch) < 2) and trueRadar > 25) or ((trueRadar > 25) and (trueRadar < 100)){ //cancel out all ground speed when under 2 seconds of touchdown
				set ster to heading(ff_srfretrogradehdg(), ff_srfretrogradepitch()).//make pitch surface retrograde
				Print "Locked retro".
			} 
			If (trueRadar < 25) { // under 25m stop just point straight up.
				set ster to lookdirup(up:vector, ship:facing:topvector).
				Print "Locked 25".
			}
			if (idealThrottle > 0.2) and (idealThrottle < 0.4){
				//Set throt_lim to 0.75.
			}
			if idealThrottle < 0.35{ //was 0.2
				ff_engineTagOff("1DEC").
				//Set throt_lim to 1.
				set fullthrust to 0.
				Print "outter shutdown".
			}
			//set vd1 to vecdraw(v(0,0,0), impact:position:vec, green, "Landing", 1.0, true, 0.2).
			set vd2 to vecdraw(v(0,0,0), gl_TargetLatLng:ALTITUDEPOSITION(0):vec, blue, "Target", 1.0, true, 0.2).
			set vd3 to vecdraw(v(0,0,0), SHIP:GEOPOSITION:position:vec, yellow, "shadow", 1.0, true, 0.2).
			set vd4 to vecdraw(v(0,0,0), L_impact:ALTITUDEPOSITION(0):vec, red, "L_Landing", 1.0, true, 0.2).
			Print "trueRadar: "+trueRadar.
			Print "maxDecel: "+maxDecel.
			Print "stopDist "+stopDist.
			Print "Pitch " +Pitch.
			Print sin(pitch).
			Print "idealthrott " +idealThrottle.
			//Print "throt_lim "+throt_lim.
			Print "Impact T: " + faltm["fallTime"].
			Print "Impact Sp: " + faltm["fallVel"].
			Print "Groundspeed" + ship:Groundspeed.
			Print "Ground prop" +(verticalspeed / ship:Groundspeed).
			Print "Downrange: " + downrange.
			Print gl_TargetLatLng:distance.
			
			LOG MISSIONTIME + "," + 
			trueRadar + "," + 
			airSpeed + "," + 
			ship:Groundspeed + "," + 
			verticalSpeed + "," + 
			pitch + "," + 
			downrange + "," + 
			ship:mass + "," + 
			ship:availableThrust + ","
			TO "0:/dataoutput.csv".

			wait 0.01.
		}
		LOG "END," + round(time:seconds,2) + "," + ship:status + "," + round(ship:verticalspeed,1) + "," + round(trueRadar,1) TO "0:/f91_burn.csv".
		Lock throttle to 0.	
		Set runmode to 7.
	}
	wait 10.
	Print SHIP:GEOPOSITION.
	Print alt:radar.
	Shutdown. //ends the script


//////////////////////////////////////////////////////////////////////////
///////////////////////FUNCTIONS
///////////////////////////////////////////////////////////////////////////
function ff_pidSteer {
	parameter tgt, hgt, burning, sideArea is 25.
	local nV is heading(0,0):vector.
	local eV is heading(90,0):vector.
	local srfVel is ship:velocity:surface.
	local retro is -srfVel:normalized.
	local tFall is hgt / max(-ship:verticalspeed, 1).
	local reach is 0.88.                         // glide: share of straight-line travel
	local tgo is tFall.
	if burning { set reach to 0.65. set tgo to 2 * tFall. } //was 0.65 to be tuned based on the vessel and the landing conditions.
	set tgo to max(tgo, 3).

	// predicted miss from the pad, in metres
	local miss is vxcl(up:vector, -tgt:altitudeposition(0) + srfVel * tFall * reach).

	// PIDs: miss in, sideways push out
	local pushN is northPID:update(time:seconds, vdot(miss, nV) / tgo^2).
	local pushE is eastPID:update(time:seconds, vdot(miss, eV) / tgo^2).

	// push per degree of tilt: negative = body steers, positive = engine steers
	local bodyF is ship:q * 101.325 * sideArea.  // kN per radian
	local auth is (ship:thrust - bodyF) / ship:mass * constant:degtorad.

	if abs(auth) < 0.005 {
		print "HOLD".
		return lookdirup(retro, facing:topvector).
	}
	local lim is 20.
	if burning { set lim to 10. }
	if auth > 0 and ship:thrust > 1.3 * bodyF { set lim to 12. }
	if auth > 0 { print "ENGINE " + auth. } else { print "BODY " + auth. }

	local side is vxcl(retro, (pushN * nV + pushE * eV) * (1 / auth)).
	if side:mag < 0.01 { return lookdirup(retro, facing:topvector). }

	print "req_lean " + round(min(lim, side:mag),1) + " pushN " + round(pushN,2) + " pushE " + round(pushE,2) + " auth " + round(auth,3) + " lim " + round(lim,1) + " tgo " + round(tgo,1) + " miss " + round(miss:mag,0).
	print " angleErr " + round(steeringmanager:angleerror,1).

	return lookdirup(retro + tan(min(lim, side:mag)) * side:normalized, facing:topvector).
}


function hf_geoDistanceCur { // Distance between to points takes into account lattitude and curvature
	parameter geo1.
	parameter geo2.
	
	set deltalat to abs(geo2:lat - geo1:lat).
	set deltalng to abs(geo2:lng - geo1:lng).
	
	set body_circumference to 2 * constant:pi * body:radius.

	return body_circumference / 360 * sqrt(deltalat^2 + cos(lat2)^2 * deltalng^2).
}

 
function hf_geoDirCur { // compass angle taking into account the curvature of the earth
	parameter gs_p1, gs_p2. //(point1,point2). 
	//Need to ensure converted to radians 
	//TODO Test if this still works in degrees
	Set P1Lat to gs_p1:lat * constant:DegtoRad.
	Set P2Lat to gs_p2:lat * constant:DegtoRad.
	Set P1Lng to gs_p1:lng * constant:DegtoRad.
	Set P2Lng to gs_p2:lng * constant:DegtoRad.

	set resultA to (cos(P1Lat)*sin(P2Lat)) -(sin(P1Lat)*cos(P2Lat)*cos(P2Lng-P1Lng)).
	set resultB to sin(P2Lng-P1Lng)*cos(P2Lat).
	set result to  arctan2(resultA, resultB).// this is the intial bearing formula go to www.moveable-type.co.uk for more informationn

return result.
}

function hf_geoVelSplit{ // returns the surface velocity of ship in lat and long

	set north_vector to heading(0,0):vector.
	set east_vector to heading(90,0):vector.

	set vel_lat to vxcl(vcrs(SHIP:UP:VECTOR,north_vector), SHIP:velocity:surface).
	set vel_lng to vxcl(vcrs(SHIP:UP:VECTOR,east_vector), SHIP:velocity:surface).
	
	Return list(vel_lat, vel_lng).
}

FUNCTION hf_mAngleInv{
PARAMETER a.
  SET a TO a + 180.
  RETURN MOD(a,360).
  
}


function getSteeringTrans { //possible use for landing under engines when atmosphere has big impact
	Parameter aoa, tgt, impact, ratio, offset is 0.
    local errorVector is (impact:POSITION - tgt:ALTITUDEPOSITION(max(tgt:TERRAINHEIGHT + offset, 0))).
    local velVector is -ship:velocity:surface.
    local result1 is velVector + errorVector.
	local result2 is velVector - errorVector.

    if vang(result1, velVector) > aoa {
        set result1 to velVector:normalized + tan(aoa) * errorVector:normalized. //Atmosphere result
    }
	if vang(result2, velVector) > aoa {
        set result2 to velVector:normalized - tan(aoa) * errorVector:normalized.
    }

	local result is (result1*ratio) + (result2).

    return lookDirUp(result, facing:topvector).
}

function getSteeringEngine { //possible use for landing under engines when atmosphere has small impact
	Parameter  aoa, tgt, impact, offset is 0.
    local errorVector is (impact:POSITION - tgt:ALTITUDEPOSITION(max(tgt:TERRAINHEIGHT + offset, 0))).
    local velVector is -ship:velocity:surface.
    local result is velVector - errorVector.

    if vang(result, velVector) > aoa {
        set result to velVector:normalized - tan(aoa) * errorVector:normalized.
    }
    return lookDirUp(result, facing:topvector).
}

function getSteering {
	Parameter aoa, tgt, impact, offset is 0.
    local errorVector is (impact:POSITION - tgt:ALTITUDEPOSITION(max(tgt:TERRAINHEIGHT + offset, 0))).
    local velVector is -ship:velocity:surface.
    local result is velVector + errorVector.

    if vang(result, velVector) > aoa {
        set result to velVector:normalized + tan(aoa) * errorVector:normalized.
    }
    return lookDirUp(result, facing:topvector).
}

function getSteeringEngineStop { //possible use for landing under engines when at very end to cancel out gound movement
	Parameter aoa.
    local errorVector is (ship:POSITION - SHIP:GEOPOSITION:ALTITUDEPOSITION(max(SHIP:GEOPOSITION:TERRAINHEIGHT, 0))).
	set horizontalVel to vxcl(up:vector, velocity:surface).
    local velVector is -ship:velocity:surface - (horizontalVel*1.5).//1.25
    local result is velVector + (errorVector).
	
    if vang(result, velVector) > aoa {
        set result to velVector:normalized + tan(aoa) * errorVector:normalized.
    }
    return lookDirUp(result, facing:topvector).
}


function ff_centre_engine_A{
	Local englist is List().
	LIST ENGINES IN engList. 
	FOR eng IN engList { 
		IF eng:TAG ="1DC" { 
			if eng:ALLOWRESTART{
				eng:activate. 
				//Print "Engine". 
			}
		}
	}
}


FUNCTION ff_landing {
	set runmode to "LANDING".
	toggle AG9.	
	reset_controls().
	RCS on.	
	set targethead to ff_srfretrogradehdg.
	set targetpitch to ff_srfretrogradepitch.
	lock Steering to heading(masterhead,masterpitch).
	set throttin to 1.
	set thrott to throttin.
	set info to "Landing burn start".
	wait 0.5.
	lock burndist1 to ship:velocity:surface:mag ^ 2 / (2 * (MerlinSLthrust/ship:mass - gravity_acceleration)).
	
	until (ship:status = "LANDED" or ship:verticalspeed > -1) { //until ship is on the surface or starts ascending up
		//THORTTLE CONTROL
		
		set delta1Alt to trues_Alt - burndist1.
		wait 0.01.
		set delta2Alt to trues_Alt - burndist1.
		if(delta2Alt < 3) { //if distance to stop is GREATER than altitude
			set throttin to 1.
		} else { //if distance to stop is smaller than altitude
			if (delta2Alt > 20) { //if distance to stop is much smaller than altitude
				set throttin to throttin - 0.1.
			} else { //if distance to stop is slightly smaller than altitude
				if (delta2Alt > delta1alt) { //if difference between distance to stop and altitude increases
					set throttin to throttin - 0.1.
				} else { //if difference between distance to stop and altitude decreases
					set throttin to throttin + 0.1.
				}
			}
		}	

		//ORIENTATION CONTROL
		if(abs(ship:verticalspeed) >= 150) { //if ships velocity > 150m/s, it locks Steering to srfretrograde
			set targethead to ff_srfretrogradehdg.
			set targetpitch to ff_srfretrogradepitch.
		} else if(abs(ship:verticalspeed) > 75 and abs(ship:verticalspeed) < 150) { //if ships velocity is between 50 and 150m/s, it controls pitch and head to reach as close to the target as possible
			//HEADING CONTROL		
			set distlat to dglattom(impactcoordinates():lat - targetcoordinates:lat).
			set distlng to dglngtom(impactcoordinates():lng - targetcoordinates:lng, targetcoordinates:lat).
		
			set alpha to arctan(distlat/distlng).
		
			if(impactcoordinates():lat > targetcoordinates:lat) {
				if(impactcoordinates():lng < targetcoordinates:lng) {
					set targethead to 270 + alpha.
				} else {
					set targethead to 90 - alpha.
				}
			} else {
				if(impactcoordinates():lng < targetcoordinates:lng) {
					set targethead to 270 - alpha.
				} else {
					set targethead to 90 + alpha.
				}
			}
			set targethead to targethead + 180.
		
			//PITCH CONTROL
			set srfdist1 to srfdisterror.
			wait 0.01.
			set srfdist2 to srfdisterror.
		
			if(srfdist2 > 50) {
				set targetpitch to 75.
			} else if (srfdist2 < 1) {
				lock Steering to srfretrograde.
			} else {
				set approachspeed to (srfdist1 - srfdist2)/0.01.
				set timetotarget to srfdist2/max(approachspeed,0.01).
				set impacttime to abs(truealt/ship:verticalspeed).			
				if(timetotarget < impacttime) {
					set targetpitch to targetpitch - 0.4.
				} else {
					set targetpitch to targetpitch + 0.4.
				}
			}			
			set targetpitch to max(75,min(targetpitch,90)).		
			
		} else {
			if(not gear) {
				gear on.
				set info to "Landing legs deployed".
			}
			set targethead to ff_srfretrogradehdg.
			set targetpitch to ff_srfretrogradepitch.
		}
		
		set thrott to max(min(throttin,1),0.1).		
		
		set masterhead to mod(targethead,360).
		set masterpitch to targetpitch.
	}
	
	set thrott to 0.	
	set info to "The Falcon has landed!".
	wait 1.
	set telemetry to false.
}


FUNCTION dglngtom {
	PARAMETER lng.
	PARAMETER lat.
	
	return abs(body_circumference * lng * cos(lat) / 360).	
}

FUNCTION dglattom {
	PARAMETER lat.
	return abs(body_circumference * lat / 360).
}


FUNCTION mlngtodg {
	PARAMETER dist.
	PARAMETER lat.
	
	return 360 * dist / (body_circumference * cos(lat)).
}

FUNCTION impactcoordinates {
	if(addons:tr:hasimpact) {
		return addons:tr:impactpos.
	} else {
		return ship:geoposition.
	}
}


FUNCTION headingtopolarvec {
	PARAMETER head.
	PARAMETER pitch.
	
	local magnitude to 90 - pitch.
	
	local xc to magnitude * sin(head).
	local yc to magnitude * cos(head).
	
	local Vc to V(xc,yc,0).
	
	return Vc.
}

FUNCTION polarvectoheading {
	PARAMETER Vec2D.
	
	local xc to Vec2D:x.
	local yc to Vec2D:y.
	
	local magnitude to sqrt(xc^2 + yc^2).
	local pitch to 90 - magnitude.
	
	local thetaprim to arctan(abs(xc/yc)).
	
	if(xc >= 0 and yc >= 0) {
		local theta to thetaprim.
		return list(theta,pitch).
	} else if (xc > 0 and yc < 0) {
		local theta to 180 - thetaprim.
		return list(theta,pitch).
	} else if (xc < 0 and yc < 0) {
		local theta to 180 + thetaprim.
		return list(theta,pitch).
	} else {
		local theta to 360 - thetaprim.
		return list(theta,pitch).
	}
}