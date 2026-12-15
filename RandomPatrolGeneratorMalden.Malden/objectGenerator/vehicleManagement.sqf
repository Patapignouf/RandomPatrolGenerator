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



/*
    Function: fnc_get_randomVehicle

    Description:
        Picks a random vehicle among every vehicle available in the game
        (CfgVehicles, scope = 2) and returns its classname with its category.
        Static weapons / turrets, parachutes and anything that is not a
        Car, Tank, Ship or Air vehicle are excluded.

        Drones (UAV / UGV, config attribute isUav = 1) are identified and
        flagged in the result. They keep the category of their body (a
        drone helicopter is still a helicopter, ...), so the category and
        the drone flag are independent.

        The list of candidates is built once, then cached in missionNamespace.

    Requires:
        fnc_define_vehicleCategory (must be defined before calling this function)

    Parameter(s):
        0: ARRAY (optional) - Allowed categories. Empty array = all categories.
           Possible values: "UnarmedCar", "ArmedCar", "Tank", "APC", "Boat",
           "Plane", "UnarmedTransportHelicopter", "ArmedHelicopter"
           Default: []
        1: STRING (optional) - Drone filter. Default: "ALL"
           "ALL"  = drones and non-drones
           "ONLY" = drones only
           "NONE" = no drones

    Returns:
        ARRAY - [className, category, isDrone]
                ["", "Unknown", false] if no vehicle was found

    Example:
        private _result = [] call fnc_get_randomVehicle;
        _result params ["_className", "_category", "_isDrone"];

        // Only armed helicopters or tanks
        private _result = [["ArmedHelicopter", "Tank"]] call fnc_get_randomVehicle;

        // Drones only
        private _result = [[], "ONLY"] call fnc_get_randomVehicle;

        // Everything except drones
        private _result = [[], "NONE"] call fnc_get_randomVehicle;
*/

fnc_get_randomVehicle = {
    params [
        ["_allowedCategories", [], [[]]],
        ["_droneMode", "ALL", [""]]
    ];

    _droneMode = toUpper _droneMode;

    if (isNil "fnc_define_vehicleCategory") exitWith {
        diag_log "[fnc_get_randomVehicle] ERROR: fnc_define_vehicleCategory is not defined.";
        ["", "Unknown", false]
    };

    // ---------------------------------------------------------------
    // Build the list of candidates once: [[className, category, isDrone], ...]
    // ---------------------------------------------------------------
    private _cache = missionNamespace getVariable ["fnc_get_randomVehicle_cacheV2", []];

    if (_cache isEqualTo []) then {
        // Vehicle types we want
        private _wantedKinds = ["Car", "Tank", "Ship", "Air"];

        // Types we do not want (StaticWeapon inherits from LandVehicle, so it must be excluded explicitly)
        private _excludedKinds = ["StaticWeapon", "ParachuteBase"];

        // Only classes that can be spawned (scope = 2)
        private _allClasses = "getNumber (_x >> 'scope') == 2" configClasses (configFile >> "CfgVehicles");

        {
            private _className = configName _x;

            private _isWanted = _wantedKinds findIf { _className isKindOf _x } != -1;
            private _isExcluded = _excludedKinds findIf { _className isKindOf _x } != -1;

            if (_isWanted && {!_isExcluded}) then {
                private _category = [_className] call fnc_define_vehicleCategory;

                if (_category != "Unknown") then {
                    // Drones (UAV / UGV) are flagged by the isUav config attribute
                    private _isDrone = getNumber (_x >> "isUav") == 1;

                    _cache pushBack [_className, _category, _isDrone];
                };
            };
        } forEach _allClasses;

        missionNamespace setVariable ["fnc_get_randomVehicle_cacheV2", _cache];
    };

    // ---------------------------------------------------------------
    // Optional filters (category, drone)
    // ---------------------------------------------------------------
    private _candidates = _cache;

    if (count _allowedCategories > 0) then {
        _candidates = _candidates select { (_x select 1) in _allowedCategories };
    };

    switch (_droneMode) do {
        case "ONLY": { _candidates = _candidates select { _x select 2 } };
        case "NONE": { _candidates = _candidates select { !(_x select 2) } };
    };

    // ---------------------------------------------------------------
    // Random pick
    // ---------------------------------------------------------------
    if (_candidates isEqualTo []) exitWith { ["", "Unknown", false] };

    selectRandom _candidates
};

/*
    Usage example (e.g. in the debug console, server side):

    private _result = [] call fnc_get_randomVehicle;
    _result params ["_className", "_category", "_isDrone"];

    private _vehicle = createVehicle [_className, getPos player vectorAdd [0, 10, 0], [], 0, "CAN_COLLIDE"];
    systemChat format ["Spawned %1 (%2, drone: %3)", _className, _category, _isDrone];
*/






/*
    Usage example (e.g. in the debug console, server side):

    private _result = [] call fnc_get_randomVehicle;
    _result params ["_className", "_category"];

    private _vehicle = createVehicle [_className, getPos player vectorAdd [0, 10, 0], [], 0, "CAN_COLLIDE"];
    systemChat format ["Spawned %1 (%2)", _className, _category];
*/



            // "UnarmedCar"
            // "ArmedCar"
            // "Tank"
            // "APC"
            // "Boat"
            // "Plane"
            // "UnarmedTransportHelicopter"
            // "ArmedHelicopter"
            // "Unknown" (invalid classname or unsupported vehicle type)
AddAndBroadCastVehicleUpdate = {
	params ["_vehicleToAdd"];

	_vehicleCategory = [_vehicleToAdd] call fnc_define_vehicleCategory;

	switch (_vehicleCategory) do
	{
		case "UnarmedCar":
			{
				bluforUnarmedVehicle  pushBackUnique _vehicleToAdd;
				publicVariable "bluforUnarmedVehicle";
			};
		case "ArmedCar":
			{
				bluforArmedVehicle  pushBackUnique _vehicleToAdd;
				publicVariable "bluforArmedVehicle";
			};	
		case "APC";
		case "Tank":
			{
				bluforArmoredVehicle  pushBackUnique _vehicleToAdd;
				publicVariable "bluforArmoredVehicle";
			};	
		case "Plane":
			{
				bluforFixedWing  pushBackUnique _vehicleToAdd;
				publicVariable "bluforFixedWing";
			};
		case "Drone":
			{
				bluforDrone  pushBackUnique _vehicleToAdd;
				publicVariable "bluforDrone";
			};					
		case "Boat":
			{
				bluforBoat  pushBackUnique _vehicleToAdd;
				publicVariable "bluforBoat";
			};	
		case "UnarmedTransportHelicopter":
			{
				bluforUnarmedVehicleChopper  pushBackUnique _vehicleToAdd;
				publicVariable "bluforUnarmedVehicleChopper";

				bluforExtractVehicleChopper  pushBackUnique _vehicleToAdd;
				publicVariable "bluforExtractVehicleChopper";
			};	
		case "ArmedHelicopter":
			{
				bluforArmedChopper  pushBackUnique _vehicleToAdd;
				publicVariable "bluforArmedChopper";
			};		
		default
			{
				//DO nothing
			};
	}; 
};


/*
    Function: fnc_show_vehicleUnlocked

    Description:
        Displays a notification at the top right of the player's screen
        showing the unlocked vehicle in a wide horizontal card: illustration
        on the left, title, display name and category on the right. The notification slides in from the right, stays
        on screen for a few seconds, then slides out.

        No description.ext / RscTitles config is needed: the interface is
        built dynamically on top of the built-in "RscTitleDisplayEmpty".

        If a notification is already displayed, it is replaced by the new one.

    Optional dependency:
        fnc_define_vehicleCategory (used to display the vehicle category)

    Parameter(s):
        0: STRING - Vehicle classname (CfgVehicles)
        1: NUMBER (optional) - Display duration in seconds (default: 6)
        2: NUMBER (optional) - Size multiplier of the notification (default: 1.7)
           1 = small, 1.7 = large, 2.2 = very large

    Returns:
        SCRIPT - Handle of the display script (scriptNull if nothing is displayed)

    Example:
        ["B_MBT_01_cannon_F"] call fnc_show_vehicleUnlocked;
        ["B_Heli_Attack_01_dynamicLoadout_F", 8] call fnc_show_vehicleUnlocked;
        ["B_Heli_Attack_01_dynamicLoadout_F", 8, 2.2] call fnc_show_vehicleUnlocked; // bigger

        // Combined with the random vehicle function:
        private _result = [] call fnc_get_randomVehicle;
        [_result select 0] call fnc_show_vehicleUnlocked;
*/

fnc_show_vehicleUnlocked = {
    params [
        ["_className", "", [""]],
        ["_duration", 6, [0]],
        ["_scale", 1.7, [0]]
    ];

    // No interface on dedicated servers / headless clients
    if (!hasInterface) exitWith { scriptNull };

    private _vehicleCfg = configFile >> "CfgVehicles" >> _className;

    if (_className isEqualTo "" || {!isClass _vehicleCfg}) exitWith {
        diag_log format ["[fnc_show_vehicleUnlocked] ERROR: invalid classname '%1'.", _className];
        scriptNull
    };

    // Replace the notification currently displayed, if any
    private _previousHandle = missionNamespace getVariable ["fnc_show_vehicleUnlocked_handle", scriptNull];
    if (!isNull _previousHandle) then { terminate _previousHandle };

    private _handle = [_className, _vehicleCfg, _duration, _scale] spawn {
        params ["_className", "_vehicleCfg", "_duration", "_scale"];

        // -----------------------------------------------------------
        // Data to display
        // -----------------------------------------------------------
        private _displayName = getText (_vehicleCfg >> "displayName");
        if (_displayName isEqualTo "") then { _displayName = _className };

        // editorPreview is the large illustration, picture is the small icon (fallback)
        private _picture = getText (_vehicleCfg >> "editorPreview");
        if (_picture isEqualTo "") then { _picture = getText (_vehicleCfg >> "picture") };

        private _categoryLabel = "";
        if (!isNil "fnc_define_vehicleCategory") then {
            private _category = [_className] call fnc_define_vehicleCategory;

            private _labels = createHashMapFromArray [
                ["UnarmedCar", "Car"],
                ["ArmedCar", "Armed car"],
                ["Tank", "Tank"],
                ["APC", "APC"],
                ["Boat", "Boat"],
                ["Plane", "Plane"],
                ["UnarmedTransportHelicopter", "Transport helicopter"],
                ["ArmedHelicopter", "Attack helicopter"]
            ];

            _categoryLabel = _labels getOrDefault [_category, ""];
        };

        // -----------------------------------------------------------
        // Create the display
        // -----------------------------------------------------------
        private _layer = "fnc_show_vehicleUnlocked_layer" call BIS_fnc_rscLayer;
        _layer cutRsc ["RscTitleDisplayEmpty", "PLAIN", 0, false];

        private _display = displayNull;
        waitUntil {
            _display = uiNamespace getVariable ["RscTitleDisplayEmpty", displayNull];
            !isNull _display
        };

        // -----------------------------------------------------------
        // Layout (screen units)
        // -----------------------------------------------------------
        // Every size below is multiplied by _scale
        private _width       = 0.42 * _scale;                 // wide horizontal card
        private _margin      = 0.01 * _scale;
        private _headerH     = 0.035 * _scale;
        private _nameH       = 0.05 * _scale;
        private _categoryH   = if (_categoryLabel isEqualTo "") then { 0 } else { 0.035 * _scale };

        // Illustration on the left (16:9 image)
        private _pictureW    = 0.18 * _scale;
        // True 16:9 in pixels: GUI units are not square, so convert through pixelW / pixelH
        private _pictureH    = if (_picture isEqualTo "") then { 0 } else { (_pictureW / pixelW) * (9 / 16) * pixelH };

        // Texts on the right (or full width if there is no illustration)
        private _textX       = if (_pictureH > 0) then { _margin + _pictureW + _margin } else { _margin + 0.006 * _scale };
        private _textW       = _width - _textX - _margin;
        private _textBlockH  = _headerH + _nameH + _categoryH;

        private _height      = (_pictureH max _textBlockH) + 2 * _margin;

        private _finalX      = safeZoneX + safeZoneW - _width - 0.02 * _scale;
        private _finalY      = safeZoneY + 0.1;
        private _slideOffset = _width + 0.1;                  // start position (off-screen, right)

        private _controls = [];

        // Creates a control off-screen and remembers its final position
        private _addControl = {
            params ["_type", "_relX", "_relY", "_w", "_h"];

            private _ctrl = _display ctrlCreate [_type, -1];
            _ctrl ctrlSetPosition [_finalX + _relX + _slideOffset, _finalY + _relY, _w, _h];
            _ctrl ctrlCommit 0;

            _controls pushBack [_ctrl, _finalX + _relX, _finalY + _relY, _w, _h];
            _ctrl
        };

        // Background
        private _background = ["RscText", 0, 0, _width, _height] call _addControl;
        _background ctrlSetBackgroundColor [0, 0, 0, 0.75];

        // Accent bar (left edge)
        private _accent = ["RscText", 0, 0, 0.004 * _scale, _height] call _addControl;
        _accent ctrlSetBackgroundColor [0.25, 0.8, 0.45, 1];

        // Illustration (left, vertically centered)
        if (_pictureH > 0) then {
            private _pictureCtrl = ["RscPicture", _margin, (_height - _pictureH) / 2, _pictureW, _pictureH] call _addControl;
            _pictureCtrl ctrlSetText _picture;
        };

        // Texts block (right, vertically centered)
        private _currentY = (_height - _textBlockH) / 2;

        // Header
        private _header = ["RscText", _textX, _currentY, _textW, _headerH] call _addControl;
        _header ctrlSetText "VEHICLE UNLOCKED";
        _header ctrlSetFontHeight (0.028 * _scale);
        _header ctrlSetTextColor [0.25, 0.8, 0.45, 1];
        _currentY = _currentY + _headerH;

        // Vehicle name
        private _nameCtrl = ["RscText", _textX, _currentY, _textW, _nameH] call _addControl;
        _nameCtrl ctrlSetText _displayName;
        _nameCtrl ctrlSetFontHeight (0.055 * _scale);
        _currentY = _currentY + _nameH;

        // Category
        if (_categoryH > 0) then {
            private _categoryCtrl = ["RscText", _textX, _currentY, _textW, _categoryH] call _addControl;
            _categoryCtrl ctrlSetText _categoryLabel;
            _categoryCtrl ctrlSetFontHeight (0.03 * _scale);
            _categoryCtrl ctrlSetTextColor [1, 1, 1, 0.6];
        };

        // -----------------------------------------------------------
        // Slide in
        // -----------------------------------------------------------
        {
            _x params ["_ctrl", "_posX", "_posY", "_w", "_h"];
            _ctrl ctrlSetPosition [_posX, _posY, _w, _h];
            _ctrl ctrlCommit 0.5;
        } forEach _controls;

        sleep (0.5 + _duration);

        // -----------------------------------------------------------
        // Slide out
        // -----------------------------------------------------------
        {
            _x params ["_ctrl", "_posX", "_posY", "_w", "_h"];
            _ctrl ctrlSetPosition [_posX + _slideOffset, _posY, _w, _h];
            _ctrl ctrlCommit 0.5;
        } forEach _controls;

        sleep 0.5;
        _layer cutFadeOut 0;
    };

    missionNamespace setVariable ["fnc_show_vehicleUnlocked_handle", _handle];

    _handle
};
