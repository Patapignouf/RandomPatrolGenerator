//Function to generate vehicle around a position
//Specific parameters for boat
doGenerateVehicleForFOB = 
{
	//Define parameters
	params ["_thisPosition","_thisVehicleList","_thisMinRadius","_thisMaxRadius"];

	_dummyVehicle = "Land_HelipadCircle_F"; // Specific vehicle class which work great with findEmptyPosition
	_vehicleSpawned = [];

	//Define process 
	_shipGoodPosition = [0,0,0];
	{
		//Define current vehicle
		_vehicleClass = _x select 0;
		_isUAV = _x select 1;
		_currentVehicle = objNull;

		switch (true) do {   
			case (_vehicleClass isKindOf "StaticWeapon"):
			{
				_spawnAttempts = 0;
				_vehicleGoodPosition = _thisPosition findEmptyPosition [_thisMinRadius, _thisMaxRadius,_dummyVehicle];
				while {(isNil "_vehicleGoodPosition" || count _vehicleGoodPosition==0) && _spawnAttempts <10} do 
				{
					_vehicleGoodPosition = _thisPosition findEmptyPosition [_thisMinRadius, _thisMaxRadius,_dummyVehicle];
					_spawnAttempts = _spawnAttempts +1;
				};
				if (!isNil "_vehicleGoodPosition" && count _vehicleGoodPosition>0) then 
				{
					diag_log format ["Position to spawn vehicle is not Nil %1",_vehicleGoodPosition];
					_currentVehicle = createVehicle [_vehicleClass, _vehicleGoodPosition , [], 0, "NONE"];
				};
			};
			case (_vehicleClass isKindOf "Tank"); 
			case (_vehicleClass isKindOf "Car"): {
					_kind = "Car";
					_spawnAttempts = 0;
					_vehicleGoodPosition = [_thisPosition, _thisMinRadius, _thisMaxRadius,_vehicleClass] call doFindSpawnPos ;

					if (!isNil "_vehicleGoodPosition" && count _vehicleGoodPosition>0) then 
					{
						diag_log format ["Position to spawn vehicle is not Nil %1",_vehicleGoodPosition];
						_currentVehicle = createVehicle [_vehicleClass, _vehicleGoodPosition , [], 0, "NONE"];
					};
				};   
			case (_vehicleClass isKindOf "Ship"): {
					_kind = "Ship";
					_spawnAttempts = 0;
					//In the specific case of boat, max radius is replaced by 1000 to find water inArea

					_shipShorePosition = ([[[_thisPosition, 2000]], [], { !(_this isFlatEmpty  [-1, -1, -1, -1, 0, true] isEqualTo []) }] call BIS_fnc_randomPos);
					_shipGoodPosition = ([[[_shipShorePosition, 30]], [], { !(_this isFlatEmpty  [-1, -1, -1, -1, 2, false] isEqualTo []) }] call BIS_fnc_randomPos);

					while {([_shipShorePosition , [0,0]] call BIS_fnc_areEqual) && _spawnAttempts <10} do 
					{
						_shipShorePosition = ([[[_thisPosition, 2000]], [], { !(_this isFlatEmpty  [-1, -1, -1, -1, 0, true] isEqualTo []) }] call BIS_fnc_randomPos);
						_shipGoodPosition = ([[[_shipShorePosition, 30]], [], { !(_this isFlatEmpty  [-1, -1, -1, -1, 2, false] isEqualTo []) }] call BIS_fnc_randomPos);
						_spawnAttempts = _spawnAttempts +1;
					};
					if (!isNil "_shipGoodPosition" && count _shipGoodPosition>0 && !([_shipShorePosition , [0,0]] call BIS_fnc_areEqual)) then 
					{
						diag_log format ["Position to spawn vehicle is not Nil %1",_shipGoodPosition];
						_currentVehicle = createVehicle [_vehicleClass, _shipGoodPosition , [], 0, "NONE"];

						//Nudge code from DRO to move boat stuck on beach
						[
							_currentVehicle,
							[
								"Nudge",  
								{  
									_dir = [(_this select 1), (_this select 0)] call BIS_fnc_dirTo;  
									//_nudgePos = [(getPos (_this select 0)), 2, _dir] call dro_extendPos;  
									(_this select 0) setVelocity [(sin _dir)*3, (cos _dir)*3, 0.5];	
								},  
								nil,  
								6,  
								false,  
								false,  
								"",  
								"(_this distance _target < 8) && (vehicle _this == _this)"
							]
						] remoteExec ["addAction", 0, true];

						//Place boat marker
						[["Boats","ColorBlue","hd_pickup_noShadow",_shipGoodPosition, blufor], 'objectGenerator\doGenerateMarker.sqf'] remoteExec ['BIS_fnc_execVM', blufor];	
					};
				};    
			case (_vehicleClass isKindOf "Helicopter"): {
					_kind = "Helicopter";
					_spawnAttempts = 0;
					_vehicleGoodPosition = _thisPosition findEmptyPosition [_thisMinRadius, _thisMaxRadius,_vehicleClass];
					while {(isNil "_vehicleGoodPosition" || count _vehicleGoodPosition==0) && _spawnAttempts <10} do 
					{
						_vehicleGoodPosition = _thisPosition findEmptyPosition [_thisMinRadius, _thisMaxRadius, _vehicleClass];
						_spawnAttempts = _spawnAttempts +1;
					};
					if (!isNil "_vehicleGoodPosition"&& count _vehicleGoodPosition>0) then 
					{
						diag_log format ["Position to spawn chopper is not Nil %1",_vehicleGoodPosition];
						createVehicle ["Land_HelipadCircle_F", _vehicleGoodPosition , [], 0, "NONE"];
						_currentVehicle = createVehicle [_vehicleClass, [_vehicleGoodPosition select 0,_vehicleGoodPosition select 1]  , [], 0, "NONE"];
					};
				};   
			case (_vehicleClass isKindOf "Plane"): 
				{
					if (_isUAV) then 
					{
						_kind = "UAV";

						//UAV spawn is only avalaible for blufor
						_tempPos = [[_thisPosition select 0, _thisPosition select 1],1,60,10,0] call BIS_fnc_findSafePos;
						_tempPos pushBack ((_thisPosition select 2)+1400); //Set 3 dimension position
						_currentUAVArray = [_tempPos, 0, _vehicleClass, blufor] call BIS_fnc_spawnVehicle;
						_currentVehicle = _currentUAVArray select 0;
						_currentUAVGroup = _currentUAVArray select 2;

						//Set waypoint to current pos to the UAV
						_wp = _currentUAVGroup addWaypoint [_tempPos, 0];

						//Set unlimited fuel to the UAV
						[_currentVehicle, 'objectGenerator\setUnlimitedFuel.sqf'] remoteExec ['BIS_fnc_execVM', 0, true];
					};
				};
				default {_kind = "Other";};   
			};
		sleep 2; //Wait vehicle spawn (avoid vehicle crash)

		//Clear vehicle cargo
		clearWeaponCargoGlobal _currentVehicle;
		clearBackpackCargo _currentVehicle;

		//Add ACE keys
		if (isClass (configFile >> "CfgPatches" >> "ace_medical") && !(_vehicleClass isKindOf "StaticWeapon")) then 
		{
			[_currentVehicle] call doAddKeys;
			if (missionNameSpace getVariable ["vehicleLockedDefault", 1] == 1) then 
			{
				_currentVehicle setVehicleLock "LOCKED";
			};
		};

		// hint format ["vehicle faction : %1",(_currentVehicle call BIS_fnc_objectSide)];

		//Feed vehicle list
		if (!isNull _currentVehicle) then 
		{
			_vehicleSpawned pushback _currentVehicle;
		};

		//Generate 3D Icon 
		_vehicleName = getText (configFile >> "cfgVehicles" >> _vehicleClass >> "displayName");
		_vehiclePicture = getText (configFile >> "cfgVehicles" >> _vehicleClass >> "picture");
		[[_vehicleName, (getPos _currentVehicle) vectorAdd [0,0,5],_vehiclePicture , [0,0,1,1]], 'GUI\3DNames\3DTempNames.sqf'] remoteExec ['BIS_fnc_execVM', blufor, true];

	} forEach _thisVehicleList;
	//Generate boat location on map
	if !([_shipGoodPosition , [0,0,0]] call BIS_fnc_areEqual) then 
	{
		[["Boats","ColorBlue","hd_pickup_noShadow",_shipGoodPosition, blufor], 'objectGenerator\doGenerateMarker.sqf'] remoteExec ['BIS_fnc_execVM', 0];	
	};

	//Add flip vehicle interaction
	[
		_vehicleSpawned#0, 
		"Flip Vehicle", 
		"\a3\ui_f\data\IGUI\Cfg\holdactions\holdAction_unloaddevice_ca.paa", 
		"\a3\ui_f\data\IGUI\Cfg\holdactions\holdAction_unloaddevice_ca.paa", 
		"(_this distance _target < 5) && (count crew _target == 0)",		// Condition for the action to be shown
		"_caller distance _target < 5",		// Condition for the action to progress
		{
			// Action start code
		}, 
		{
			// Action on going code
		},  
		{
			// Action successfull code
			params ["_object","_caller","_ID","_objectParams","_progress","_maxProgress"];
			
			[[_object], "engine\doFlipVehicle.sqf"] remoteExec ['BIS_fnc_execVM', 2];

		}, 
		{
			// Action failed code
		}, 
		[],  
		8,
		5, 
		false, 
		false
	] remoteExec ["BIS_fnc_holdActionAdd", 0, true];

	_vehicleSpawned;
};


doIncrementVehicleSpawnCounter =
{
	params [["_income", 1000]];

	//Increment spawn credit counter Vehicle
	bluforVehicleAvalaibleSpawnCounter = missionNamespace getVariable "bluforVehicleAvalaibleSpawn";
	bluforVehicleAvalaibleSpawnCounter = bluforVehicleAvalaibleSpawnCounter + _income;
	missionNamespace setVariable ["bluforVehicleAvalaibleSpawn", bluforVehicleAvalaibleSpawnCounter, true];

	independentVehicleAvalaibleSpawnCounter = missionNamespace getVariable "independentVehicleAvalaibleSpawn";
	independentVehicleAvalaibleSpawnCounter = independentVehicleAvalaibleSpawnCounter + _income;
	missionNamespace setVariable ["independentVehicleAvalaibleSpawn", independentVehicleAvalaibleSpawnCounter, true];

	//Show the counter to blufor and independent
	["scorePos",["Credits earned",format ["+%1", _income] , format ["Total credits : %1", bluforVehicleAvalaibleSpawnCounter]]] remoteExec ['bis_fnc_showNotification', blufor, true]; 
	["scorePos",["Credits earned",format ["+%1", _income] , format ["Total credits : %1", independentVehicleAvalaibleSpawnCounter]]] remoteExec ['bis_fnc_showNotification', independent, true]; 
};

doIncrementAllCredits =
{
	//Vehicle credit increment
	[] call doIncrementVehicleSpawnCounter;

	//Increment
	[[], 
	{
		params ["_unit", "_instigator"];
	 	[] call shopRelatedReward;
	}
	] remoteExec ["spawn", 0]; 

	//Increment fortify credits 
	if (isClass (configFile >> "CfgPatches" >> "ace_medical")) then 
	{
		[west, 20, false] call ace_fortify_fnc_updateBudget;
		[independent, 20, false] call ace_fortify_fnc_updateBudget;
	};
};

doAddKeys = {
	params ["_vehicle"];

	//Setup keys 
	switch ((getnumber (configfile >> "cfgvehicles" >> typeOf _vehicle >> "side")) call bis_fnc_sideType) do
	{
		case blufor:
			{
				_vehicle addItemCargoGlobal ["ACE_key_west", 2];
			};
		case opfor:
			{
				_vehicle addItemCargoGlobal ["ACE_key_east", 2];
			};
		case civilian:
			{
				_vehicle addItemCargoGlobal ["ACE_key_civ", 2];
			};
		case independent:
			{
				_vehicle addItemCargoGlobal ["ACE_key_indp", 2];
			};
		default
			{
				//Side unknown
			};
	};
};


getArmoredType = {
	params ["_className"];

	// Check if the config class exists
	if (isNull (configFile >> "CfgVehicles" >> _className)) exitWith { "Invalid Class" };

	private _config = configFile >> "CfgVehicles" >> _className;
	private _simulation = toLower getText (_config >> "simulation");
	private _editorSubcat = toLower getText (_config >> "editorSubcategory");
	private _displayName = toLower getText (_config >> "displayName");
	private _transportSoldier = getNumber (_config >> "transportSoldier");
	private _lowerClass = toLower _className;

	private _result = "Unknown";

	// 1. Detection of APCs (Armored Personnel Carriers / VTT)
	if (_transportSoldier > 0 || {_editorSubcat find "apc" >= 0} || {_lowerClass find "apc" >= 0} || {_displayName find "apc" >= 0}) then {
		// Exclude heavy tanks or tank destroyers that might have extra passenger seats
		if !(_lowerClass find "mbt" >= 0 || _lowerClass find "rhino" >= 0 || _editorSubcat find "antitank" >= 0) then {
			_result = "APC";
		};
	};

	// 2. Detection of Tank Destroyers (MGS / AT)
	if (_result == "Unknown") then {
		if (
			(_editorSubcat find "antitank" >= 0) || 
			(_editorSubcat find "mgs" >= 0) || 
			(_lowerClass find "rhino" >= 0) || 
			(_lowerClass find "at" >= 0 && _simulation in ["tank", "car"]) ||
			(_displayName find "tank destroyer" >= 0) ||
			(_displayName find "mgs" >= 0)
		) then {
			_result = "Tank Destroyer";
		};
	};

	// 3. Detection of Tanks (Main Battle Tanks / MBT)
	if (_result == "Unknown") then {
		if (
			(_simulation == "tank") || 
			(_editorSubcat find "tanks" >= 0) || 
			(_lowerClass find "mbt" >= 0) || 
			(_lowerClass find "tank" >= 0) ||
			(_displayName find "mbt" >= 0) ||
			(_displayName find "tank" >= 0)
		) then {
			_result = "Tank";
		};
	};

	_result;
};


doFindSpawnPos = {
	params ["_center", "_minR", "_maxR", "_class", ["_tries", 40]];
	private _result = [];

	for "_i" from 1 to _tries do {
		if (_result isEqualTo []) then {
			// Random candidate point within the annulus (ring)
			private _candidate = _center getPos [_minR + random (_maxR - _minR), random 360];

			if (!surfaceIsWater _candidate) then {
				// Local, small search around the candidate
				private _p = _candidate findEmptyPosition [0, 15, _class];
				if (count _p > 0) then {
					// Check the slope (0.3 ≈ 17°) based on vehicle size
					private _flat = _p isFlatEmpty [-1, -1, 0.3, (sizeOf _class) / 2, 0, false, objNull];
					if (count _flat > 0) then { _result = _p; };
				};
			};
		};
	};
	_result
};


spawnVehicleOnAicraft = {
	params ["_objectToSpawnClass", "_position"];

	_baseSpawnPlane = _position;

	_objectToSpawn = createVehicle [_objectToSpawnClass,  [_baseSpawnPlane#0, _baseSpawnPlane#1, _baseSpawnPlane#2+100], [], 0, "NONE"];
	_objectToSpawn enableSimulationGlobal false;
	_objectToSpawn allowDamage false;

	_bbr = boundingBoxReal vehicle _objectToSpawn;
	_p1 = _bbr select 0;
	_p2 = _bbr select 1;
	_maxHeight = abs ((_p2 select 2) - (_p1 select 2));

	_objectToSpawn setPosASL [_baseSpawnPlane#0, _baseSpawnPlane#1, _baseSpawnPlane#2];
	_objectToSpawn setDir 90;

	//Add flip vehicle interaction
	[
		_vehicleSpawned#0, 
		"Flip Vehicle", 
		"\a3\ui_f\data\IGUI\Cfg\holdactions\holdAction_unloaddevice_ca.paa", 
		"\a3\ui_f\data\IGUI\Cfg\holdactions\holdAction_unloaddevice_ca.paa", 
		"(_this distance _target < 5) && (count crew _target == 0)",		// Condition for the action to be shown
		"_caller distance _target < 5",		// Condition for the action to progress
		{
			// Action start code
		}, 
		{
			// Action on going code
		},  
		{
			// Action successfull code
			params ["_object","_caller","_ID","_objectParams","_progress","_maxProgress"];
			
			[[_object], "engine\doFlipVehicle.sqf"] remoteExec ['BIS_fnc_execVM', 2];

		}, 
		{
			// Action failed code
		}, 
		[],  
		8,
		5, 
		false, 
		false
	] remoteExec ["BIS_fnc_holdActionAdd", 0, true];

	//Add ACE keys
	if (isClass (configFile >> "CfgPatches" >> "ace_medical")) then 
	{
		[_vehicle] call doAddKeys;
	};

	//Clear vehicle cargo
	clearWeaponCargoGlobal _currentVehicle;
	clearBackpackCargo _currentVehicle;

	//Repair vehicle
	[_objectToSpawn] spawn {
		params ["_vehicle"];
		_vehicle allowDamage false;
		_vehicle enableSimulationGlobal true;
		waitUntil {(getPos _vehicle)#2<1};
		_vehicle setfuel 1;
		_vehicle setVelocity [0, 0, 0];
		_vehicle setdamage 0;
		_vehicle setDir 90;

		sleep 3;
		_vehicle allowDamage true;
		if (!(alive _vehicle)) then 
		{
			deleteVehicle _vehicle;
		}; 
	};

	//Add custom plane catapult on WWII planes because of heavy bugs on USS Freedom
	if (_objectToSpawn isKindOf "Plane") then 
	{
		if (warEra == 0) then 
		{
			[_objectToSpawn, [format ["<img size='2' image='\a3\data_f_destroyer\data\UI\IGUI\Cfg\holdactions\holdAction_unloadVehicle_ca.paa'/><t size='1'>Catapult the plane</t>"],{
				//Define parameters
				params ["_object","_caller","_ID","_avalaibleVehicle"];

				//Move caller in the player
				_caller moveInAny _object;

				//Start the plane
				_object engineOn true;
				_objectPos = getPos _object;
				_object setPosASL [_objectPos#0, _objectPos#1, _objectPos#2+300];
				_vel = velocity _object;
				_dir = getDir _object;
				_additionalSpeed = 150; // in m/s
				_object setVelocity [
					(_vel select 0) + (sin _dir * _additionalSpeed),
					(_vel select 1) + (cos _dir * _additionalSpeed),
					(_vel select 2) // horizontal only
				];

				//Delete the action 
				[_object, _ID] remoteExec ["removeAction", 0, true];

			},_x,3,true,false,"","(_target distance _this <3) && (_this getVariable 'role' == 'leader' || _this getVariable 'role' == 'pilot')"]] remoteExec ["addAction", 0, true];
		};
	};
};


/*
	File: spawnCarOnCity
	Description: Spawns an empty vehicle at a coherent location inside a town,
				preventing building collisions and spawn explosions caused by vehicle size or terrain slope.

	Parameters:
		0 : STRING - Vehicle classname (e.g., "C_Offroad_01_F")
		1 : ARRAY or OBJECT - Town center (position [x,y,z] or object/marker)
		2 : NUMBER - Search radius around the center (default: 150)
		3 : BOOL (optional) - Prefer roadside parking if available (default: true)

	Returns:
		OBJECT - The created vehicle (or objNull if no safe spot was found)
*/
spawnCarOnCity = {
	params [
		["_className", "", [""]],
		["_center", [], [[], objNull]],
		["_radius", 150, [0]],
		["_preferRoad", true, [true]]
	];

	if (_className isEqualTo "" || {!isClass (configFile >> "CfgVehicles" >> _className)}) exitWith {
		diag_log format ["[fn_spawnVehicleInTown] Invalid classname: %1", _className];
		objNull
	};

	// Convert center input to ATL/2D position
	private _centerPos = if (_center isEqualType objNull) then {
		if (isNull _center) exitWith { [] };
		getPosATL _center
	} else {
		_center
	};

	if (count _centerPos < 2) exitWith {
		diag_log "[fn_spawnVehicleInTown] Invalid center position.";
		objNull
	};

	_centerPos = [_centerPos select 0, _centerPos select 1, 0];
	
	// Calculate actual vehicle footprint using a temporary local object + boundingBoxReal
	private _tempVeh = createVehicleLocal [_className, [0, 0, 1000], [], 0, "CAN_COLLIDE"];
	if (isNull _tempVeh) exitWith {
		diag_log format ["[fn_spawnVehicleInTown] Failed to create temporary object for %1", _className];
		objNull
	};

	private _bbox = boundingBoxReal _tempVeh;
	private _minB = _bbox select 0;
	private _maxB = _bbox select 1;

	deleteVehicle _tempVeh;

	private _length = abs ((_maxB select 1) - (_minB select 1));
	private _width  = abs ((_maxB select 0) - (_minB select 0));
	private _height = abs ((_maxB select 2) - (_minB select 2));

	// Safety radius encompassing the vehicle plus an anti-collision buffer
	private _vehRadius = ((_length max _width) * 0.5) + 2.5;

	// Internal helper checking whether an ATL position and heading are collision-free
	private _fnc_isSpotSafe = {
		params ["_posATL", "_dir"];

		// Check terrain slope (avoid steep embankments/sloped surfaces that trigger physics explosions)
		private _normal = surfaceNormal _posATL;
		// _normal select 2 is 1 on flat ground; < 0.88 is steeper than ~28 degrees
		if ((_normal select 2) < 0.88) exitWith { false };

		// Ensure the spot is not in water
		if (surfaceIsWater _posATL) exitWith { false };

		private _posASL = ATLToASL _posATL;

		// 1. Check for nearby buildings, walls, or large objects within the vehicle's safety radius
		private _nearObjects = nearestObjects [_posATL, ["House", "Building", "Wall", "Fence", "Thing"], _vehRadius, true];
		// Filter out tiny clutter/debris without major physical hitboxes
		private _blockingObjects = _nearObjects select {
			private _obj = _x;
			private _isRealObstacle = (_obj isKindOf "House") ||
									(_obj isKindOf "Building") ||
									(_obj isKindOf "Wall") ||
									{
										private _b = boundingBoxReal _obj;
										private _sx = abs (((_b select 1) select 0) - ((_b select 0) select 0));
										private _sy = abs (((_b select 1) select 1) - ((_b select 0) select 1));
										private _sz = abs (((_b select 1) select 2) - ((_b select 0) select 2));
										(_sx > 1.2 || _sy > 1.2 || _sz > 1.0)
									};
			_isRealObstacle
		};

		if (count _blockingObjects > 0) exitWith { false };

		// 2. Vertical raycast upward to prevent spawning under bridges, awnings, or overhangs
		private _topStart = _posASL vectorAdd [0, 0, 0.5];
		private _topEnd   = _posASL vectorAdd [0, 0, (_height + 3.0)];
		if (count (lineIntersectsSurfaces [_topStart, _topEnd, objNull, objNull, true, 1, "GEOM", "NONE"]) > 0) exitWith {
			false
		};

		// 3. Horizontal perimeter raycasts at chassis and mid-body height
		private _checkHeights = [0.6, (_height * 0.5) max 1.0];
		private _angles = [0, 45, 90, 135, 180, 225, 270, 315];
		private _rayDist = (_length max _width) * 0.5 + 1.5;

		private _hasCollision = false;
		{
			private _h = _x;
			private _origin = _posASL vectorAdd [0, 0, _h];
			{
				private _ang = _dir + _x;
				private _target = _origin getPos [_rayDist, _ang];
				_target set [2, _origin select 2];

				if (count (lineIntersectsSurfaces [_origin, _target, objNull, objNull, true, 1, "GEOM", "NONE"]) > 0) exitWith {
					_hasCollision = true;
				};
			} forEach _angles;
			if (_hasCollision) exitWith {};
		} forEach _checkHeights;

		if (_hasCollision) exitWith { false };

		true
	};

	private _finalPos = [];
	private _finalDir = random 360;

	// Attempt 1: Roadside parking inside the town (most natural placement)
	if (_preferRoad) then {
		private _roads = _centerPos nearRoads _radius;
		if (count _roads > 0) then {
			private _shuffledRoads = +_roads;
			_shuffledRoads call BIS_fnc_arrayShuffle;

			{
				private _road = _x;
				private _roadPos = getPosATL _road;
				private _info = getRoadInfo _road;
				private _roadDir = if (count _info >= 7) then {
					(_info select 6) getDir (_info select 7)
				} else {
					random 360
				};

				// Offset slightly to the side of the road to simulate parked placement
				private _sideOffset = (selectRandom [-1, 1]) * (2.2 + random 1.2);
				private _candidatePos = _roadPos getPos [_sideOffset, _roadDir + 90];
				_candidatePos set [2, 0];

				// Align heading with or opposite to the road direction
				private _testDir = selectRandom [_roadDir, (_roadDir + 180) mod 360];

				if ([_candidatePos, _testDir] call _fnc_isSpotSafe) exitWith {
					_finalPos = _candidatePos;
					_finalDir = _testDir;
				};
			} forEach _shuffledRoads;
		};
	};

	// Attempt 2: Open courtyards, squares, or clearings via findEmptyPosition
	if (_finalPos isEqualTo []) then {
		for "_i" from 1 to 35 do {
			private _randAngle = random 360;
			private _randDist = random _radius;
			private _samplePos = _centerPos getPos [_randDist, _randAngle];
			_samplePos set [2, 0];

			// Query engine for an empty spot sized for this specific vehicle class
			private _emptyPos = _samplePos findEmptyPosition [0, 25, _className];
			if (count _emptyPos >= 2) then {
				_emptyPos = [_emptyPos select 0, _emptyPos select 1, 0];
				private _testDir = random 360;

				if ([_emptyPos, _testDir] call _fnc_isSpotSafe) exitWith {
					_finalPos = _emptyPos;
					_finalDir = _testDir;
				};
			};
		};
	};

	// Return objNull rather than risking a clipped/exploding spawn if no safe spot exists
	if (_finalPos isEqualTo []) exitWith {
		diag_log format ["[fn_spawnVehicleInTown] No safe spot found for %1 around %2", _className, _centerPos];
		objNull
	};

	// Create the empty vehicle
	private _veh = createVehicle [_className, [0, 0, 1000], [], 0, "CAN_COLLIDE"];
	if (isNull _veh) exitWith { objNull };

	// Temporarily disable damage while snapping cleanly to the ground
	_veh allowDamage false;
	_veh setDir _finalDir;
	_veh setPosATL _finalPos;
	_veh setVectorUp (surfaceNormal _finalPos);
	_veh setVelocity [0, 0, 0];

	// Re-enable damage once physics settle
	[_veh] spawn {
		params ["_v"];
		sleep 0.2;
		if (!isNull _v) then {
			_v setVelocity [0, 0, 0];
			_v allowDamage true;
		};
	};

	_veh
};