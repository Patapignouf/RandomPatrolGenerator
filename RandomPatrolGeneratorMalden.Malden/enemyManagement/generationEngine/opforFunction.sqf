generateFOB = compile preprocessFileLineNumbers "enemyManagement\generationEngine\generateOpforFOB.sqf";
generateDestroyer = compile preprocessFileLineNumbers "enemyManagement\generationEngine\generateDestroyer.sqf";
generateAirBase = compile preprocessFileLineNumbers "enemyManagement\generationEngine\generateOpforAirBase.sqf";

doGenerateFOBOrDestroyer = {
    params [["_center", []]];

    //Manage direct choice without random
    if (missionNameSpace getVariable ["enableDestroyerFOB", 1] == 0) exitWith { [_center] call generateFOB; };
    if (missionNameSpace getVariable ["enableDestroyerFOB", 1] == 2)  exitWith { [] call generateDestroyerOnMission; };
    if (missionNameSpace getVariable ["enableDestroyerFOB", 1] == 3)  exitWith { [] call generateAirBase; };

    //Process FOB type balancing

    //75% Chance to spawn ground FOB
    if (random 100 < 75) then 
    {
        //Deploy opfor FOB around objective or not (defined by center)
        if (count _center == 0) then 
        {
            [] call generateFOB;
        } else {
            [_center] call generateFOB;
        };
    };

    //50% Chance to spawn destroyer
    if (random 100 < 50) then 
    {
        //Add opfor destroyer
        [] call generateDestroyerOnMission;
    };

    //BETA TEST Airbase 75%
    if (random 100 < 75) then 
    {
        //Check if there are aircraft to spawn a useful airbase
        //Else spawn a standard ground FOB
        private _thisAvailableOpforFixedWingTransport = baseEnemyFixedWingTransport;
        private _thisAvailableOpforUnarmedChopperVehicle = baseEnemyUnarmedChopperGroup ;

        if ((count _thisAvailableOpforFixedWingTransport)+(count _thisAvailableOpforUnarmedChopperVehicle) != 0) then 
        {
            [] call generateAirBase;
        } else 
        {
            [] call generateFOB;
        };
    };
};

generateDestroyerOnMission = {

    //Add opfor destroyer
    _resultSearchLoc =  [] call searchLocationWithWaterDepth;
    if (_resultSearchLoc#1) then 
    {
        _pos = _resultSearchLoc#0;
        if (400 < initBlueforLocation distance _pos) then //Spawn at least at 400m from blufor
        {
            [_pos] call generateDestroyer;
        };
    };
};


/*
    doBalisticMissile

    Launches a ballistic missile from a launch position (e.g. a ship's position)
    toward a target position. The impact point is randomized within a given
    radius around the target.

    Setup (init.sqf, run on the server):
        call compile preprocessFileLineNumbers "doBalisticMissile.sqf";

    Usage:
        [getPosATL navire, getMarkerPos "target"] call doBalisticMissile;

    Parameters:
        0 : ARRAY  - launch position [x,y,z] (ship position)
        1 : ARRAY  - target position [x,y,z]
        2 : NUMBER - max dispersion around the target in meters (default 100)
        3 : NUMBER - apogee height above the straight line in meters (default 5000)
        4 : NUMBER - flight duration in seconds (default 45)
        5 : STRING - visual missile class (default "ammo_Missile_Cruise_01")
        6 : STRING - warhead class exploding on impact (default "Bo_GBU12_LGB")

    Returns:
        SCRIPT handle of the flight script, or scriptNull if not executed.
*/

doBalisticMissile = {
    // Only the server runs the missile
    if (!isServer) exitWith { scriptNull };

    params [
        ["_shipPos",      [0,0,0],                  [[]]],
        ["_targetPos",    [0,0,0],                  [[]]],
        ["_spread",       100,                      [0]],
        ["_apogee",       5000,                     [0]],
        ["_flightTime",   45,                       [0]],
        ["_missileClass", "ammo_Missile_Cruise_01", [""]],
        ["_warheadClass", "Bo_GBU12_LGB",           [""]]
    ];

    // Abort if one of the positions is invalid
    if (_shipPos isEqualTo [0,0,0] || {_targetPos isEqualTo [0,0,0]}) exitWith {
        systemChat "doBalisticMissile: invalid launch or target position.";
        scriptNull
    };

    // Random distance, square root gives a uniform distribution inside the disc
    private _distance = _spread * sqrt (random 1);

    // Random direction around the target
    private _angle = random 360;

    // Final impact position on the ground (AGL)
    private _impactPos = _targetPos getPos [_distance, _angle];
    _impactPos set [2, 0];

    // Launch position in ASL, 10 m above the given position to clear the deck
    private _startASL = (AGLToASL _shipPos) vectorAdd [0, 0, 10];

    // Impact position in ASL
    private _impactASL = AGLToASL _impactPos;

    // Notify the players of the predicted impact grid
    systemChat format ["Missile launched. Predicted impact at %1 (+/- %2 m).", mapGridPosition _impactPos, _spread];

    // Flight script
    [_startASL, _impactASL, _impactPos, _apogee, _flightTime, _missileClass, _warheadClass] spawn {
        params ["_startASL", "_impactASL", "_impactPos", "_apogee", "_flightTime", "_missileClass", "_warheadClass"];

        // Helper creating the visual missile at a given ASL position
        private _spawnMissile = {
            params ["_class", "_pos"];

            // Create the projectile far away then move it to the wanted position
            private _missile = createVehicle [_class, [0,0,0], [], 0, "CAN_COLLIDE"];
            _missile setPosASL _pos;
            _missile
        };

        // Visual missile
        private _missile = [_missileClass, _startASL] call _spawnMissile;

        // Previous position, used to compute direction and speed
        private _prevPos = _startASL;

        // Launch time
        private _startTime = time;

        waitUntil {
            // Flight progress between 0 and 1
            private _t = ((time - _startTime) / _flightTime) min 1;

            // Horizontal progress with smoothstep: vertical takeoff and vertical descent
            private _p = _t * _t * (3 - 2 * _t);

            // Current position: horizontal interpolation, linear base altitude plus parabolic arc
            private _pos = [
                (_startASL select 0) + ((_impactASL select 0) - (_startASL select 0)) * _p,
                (_startASL select 1) + ((_impactASL select 1) - (_startASL select 1)) * _p,
                (_startASL select 2) + ((_impactASL select 2) - (_startASL select 2)) * _t + _apogee * 4 * _t * (1 - _t)
            ];

            // Recreate the missile if the engine deleted it (ammo lifetime exceeded)
            if (isNull _missile) then {
                _missile = [_missileClass, _pos] call _spawnMissile;
            };

            // Direction of travel
            private _dir = vectorNormalized (_pos vectorDiff _prevPos);

            // Fallback direction on the very first frame
            if (_dir isEqualTo [0,0,0]) then {
                _dir = [0,0,1];
            };

            // Side vector used to build a valid "up" vector
            private _side = _dir vectorCrossProduct [0,0,1];

            // Up vector perpendicular to the direction (fallback when flying straight up or down)
            private _up = if ((vectorMagnitude _side) < 0.001) then {
                [0,1,0]
            } else {
                _side vectorCrossProduct _dir
            };

            // Move and orient the missile
            _missile setPosASL _pos;
            _missile setVectorDirAndUp [_dir, _up];

            // Match velocity with the displacement so the trail and sound look right
            _missile setVelocity (_dir vectorMultiply ((_pos distance _prevPos) / (diag_deltaTime max 0.001)));

            // Remember the position for the next frame
            _prevPos = _pos;

            // Stop when the flight is over
            _t >= 1
        };

        // Remove the visual missile
        if (!isNull _missile) then {
            deleteVehicle _missile;
        };

        // Warhead spawned just above the ground, falling fast so it explodes immediately
        private _warhead = createVehicle [_warheadClass, [_impactPos select 0, _impactPos select 1, 2], [], 0, "CAN_COLLIDE"];
        _warhead setVelocity [0, 0, -100];

        // Extra explosion for the visual effect
        createVehicle ["HelicopterExploBig", [_impactPos select 0, _impactPos select 1, 0], [], 0, "CAN_COLLIDE"];
    }
};



//Add action to find minor intel 
addActionSearchBody = 
{
    params ["_group"];

    {
        //Add search for intel action
        [
            _x, 
            localize "STR_RPG_MISC_SEARCHINTEL", 
            "\a3\ui_f\data\IGUI\Cfg\holdactions\holdAction_search_ca.paa", 
            "\a3\ui_f\data\IGUI\Cfg\holdactions\holdAction_search_ca.paa", 
            "(_this distance _target < 2) && (_this getVariable ['canTalkToCiv', true])",						// Condition for the action to be shown
            "_caller distance _target < 2",						// Condition for the action to progress
            {
                // Action start code
            }, 
            {
                // Action on going code
            },  
            {
                // Action successfull code
                params ["_object","_caller","_ID","_objectiveParam","_progress","_maxProgress"];

                //Remove this action
                [_object] remoteExec ["removeAllActions", 0, true];

                //75% chance to get a minor intel
                if (random 100 < 75) then 
                {
                    //Reveal minor intel for the caller
                    [[_caller, "corpseLooting"], 'engine\objectiveManagement\revealMinorIntel.sqf'] remoteExec ['BIS_fnc_execVM', _caller];
                } else 
                {
                    //Display no intel found message					
                    [{["STR_RPG_CORPSE_NAME", "STR_RPG_INTEL_NOTHING_FOUND"] call doDialog}] remoteExec ["call", _caller];
                };
                //Reward with less experience 
                [{[1, "RPG_ranking_intel_collect"] call doUpdateRank}] remoteExec ["call", _caller];
                    
            }, 
            {
                // Action failed code
            }, 
            [],  
            3,
            9999, 
            true, 
            false
        ] remoteExec ["BIS_fnc_holdActionAdd", 0, true];
    } foreach (units _group);
};

// ============================================================
//  Auto-grouping of isolated units + unlock + attack order
//  Place in initServer.sqf (server only)
// ============================================================
doManageAggressiveMonsters = {

	if (!isServer) exitWith {};

	// --- Settings ---
	private _interval = 30;    // seconds between each check
	private _maxSize  = 10;    // maximum group size
	private _maxDist  = 1500;  // max distance to the nearest player to receive the attack order

	[_interval, _maxSize, _maxDist] spawn {
		params ["_interval", "_maxSize", "_maxDist"];

		// Moves all units of a group into a new OPFOR group, keeping its waypoints
		private _fnc_convertToEast = {
			params ["_oldGrp"];

			private _units = units _oldGrp select {alive _x};
			private _newGrp = createGroup [east, true];
			
			(_units) apply {_x enableSimulationGlobal true; _x addRating (rating _x)};

			_units joinSilent _newGrp;


			// Copy waypoints (index 0 is the automatic start waypoint, skip it)
			private _wps = waypoints _oldGrp;
			for "_i" from 1 to (count _wps - 1) do {
				private _wp  = _wps select _i;
				private _new = _newGrp addWaypoint [waypointPosition _wp, 0];
				_new setWaypointType (waypointType _wp);
				_new setWaypointBehaviour (waypointBehaviour _wp);
				_new setWaypointCombatMode (waypointCombatMode _wp);
				_new setWaypointSpeed (waypointSpeed _wp);
				_new setWaypointFormation (waypointFormation _wp);
				_new setWaypointTimeout (waypointTimeout _wp);
				_new setWaypointCompletionRadius (waypointCompletionRadius _wp);
				private _statements = waypointStatements _wp;
				if (count _statements == 2) then {
					_new setWaypointStatements _statements;
				};
			};

			// Remove the old (now empty) group
			if (count units _oldGrp == 0) then {deleteGroup _oldGrp};

			_newGrp
		};

		// Unlocks a unit (works for local and remote units)
		private _fnc_unlockUnit = {
			params ["_unit"];

			if (local _unit) then {
				_unit enableAI "PATH";
				_unit doFollow (leader _unit);
				_unit setUnitPos "AUTO";
			} else {
				// Unit is local to another machine (e.g. headless client)
				[_unit, "PATH"] remoteExec ["enableAI", _unit];
				[_unit, leader _unit] remoteExec ["doFollow", _unit];
				[_unit, "AUTO"] remoteExec ["setUnitPos", _unit];
			};
		};

		while {true} do {
			sleep _interval;

			// Safety check: doAttack must exist
			if (isNil "doAttack") then {
				diag_log "[AutoGroup] ERROR: function doAttack is not defined.";
				continue;
			};

			// Alive human players (headless clients excluded)
			private _players = (allPlayers - entities "HeadlessClient_F") select {alive _x};

			// AI groups that are neither BLUFOR nor civilian (no player inside, not empty)
			private _groups = allGroups select {
				private _alive = units _x select {alive _x};
				(count _alive > 0)
				&& {!(side _x in [west, civilian, sideLogic, sideEmpty, sideUnknown])}
				&& {({isPlayer _x} count _alive) == 0}
			};

			{
				private _grp = _x;
				if (isNull _grp) then {continue};

				// ---------- 0) Make sure the group is OPFOR ----------
				if (side _grp != east) then {
					_grp = [_grp] call _fnc_convertToEast;
				};

				private _members = units _grp select {alive _x};
				if (count _members == 0) then {continue};

				// ---------- 1) Merge isolated units ----------
				if (count _members == 1) then {
					private _unit = _members select 0;

					// Candidates: other isolated AI units (any side except BLUFOR/civilian)
					private _candidates = allUnits select {
						alive _x
						&& {!isPlayer _x}
						&& {_x != _unit}
						&& {!(side group _x in [west, civilian, sideLogic, sideEmpty, sideUnknown])}
						&& {count (units group _x select {alive _x}) == 1}
					};

					// Sort by distance, closest first
					_candidates = [_candidates, [], {_unit distance _x}, "ASCEND"] call BIS_fnc_sortBy;

					// Take at most (_maxSize - 1) units
					private _toJoin = _candidates select [0, _maxSize - 1];

					if (count _toJoin > 0) then {
						private _oldGroups = _toJoin apply {group _x};
						_toJoin joinSilent _grp;

						// Clean up groups that became empty
						{
							if (!isNull _x && {count units _x == 0}) then {deleteGroup _x};
						} forEach (_oldGroups arrayIntersect _oldGroups);
					};
				};

				// ---------- 2) Unlock all units of the group ----------
				{
					[_x] call _fnc_unlockUnit;
				} forEach (units _grp select {alive _x});

				// ---------- 3) Attack order ----------
				// A group already has a mission if it has more than the start waypoint
				if (count (waypoints _grp) > 1) then {continue};

				if (count _players == 0) then {continue};

				private _leader = leader _grp;
				if (isNull _leader) then {continue};

				// Nearest player
				private _sorted  = [_players, [], {_leader distance _x}, "ASCEND"] call BIS_fnc_sortBy;
				private _nearest = _sorted select 0;

				// Too far: no mission
				if (_leader distance _nearest > _maxDist) then {continue};

				[_grp, getPosATL _nearest] call doAttack;
				(units _grp) apply {_x enableSimulationGlobal true; _x addRating (rating _x)};

			} forEach _groups;
		};
	};
};




destroyerBalisticMissileManager = {
	if (!isServer) exitWith {};
	params [
		["_center", [0,0,0], [[], objNull, ""]],
		["_enemySide", EAST, [WEST]]
	];

	private _centerPos = switch (typeName _center) do {
		case "OBJECT": { getPosATL _center };
		case "STRING": { getMarkerPos _center };
		default { _center };
	};

	if (_centerPos isEqualTo [0,0,0]) exitWith { 
		diag_log "ERROR: Invalid center position passed to checkZoneDynamic.sqf"; 
	};

	// Create local server-only trigger
	private _radius = 100;
	private _trigger = createTrigger ["EmptyDetector", _centerPos, false];
	_trigger setTriggerArea [_radius, _radius, 0, false];
	_trigger setTriggerActivation ["NONE", "PRESENT", false];

	private _checkInterval = 30;
	private _keepRunning = true;

	sleep 600;

	// Monitoring loop controlled by explicit boolean flag
	while {_keepRunning} do {
		private _unitsInTrigger = allUnits inAreaArray _trigger;
		private _enemyCount = { (side _x == _enemySide) && {alive _x} } count _unitsInTrigger;

		if (_enemyCount < 3) then {
			// Flag loop to stop immediately
			_keepRunning = false;
            [[initBlueforLocation], {params ["initBlueforLocation"]; ["STR_RPG_HC_NAME", "RPG_DESTROYER_CLEAR", mapGridPosition (initBlueforLocation)] call doDialog}] remoteExec ["spawn", blufor]; 

		} else {
			private _playerCount = { (isPlayer _x) && {alive _x} } count _unitsInTrigger;

			if (_playerCount == 0) then {
				private _selectedLuckyPlayerPos = getPos (selectRandom (allPlayers select {side _x == blufor}));
                private _numberOfOpforInCombat = [_selectedLuckyPlayerPos] call checkOpforUnitInCombatAround;
                if (_numberOfOpforInCombat < 3) exitWith { sleep (120)};
				[_centerPos, _selectedLuckyPlayerPos] call doBalisticMissile;
                [[_selectedLuckyPlayerPos], {params ["_selectedLuckyPlayerPos"]; ["STR_RPG_HC_NAME", "RPG_DESTROYER_MISSILE_INCO", mapGridPosition (_selectedLuckyPlayerPos)] call doDialog}] remoteExec ["spawn", blufor]; 

				//systemChat format ["DEBUG: %1 enemies present, 0 players. Executing doAction...", _enemyCount];
				sleep (600 + random 300);
			};

			// Only sleep if we are going to run another cycle
			sleep _checkInterval;
		};
	};

    //Clean trigger
    deleteVehicle _trigger;
};

doGenerateHarassWithVehicleFromFOB = {
    params ["_positionToAttack", "_positionFrom"];
    _thisAvailableOpforGroup = [baseEnemyGroup,baseEnemyATGroup,baseEnemyDemoGroup];
    _thisAvailableOpforCars= baseEnemyVehicleGroup;
    _thisAvailableOpforLightArmoredVehicle = baseEnemyLightArmoredVehicleGroup;
    _thisAvailableOpforHeavyArmoredVehicle = baseEnemyHeavyArmoredVehicleGroup;
    _enableArmoredVehicle = missionNamespace getVariable "enableArmoredVehicle";
    _thisDifficulty = missionNamespace getVariable "missionDifficultyParam"; //Default medium

    
    //Define harass group 
    _tempVehicleGroup = [];

    if ((missionNameSpace getVariable ["enableOpforVehicle", 0]) < 3) then 
    {
        //Generate light vehicle 33% chance to spawn
        if (count _thisAvailableOpforCars != 0 && random 100 < 33) then 
        {
            _tempVehicleGroup pushBack [selectRandom _thisAvailableOpforCars];
        };

        //Generate Light armored vehicle spawn chance 
        if (count _thisAvailableOpforLightArmoredVehicle != 0 && _enableArmoredVehicle && random 100 < 30) then 
        {
            //Light armored vehicle spawn chance 20%
            _tempVehicleGroup pushBack [selectRandom _thisAvailableOpforLightArmoredVehicle];
        };

        //Generate Light armored vehicle spawn chance
        if (count _thisAvailableOpforHeavyArmoredVehicle != 0 && _enableArmoredVehicle && random 100 < 25) then 
        {
            //Heavy armored vehicle spawn chance 15%
            _tempVehicleGroup pushBack [selectRandom _thisAvailableOpforHeavyArmoredVehicle];
        };
    } else 
    {
        //Force at least one vehicle to spawn
        _tempVehicleGroup pushBack [selectRandom (_thisAvailableOpforCars+_thisAvailableOpforLightArmoredVehicle+_thisAvailableOpforHeavyArmoredVehicle)];
    };

    private _AvalaibleInitAttackPositions = [];
    _AvalaibleInitAttackPositions = [_positionFrom, 80, 150, _thisDifficulty] call getListOfPositionsAroundTarget;

    [_AvalaibleInitAttackPositions, _positionToAttack, _thisAvailableOpforGroup, _tempVehicleGroup, (floor (_thisDifficulty/4))+1] execVM 'enemyManagement\behaviorEngine\doAmbush.sqf'; 
};

doGenerateHarassWithVehicle = {
    params ["_positionToAttack"];

    _thisAvailableOpforGroup = [baseEnemyGroup,baseEnemyATGroup,baseEnemyDemoGroup];
    _thisAvailableOpforCars= baseEnemyVehicleGroup;
    _thisAvailableOpforLightArmoredVehicle = baseEnemyLightArmoredVehicleGroup;
    _thisAvailableOpforHeavyArmoredVehicle = baseEnemyHeavyArmoredVehicleGroup;
    _enableArmoredVehicle = missionNamespace getVariable "enableArmoredVehicle";
    _thisDifficulty = missionNamespace getVariable "missionDifficultyParam"; //Default medium

    
    //Define harass group 
    _tempVehicleGroup = [];

    if ((missionNameSpace getVariable ["enableOpforVehicle", 0]) < 3) then 
    {
        //Generate light vehicle 33% chance to spawn
        if (count _thisAvailableOpforCars != 0 && random 100 < 33) then 
        {
            _tempVehicleGroup pushBack [selectRandom _thisAvailableOpforCars];
        };

        //Generate Light armored vehicle spawn chance 
        if (count _thisAvailableOpforLightArmoredVehicle != 0 && _enableArmoredVehicle && random 100 < 30) then 
        {
            //Light armored vehicle spawn chance 20%
            _tempVehicleGroup pushBack [selectRandom _thisAvailableOpforLightArmoredVehicle];
        };

        //Generate Light armored vehicle spawn chance
        if (count _thisAvailableOpforHeavyArmoredVehicle != 0 && _enableArmoredVehicle && random 100 < 25) then 
        {
            //Heavy armored vehicle spawn chance 15%
            _tempVehicleGroup pushBack [selectRandom _thisAvailableOpforHeavyArmoredVehicle];
        };
    } else 
    {
        //Force at least one vehicle to spawn
        _tempVehicleGroup pushBack [selectRandom (_thisAvailableOpforCars+_thisAvailableOpforLightArmoredVehicle+_thisAvailableOpforHeavyArmoredVehicle)];
    };

    private _AvalaibleInitAttackPositions = [];
    _AvalaibleInitAttackPositions = [_positionToAttack, 1200, 2000, _thisDifficulty] call getListOfPositionsAroundTarget;

    [_AvalaibleInitAttackPositions, _positionToAttack, _thisAvailableOpforGroup, _tempVehicleGroup, (floor (_thisDifficulty/4))+1] execVM 'enemyManagement\behaviorEngine\doAmbush.sqf'; 
};



doGenerateHarassWithChopperOrPlane =
{
    params ["_positionToAttack"];

	private _thisDifficulty = missionNamespace getVariable "missionDifficultyParam"; //Default medium
    private _thisAvailableOpforUnarmedChopperVehicle = baseEnemyUnarmedChopperGroup ;
    private _thisAvailableOpforGroup = [baseEnemyGroup,baseEnemyATGroup,baseEnemyDemoGroup];
    private _thisAvailableOpforFixedWingTransport = baseEnemyFixedWingTransport;

    //Fix attacking position 
    if (count _positionToAttack == 2) then 
    {
        _positionToAttack pushBack 0;
    };

    //Generate enemy wave
    private _closedAvalaibleInitAttackPositions = [_positionToAttack, 300, 1000, _thisDifficulty] call getListOfPositionsAroundTarget;
    //systemChat str _closedAvalaibleInitAttackPositions;
    for [{_numberOfChopper = 0}, {_numberOfChopper < _thisDifficulty}, {_numberOfChopper = _numberOfChopper + 1}] do
    {
        [selectRandom _thisAvailableOpforGroup, selectRandom (_thisAvailableOpforUnarmedChopperVehicle+_thisAvailableOpforFixedWingTransport), selectRandom _closedAvalaibleInitAttackPositions] execVM 'enemyManagement\behaviorEngine\doParadrop.sqf'; 
        sleep 1; //Avoid chopper crash
    };

    [_thisAvailableOpforGroup#0, selectRandom _thisAvailableOpforUnarmedChopperVehicle, _positionToAttack] execVM 'enemyManagement\behaviorEngine\doVehicleReinforcement.sqf'; 
};



doGenerateHarassWithChopper = {
    params ["_positionToAttack"];

    _thisAvailableOpforGroup = [baseEnemyGroup,baseEnemyATGroup,baseEnemyDemoGroup];

    _thisAvailableOpforUnarmedChopperVehicle = baseEnemyUnarmedChopperGroup ;

    //Generate enemy wave
    [_thisAvailableOpforGroup#0, selectRandom _thisAvailableOpforUnarmedChopperVehicle, _positionToAttack] execVM 'enemyManagement\behaviorEngine\doVehicleReinforcement.sqf'; 
};

generatePlaneHarass = {
    params ["_positionToAttack"];

    _thisAvailableOpforFixedWing = baseFixedWingGroup ;

    //Check if there is a player in a plane
    if (count (allPlayers select {(vehicle _x ) isKindOf "Plane"}) > 0) then 
    {
        //Plane reinforcement 75%
        //Increase the probability of enemy air reinforcement when there are players in the air
        if (missionNamespace getVariable ["enableArmedAicraft", false] && (count _thisAvailableOpforFixedWing != 0 &&  random 100 < 75)) then 
        {
            //Generate enemy wave
            [selectRandom _thisAvailableOpforFixedWing, _positionToAttack] execVM 'enemyManagement\behaviorEngine\doVehicleAttackOnPosition.sqf'; 
        };
    } else 
    {
        //Plane reinforcement 25%
        if (missionNamespace getVariable ["enableArmedAicraft", false] && (count _thisAvailableOpforFixedWing != 0 &&  random 100 < 25)) then 
        {
            //Generate enemy wave
            [selectRandom _thisAvailableOpforFixedWing, _positionToAttack] execVM 'enemyManagement\behaviorEngine\doVehicleAttackOnPosition.sqf'; 
        };
    };
};

generateChopperHarass = {
    params ["_positionToAttack"];

    _thisAvailableOpforArmedChopperVehicle = baseEnemyArmedChopperGroup;

    //Generate enemy attack chopper wave
    [selectRandom _thisAvailableOpforArmedChopperVehicle, _positionToAttack] execVM 'enemyManagement\behaviorEngine\doVehicleAttackOnPosition.sqf'; 
    
};


checkOpforUnitInCombatAround = {
    params [
        ["_targetUnit", player, [objNull]],
        ["_radius", 1000, [0]]
    ];

    if (isNull _targetUnit || {!alive _targetUnit}) exitWith { 0 };

    private _originPos = getPosATL _targetUnit;
    private _unitsInArea = allUnits inAreaArray [_originPos, _radius, _radius, 0, false];

    private _combatCount = {
        alive _x &&
        {!isPlayer _x} &&
        {side _x isEqualTo east} &&
        {combatBehaviour (group _x) isEqualTo "COMBAT"}
    } count _unitsInArea;

    _combatCount
};


/*
    fn_spawnBoatPatrol.sqf
    ----------------------------------------------------------------
    Spawns N boats (default 2) with an OPFOR (EAST) crew that patrol
    around a given position.

    PARAMETERS:
        0 : ARRAY            - List of boat classnames (one is picked at random per boat)
        1 : ARRAY / OBJECT   - Center position (e.g. getMarkerPos "mrk", getPosATL player)
        2 : NUMBER           - (optional) Patrol radius in meters        (default: 800)
        3 : NUMBER           - (optional) Number of boats to spawn       (default: 2)
        4 : NUMBER           - (optional) Number of waypoints per patrol (default: 5)

    RETURNS:
        ARRAY - List of [boat, group] for each boat created

    EXAMPLE:
        private _res = [
            ["O_Boat_Armed_01_hmg_F", "O_Boat_Transport_01_F"],
            getMarkerPos "sea_marker",
            1000
        ] call compile preprocessFileLineNumbers "fn_spawnBoatPatrol.sqf";

    Run on the SERVER (or in singleplayer / editor).
*/
fn_spawnBoatPatrol =
{
    if (!isServer) exitWith { [] };

    params [
        ["_boatClasses",  [],      [[]]],
        ["_centerPos",    [0,0,0], [[], objNull]],
        ["_patrolRadius", 800,     [0]],
        ["_boatCount",    2,       [0]],
        ["_wpCount",      5,       [0]]
    ];

    // Also accept an object as position
    if (_centerPos isEqualType objNull) then { _centerPos = getPosATL _centerPos; };

    // Input validation
    if (_boatClasses isEqualTo []) exitWith {
        diag_log "[BoatPatrol] Error: classname list is empty.";
        []
    };

    // Keep only classnames that exist in the config
    _boatClasses = _boatClasses select { isClass (configFile >> "CfgVehicles" >> _x) };
    if (_boatClasses isEqualTo []) exitWith {
        diag_log "[BoatPatrol] Error: no valid classname in the list.";
        []
    };

    // ---------------------------------------------------------------
    // Local function: finds a position on deep enough water
    // params: center, max radius, min radius
    // returns [] if nothing was found
    // ---------------------------------------------------------------
    private _fnc_randomWaterPos = {
        params ["_c", "_maxR", ["_minR", 0]];
        private _res = [];
        for "_i" from 1 to 150 do {
            private _p = _c getPos [_minR + random (_maxR - _minR), random 360];
            if (surfaceIsWater _p && { (getTerrainHeightASL _p) < -2 }) exitWith {
                _res = [_p select 0, _p select 1, 0];
            };
        };
        _res
    };

    private _results = [];

    for "_b" from 1 to _boatCount do {

        // 1) Spawn position on water (close to center first, then widen the search)
        private _spawnPos = [_centerPos, 150, 0] call _fnc_randomWaterPos;
        if (_spawnPos isEqualTo []) then {
            _spawnPos = [_centerPos, _patrolRadius, 0] call _fnc_randomWaterPos;
        };
        if (_spawnPos isEqualTo []) then {
            diag_log format ["[BoatPatrol] No water found near %1 for boat %2.", _centerPos, _b];
            continue;
        };

        // 2) Create the boat
        private _class = selectRandom _boatClasses;
        private _boat  = createVehicle [_class, _spawnPos, [], 0, "NONE"];
        _boat setDir (random 360);
        _boat setPosASL [_spawnPos select 0, _spawnPos select 1, 0];

        // 3) OPFOR crew
        private _grp = createGroup [east, true];   // true = deleted when empty
        createVehicleCrew _boat;
        private _crew = crew _boat;
        _crew joinSilent _grp;                     // forces the EAST side

        // 4) Patrol behaviour
        _grp setBehaviour "SAFE";
        _grp setSpeedMode "LIMITED";
        _grp setCombatMode "YELLOW";
        _grp setFormation "COLUMN";

        // Clear any existing waypoints
        while { count waypoints _grp > 0 } do { deleteWaypoint ((waypoints _grp) select 0); };

        // 5) Random waypoints on water around the center
        private _firstWpPos = [];
        for "_w" from 1 to _wpCount do {
            private _wpPos = [_centerPos, _patrolRadius, 100] call _fnc_randomWaterPos;
            if !(_wpPos isEqualTo []) then {
                private _wp = _grp addWaypoint [_wpPos, 0];
                _wp setWaypointType "MOVE";
                _wp setWaypointCompletionRadius 50;
                _wp setWaypointBehaviour "SAFE";
                _wp setWaypointSpeed "LIMITED";
                if (_firstWpPos isEqualTo []) then { _firstWpPos = _wpPos; };
            };
        };

        // Loop the patrol
        if !(_firstWpPos isEqualTo []) then {
            private _cycle = _grp addWaypoint [_firstWpPos, 0];
            _cycle setWaypointType "CYCLE";
        };

        _results pushBack [_boat, _grp];
        diag_log format ["[BoatPatrol] Boat %1 (%2) created at %3.", _b, _class, _spawnPos];
    };

    _results
};