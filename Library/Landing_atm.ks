
//Credits:own

// NEEDS (load these in the calling script): Util_Engine, Util_Vessel, Util_Orbit, Util_Landing
///////////////////////////////////////////////////////////////////////////////////
///// List of functions that can be called externally
///////////////////////////////////////////////////////////////////////////////////

	// local landing_atm is lex(
		// "DO_Burn", ff_DO_Burn@,
		// "SD_Burn", ff_SD_Burn@,
		// "Reentry", ff_Reentry@,
		// "ParaLand", ff_ParaLand@,
		// "burnStopAlt", ff_burnStopAlt@,
		// "AtmFall", ff_AtmFall@,
		// "Last_impact", ff_Last_impact@,
		// "Last_impact_dist", ff_Last_impact_dist@,
		// "Last_impactLong", ff_Last_impactLong@,
		// "srfretrogradepitch", ff_srfretrogradepitch@,
		// "srfretrogradehdg", ff_srfretrogradehdg@,
		// "getSteeringVectors", ff_getSteeringVectors@,
		// "getSteeringBoost", ff_getSteeringBoost@
	// ).
	
////////////////////////////////////////////////////////////////
//File Functions
////////////////////////////////////////////////////////////////

	Function ff_DO_Burn{
	Parameter TarHeight is 30000, rotatetime is 5.
		lock steering to ship:retrograde.
		wait rotatetime.
		until Ship:Periapsis < TarHeight {
			Lock Throttle to 1.
			wait 0.001.
		}
	Lock Throttle to 0.0.
	Print "De-orbit height reached".
	}// End Function

///////////////////////////////////////////////////////////////////////////////////	
	
	Function ff_SD_Burn{

		// Set gr to ((body:mu/((tgtPERad-VerDist)^2)) - ((Horzvel^2)/(tgtPERad-VerDist))). //portion of vehicle acceleration used to counteract gravity as per PEG ascent guidance formula in one second
		
		
		
		
		// until Horzvel <= EndHorzVel {//run the iteration until the ground velocity is 0 or another value if specified
			// Set VerVelStart to VerVel.
			// Set StartMass to StartMass - ff_mdot().
			// Set acc to (ship:availablethrust* 1000)/(StartMass). //the acceleration of the ship in one second
			// Set VertAccel to ((body:mu/((tgtPERad-VerDist)^2)) - ((Horzvel^2)/(tgtPERad-VerDist))). //portion of vehicle acceleration used to counteract gravity as per PEG ascent guidance formula in one second
			// Set VerVel to VerVelStart - abs(VertAccel). // current vertical velocity.
			// Set VerDist to VerDist - ((VerVelStart + VerVel)/2).
			// Set Horzvel to Horzvel - abs(acc).
			// Set dist to dist + Horzvel.
			// Set profiletime to profiletime + 1.
			// Clearscreen.
			// Print acc.
			// Print VertAccel.
			// Print Horzvel.
			// Print VerDist.
			// Print VerVel.
			// Print dist.
			// Print profiletime. // note this is the worst case burn time if a CAB needs to be performed. //Ideally it will be shorter.
			// wait 0.001.
		// } // note this estimates based ona CAB which is the worst case senario, but in reality it should be able to burn for less time than estimated.
	
		
		
		
		
	Lock gr to (ship:orbit:body:mu/ship:obt:body:radius^2)-(ship:orbit:body:mu/((ship:body:atm:height+ship:body:radius)^2)). // avg accelaration experienced
	Set R_min to ship:orbit:periapsis + ship:obt:body:radius.
	Set Sdv to ff_stage_delta_v().
	Set PreMechEngy to - (ship:orbit:body:mu/(2*ship:orbit:semimajoraxis)).//this is in kJ/kg
	Set MechEngyChange to 0.5*Ship:mass*(Sdv*Sdv).
	Set newsma to -(ship:orbit:body:mu/(2*(PreMechEngy-MechEngyChange))).
	Set newsmaEcc to 1 - (R_min /newsma).
	Set CurTA to ff_TAr(Body:Altitude+ship:obt:body:radius,ship:orbit:semimajoraxis,ship:orbit:eccentricity).
	Set AtmTA to ff_TAr(ship:body:atm:height+ship:obt:body:radius,ship:orbit:semimajoraxis,ship:orbit:eccentricity).
	Set TTAtmoUT to ff_TAtimeFromPE(ship:orbit:eccentricity,CurTA) - ff_TAtimeFromPE(ship:orbit:eccentricity,AtmTA) + time:seconds.
	Set newAtmTAUT to ff_TAr(ship:body:atm:height+ship:obt:body:radius, newsma, newsmaEcc) + time:seconds.
	Lock TTAtmo to abs(
						(-verticalspeed + 
							sqrt(
								(
									(verticalspeed^2)-
									(4*-gr*(Body:Altitude - Body:Atm:HEIGHT))
								)
							)
						) 
						/ (2*-gr)
					).

	Lock Throttle to 0.0.
	Print Sdv .
	Print PreMechEngy.//Mean motion constant
	Print MechEngyChange.
	Print newsma.
	Print newsmaEcc.
	Print CurTA.
	Print AtmTA.
	Print TTAtmoUT.
	Print newAtmTAUT.
	Wait 2.
	until TTAtmo - ff_burn_time(Sdv) < 0{
		Clearscreen.
			Print "Height from ATM:" + (abs(gl_baseALTRADAR() - Body:Atm:HEIGHT)).
			Print "Vertical Speed:" + (verticalspeed).
			Print "g:" +(gr).
			Print "Time To ATM:" + (TTAtmo).
			Print "Time To ATMUT:" + (TTAtmoUT).
			Print "Mew Time To ATMUT:" + (newAtmTAUT).
			Print "Burn Time:" +(ff_burn_time(Sdv)).
			Print "Delta V:" +(ff_stage_delta_v()).
			Print "Current TA V:" + CurTA.
			Print "Atmosphere TA:" + AtmTA.
		wait 1.0.
		If Body:Altitude < ship:body:atm:height{
			Break. // break if something has gone wrong to get out of the loop
		}
	}// End Until
	Lock Throttle to gl_TVALMax().
	Set Pitch to -30.	///Intital setup
	LOCK STEERING TO up + R(Pitch,0,0). //move to pitchover angle	
	until Body:Altitude < ship:body:atm:height  {
			//SET PID TO PIDLOOP(KP, KI, KD, MINOUTPUT, MAXOUTPUT).
			Set PIDAngle to PIDLOOP(2, 0.1, 0.5,-0.1,0.1).
			Set PIDAngle:SETPOINT to Ship:periapsis.
			SET dPitch TO PIDAngle:UPDATE(TIME:SECONDS, Ship:periapsis).
			// you can also get the output value later from the PIDLoop object
			// SET OUT TO PID:OUTPUT.
			Set Pitch to max(min(89,(gravPitch + dPitch)),-89). //current pitch setting plus the change from the PID
			WAIT 0.001.
	} //End Until
	Lock Throttle to 0.0.
	lock steering to SHIP:FACING:STARVECTOR. // point side on to jettistion any remaing stages so they don't come back at the craft
	// need to input an if upright condition here instead of wait.
	Wait 5.
	Stage. //remove engine once finshed orbiting
	lock steering to ship:retrograde.//Points back to retrograde for re-entry
	}// End Function

///////////////////////////////////////////////////////////////////////////////////	

	Function ff_Reentry{
	Parameter exit_alt is 15000, maxspeed is 1500, minspeed is 400.
		Lock Throttle to 0.0.
		RCS on.
		lock steering to ship:retrograde.
		until gl_baseALTRADAR() < exit_alt {
			if ship:airspeed > maxspeed{
				Lock Throttle to gl_TVALMax().
			}
			if ship:airspeed < minspeed{
				Lock Throttle to 0.0.
			}
			wait 0.01.
		}//end until
		Lock Throttle to 0.0.
		
	}// End Function

///////////////////////////////////////////////////////////////////////////////////	
	
	Function ff_ParaLand{
	Parameter dep_Alt is 20000.
	Print (gl_baseALTRADAR()).
	//Util_Vessel["R_chutes"]("arm parachute").
	//Util_Vessel["R_chutes"]("disarm parachute").
	//Util_Vessel["R_chutes"]("deploy parachute").
	//Util_Vessel["R_chutes"]("cut chute").
		lock steering to ship:retrograde.
		Lock Throttle to 0.
		until gl_baseALTRADAR() < dep_Alt{
			wait 0.1.
		}
		CHUTESSAFE ON.
		ff_R_chutes("arm parachute"). //used when real chutes is installed
		RCS off.
	}// End Function

///////////////////////////////////////////////////////////////////////////////////	

	function ff_burnStopAlt { // height left over if the burn starts now
	parameter hgt, thr, land. // land = lexicon("isp", s, "cda", m2, "spool", s)
	local spd is -ship:verticalspeed.
	local mss is ship:mass.                                  // t
	local flow is thr / (land["isp"] * 9.80665).                     // t/s
	local dt is 0.5.
	set hgt to hgt - spd * land["spool"].
	until spd <= 0 or hgt < -3000 {
		local rho is 1.225 * constant:e^(-max(hgt,0)/8500).
		local drag is 0.5 * rho * land["cda"] * spd^2 / 1000.         // kN, Cd x area = 10 m2, tune
		set hgt to hgt - spd * dt.
		set spd to spd - ((thr + drag) / mss - 9.81) * dt.
		set mss to mss - flow * dt.
	}
	return hgt.
}

///////////////////////////////////////////////////////////////////////////////////
	
	Function ff_AtmFall{
		parameter offset is 0.
	//Fall Predictions and Variables
		local Grav is body:mu / (ship:Altitude + body:radius)^2.
		local fallTime is ff_quadraticPlus(-Grav/2, -ship:verticalspeed, (alt:radar + offset) - SHIP:GEOPOSITION:TERRAINHEIGHT).//r = r0 + vt - 1/2at^2 ===> Quadratic equiation 1/2*at^2 + bt + c = 0 a= acceleration, b=velocity, c= distance
		local fallVel is abs(ship:verticalspeed) + (Grav*fallTime).//v = u + at
		local disthorz is falltime*ship:velocity:surface.

		local arr is lexicon().
		arr:add ("fallTime", fallTime).
		arr:add ("fallVel", fallVel).
		arr:add ("disthorz", disthorz).
	
		Return(arr).
	}

///////////////////////////////////////////////////////////////////////////////////
	
	function ff_Last_impact { ///Find the co-ordinates where the ship will impact the surface
		Parameter offset is 0, adjust is 1, rel_position is ship:position-ship:body:position.
		local falling is ff_AtmFall(offset).
		local impact_position is (ship:velocity:surface * adjust) * falling["falltime"] + rel_position.
		local impact is hf_convertPosvecToGeocoord(impact_position).
	    return impact.
	}

///////////////////////////////////////////////////////////////////////////////////
	
	function ff_Last_impact_dist { ///Find the co-ordinates where the ship will impact the surface based on a set picth direction distance
		Parameter dist, offset is 0, rel_position is ship:position-ship:body:position.
		local falling is ff_AtmFall(offset).
		Local base_dist is Ship:GroundSpeed * falling["falltime"].//distance over theat time
		Local Base_dist_factor is abs(dist/base_dist).//create a factor to the better calculated distance
		local impact_position is ship:velocity:surface * falling["falltime"]*Base_dist_factor + rel_position.//create a vector based on this with no Yaw (makes unstable)
		local impact is hf_convertPosvecToGeocoord(impact_position). //determine Geocord
	    return impact.
	}

///////////////////////////////////////////////////////////////////////////////////
	
	function ff_Last_impactLong { ///Find the co-ordinates where the ship will impact the surface in atmosphere
		Parameter CoDrag, Area, offset is 0, adjust is 1, rel_position is ship:position-ship:body:position.
		local falling is ff_AtmFall(offset).//get free fall information (no allowance for air resistance so worst case)
		Local s_Alt is ship:Altitude.
		local profiletime is 0.
		local VerVel is Ship:VerticalSpeed.
		local HorzVel is Ship:GroundSpeed.
		local Vel is sqrt((VerVel*VerVel) + (HorzVel*HorzVel)).
		local ang is abs(arcsin(VerVel/Vel)).
		local SMass is ship:mass.
		local Dist is 0.
		local Drag is 0.
		local accDrag is 0.
		local VertAcc is 0.
		local HorzAcc is 0.

		Until (s_Alt =0){
		// find aero force in each vector
			Set Drag to (0.5*CoDrag*Area*(ship:Body:atm:altitudepressure(s_Alt)/ship:Body:atm:altitudepressure(0))*Vel*Vel).
			Set accDrag to Drag/(SMass*1000).
			Set VertAcc to  -9.81 + sin(ang)*accDrag.
			Set HorzAcc to cos(ang)*accDrag.

		//New values
			Set VerVel to min(-100, VerVel + VertAcc).
			Set HorzVel to HorzVel - (HorzAcc).
			Set s_Alt to max(0,s_Alt + VerVel). 
			Set Dist to Dist + HorzVel.
			Set Vel to sqrt((VerVel*VerVel) + (HorzVel*HorzVel)).
			Set ang to abs(arcsin(VerVel/Vel)). 

		//DEBUG	
			// Print "Vel:"+Vel.
			// Print "Vvel:"+VerVel.
			// Print "Hvel:"+Horzvel.
			// Print "VAcc:"+VertAcc.
			// Print "HAcc:"+HorzAcc.
			// Print "Alt:"+s_Alt.
			// Print "Drag:"+Drag.
			// Print "Dragacc:"+accDrag.
			// Print "Dens:"+(ship:Body:atm:altitudepressure(s_Alt)/ship:Body:atm:altitudepressure(0)).
			// Print Profiletime.
			// Print ang.
			// Print Dist.

			Set Profiletime to Profiletime +1.
		}
		local northPole is latlng(90,0).
		local head is mod(180 - northPole:bearing,360). //navball heading (read only) set to 180 instead of 360 due to inverse
		Print "Brng:"+head.
			local arr is lexicon().
		arr:add ("Dist", Dist).
		arr:add ("Geo", ff_GeoConv(Dist/1000, head, ship:latitude, ship:longitude)).
	
		Return(arr).
	}

///////////////////////////////////////////////////////////////////////////////////
	
	function ff_srfretrogradepitch { // identify the surface retorgrade pitch
		set progradepitch to 90 - vectorangle(ship:up:vector, ship:velocity:surface).
		return -progradepitch.
	}

///////////////////////////////////////////////////////////////////////////////////
	
	function ff_srfretrogradehdg {// identify the surface retorgrade heading

	    local trig_x is vdot( heading( 90, 0 ):vector, ship:srfprograde:vector ).
	    local trig_y is vdot( heading(  0, 0 ):vector, ship:srfprograde:vector ).

	    return mod( arctan2( trig_x, trig_y ) +360 + 180, 360 ).
	}

///////////////////////////////////////////////////////////////////////////////////
	
	function ff_getSteeringVectors {
		Parameter tgt, impact. // provided in position format

		local ImpactVector is (SHIP:POSITION - impact). //in 3D
	    local tgtVector is (SHIP:POSITION - tgt). // in 3D
		local gndtgtVector is vxcl(SHIP:UP:Vector, tgtVector). //in Ground plane only
		local gndImpactVector is vxcl(SHIP:UP:Vector, ImpactVector). //in Ground plane only

		Set vec_yaw to vxcl (gndtgtVector,gndImpactVector).//yaw perpendicular to ground (points in ground plane)

		local vertImpactVector is vxcl(vec_yaw, ImpactVector). //in vertical plane only
		local verttgtVector is vxcl(vec_yaw, tgtVector). //in vertical plane only
	
		set ang_pitch to vertImpactVector:mag - verttgtVector:mag.
		Print "vert".
		Print vertImpactVector:mag.
		Print verttgtVector:mag.

		set ang_yaw to -vec_yaw:mag.

		set upwards to ship:up:vector. //skyward
		set forewards to ship:facing:vector. //fore pointing direction of the nose
		set righthor to vcrs(upwards,forewards). //right horizons

	//DEBUG	
		//set vd5 to vecdraw(v(0,0,0), righthor*1000, red, "righthor", 1.0, true, 0.2).
		set vd6 to vecdraw(v(0,0,0), vec_yaw, green, "vec_yaw", 1.0, true, 0.2).

		if VANG(righthor,vec_yaw) < 45{
			set ang_yaw to -ang_yaw.	
		}
	
		local arr is lexicon().
		arr:add ("yaw", ang_yaw).
		arr:add ("pitch", ang_pitch).
		arr:add ("yawVec", vec_yaw).
		arr:add ("pitchVec", gndtgtVector).
	
		Return(arr).
	}

///////////////////////////////////////////////////////////////////////////////////
	
	function ff_getSteeringBoost { //used for boost back burn direction
		Parameter tgt, impact.
	    local errorVector is (impact:position - tgt:position).
	    local velVector is -ship:velocity:surface.
	    local result is ((velVector + errorVector) * -1).
		local result is  result + up:vector.// * pitch).

	    return (lookDirUp(result, up:vector)).
	}

