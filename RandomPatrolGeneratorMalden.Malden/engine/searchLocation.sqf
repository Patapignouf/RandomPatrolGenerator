getRandomLocation = 
{
	randomLocation = [];

	randomLocation
};


getRandomCenterLocations = 
{
	_size = worldSize;
	_worldCenter = (_size/2);
	_locationType = ["NameLocal","NameVillage","NameCity","NameCityCapital","CityCenter", "Airport", "Name", "SafetyZone", "StrongpointArea"];
	_smallType = ["Hill", "Area"];

	if (missionNameSpace getVariable ["allowSmallLocations", 0] == 1) then 
	{
		_locationType = _locationType + _smallType;
	};

	_LocList = nearestLocations [[_worldCenter, _worldCenter], _locationType, _size];

	//Purge noname locations
	{
		if (text _x == "") then 
		{
			_LocList = _LocList-[_x];
		};
	} foreach _LocList;

	_LocList
};

searchNearestPlayer = {
	params ["_searchPos"];

	private _players = allPlayers select { alive _x };
	if (_players isEqualTo []) exitWith { objNull };

	private _nearestPlayer = _players#0;
	private _minDist = _searchPos distance _nearestPlayer;

	{
		private _dist = _searchPos distance _x;
		if (_dist < _minDist) then {
			_minDist = _dist;
			_nearestPlayer = _x;
		};
	} forEach _players;

	_nearestPlayer
};


searchPositionInBuildingsAround = {
	params ["_center", ["_radius", 200]];

	_result = _center;
	//Garrison BM in a random building
	private _allBuildings = nearestTerrainObjects [_center, ["house", "FORTRESS", "BUNKER"], _radius, false, true];
	_allPositions = [];
	_allBuildings apply {_allPositions append (_x buildingPos -1)};

	if (count _allPositions != 0) then 
	{
		_result = (selectRandom _allPositions);
	};
	_result
};



/*
    Function: fnc_findClosestPlayerPoint
    Description: Finds the closest (point, player) pair from a given list of points
                 and all currently alive players.

    Parameters:
        0: ARRAY - List of points (positions [x, y, z] or objects)

    Return Value:
        ARRAY - [closestPoint, closestPlayer, distanceInMeters]
                Returns [[], objNull, -1] if there are no points or no valid players.
*/

fnc_findClosestPlayerPoint = {
    params [["_points", [], [[]]]];

    // Filter valid players (alive)
    private _players = allPlayers select { alive _x };

    if (_points isEqualTo [] || { _players isEqualTo [] }) exitWith {
        [[], objNull, -1]
    };

    private _bestPoint = [];
    private _bestPlayer = objNull;
    private _bestDistSqr = 1e39; // Large initial value

    {
        private _point = _x;
        // Support both position arrays and objects (e.g., GameLogic, vehicles)
        private _pointPos = if (_point isEqualType objNull) then { getPosATL _point } else { _point };

        {
            private _player = _x;
            private _playerPos = getPosATL _player;
            private _distSqr = _pointPos distanceSqr _playerPos;

            if (_distSqr < _bestDistSqr) then {
                _bestDistSqr = _distSqr;
                _bestPoint = _point;
                _bestPlayer = _player;
            };
        } forEach _players;
    } forEach _points;

    private _distance = sqrt _bestDistSqr;

    [_bestPoint, _bestPlayer, _distance]
};

getAllBigLocationsWithBuildings = {
	_tempAllLocations = [] call getRandomCenterLocations;

	//Clear location without building
	{
		//Select smallest location (mountain, forest, plains)
		if (type _x == "NameLocal" || type _x == "Hill" ) then 
		{
			//Check if there is building near the location
			if (count ((nearestTerrainObjects [locationPosition _x, ["house", "FORTRESS", "BUNKER", "BUILDING"], 150, false, true])) == 0) then 
			{
				//Remove the location
				_tempAllLocations = _tempAllLocations - [_x];
			} else 
			{
				//Debug mode to view found location
				// _name = text _x;
				// _pos = getPos _x;
				// createMarkerLocal [_name, _pos];
				// _name setMarkerTypeLocal  "selector_selectedMission";
				// _name setMarkerTextLocal  _name;
				// //_name setMarkerColorLocal _color;
			};
		};
	} foreach _tempAllLocations;
	_tempAllLocations
};



getLocationsAround = 
{
	params ["_thisLocation", "_thisRadius"];
	
	_LocList = nearestLocations [[(getPos _thisLocation) select 0, (getPos _thisLocation) select 1], ["NameLocal","NameVillage","NameCity","NameCityCapital","CityCenter","Area", "Airport", "Name", "SafetyZone", "StrongpointArea", "Hill"], _thisRadius];
	
	//Purge noname locations
	{
		if (text _x == "") then 
		{
			_LocList = _LocList-[_x];
		};
	} foreach _LocList;
	
	_LocList
};


getNearestLocationName = {
	params ["_thisPosition"];
	private _result = "";
	private _LocList = nearestLocations [_thisPosition, ["NameLocal","NameVillage","NameCity","NameCityCapital","CityCenter","Area", "Airport", "Name", "SafetyZone", "StrongpointArea", "Hill"], 400];

	if (count _Loclist != 0) then 
	{
		_result = text (_Loclist#0);
	};

	_result
};


countBuildingsAround = {
    params ["_pos", ["_radius", 100]];
    count (nearestTerrainObjects [_pos, ["house", "FORTRESS", "BUNKER", "BUILDING"], _radius, false, true])
};

getLocationsAroundWithBuilding = 
{
	params ["_thisLocation", "_thisRadius"];
	
	_LocList = nearestLocations [[(_thisLocation) select 0, (_thisLocation) select 1], ["NameLocal","NameVillage","NameCity","NameCityCapital","CityCenter","Area", "Airport", "Name", "SafetyZone", "StrongpointArea", "Hill"], _thisRadius];
	
	//Purge noname locations
	{
		if (text _x == "") then 
		{
			_LocList = _LocList-[_x];
		};
	} foreach _LocList;

	//Clear location without building
	{
		//Select smallest location (mountain, forest, plains)
		if (type _x == "NameLocal" || type _x == "Hill" ) then 
		{
			//Check if there is building near the location
			if (count ((nearestTerrainObjects [locationPosition _x, ["house", "FORTRESS", "BUNKER"], 150, false, true])) == 0) then 
			{
				//Remove the location
				_LocList = _LocList - [_x];
			};
		};
	} foreach _LocList;
	_LocList
};


isAroundWithBuilding = 
{
	params ["_thisPosition"];
	_locationPresence = true;

	//Check if there is building near the location
	if (count ((nearestTerrainObjects [_thisPosition, ["house", "FORTRESS", "BUNKER"], 150, false, true])) == 0) then 
	{
		//Remove the location
		_locationPresence = false;
	};

	_locationPresence
};

getAreaOfMission = 
{
	_listOfPOI = _this select 0;
	
	_leftmostPoints = [_listOfPOI, [], {(_x) select 0}, "ASCEND"] call BIS_fnc_sortBy;
	_leftmostPoint = _leftmostPoints select 0;
	_rightmostPoint = _leftmostPoints select ((count _leftmostPoints)-1);
	_topmostPoints = [_listOfPOI, [], {(_x) select 1}, "DESCEND"] call BIS_fnc_sortBy;
	_topmostPoint = _topmostPoints select 0;
	_bottommostPoint = _topmostPoints select ((count _topmostPoints)-1);
	_xDist =  (_rightmostPoint select 0) - (_leftmostPoint select 0);
	_yDist = (_topmostPoint select 1) - (_bottommostPoint select 1);
	_centerTrue = [(_rightmostPoint select 0)- (_xDist/2), (_topmostPoint select 1) - (_yDist/2)];

	_trgAOC = createTrigger ["EmptyDetector", _centerTrue];
	_trgAOC setTriggerArea [_xDist/1.5, _yDist/1.5, 0, true];
	_trgAOC
};


getListOfPositionsAroundTarget = 
{
	//Define parameters
	_targetPosition = _this select 0;
	_minDistance = _this select 1;
	_maxDistance = _this select 2;
	_numberOfPosition = _this select 3;
	
	private _AvalaiblePositions = [];
	
	for [{_i = 0}, {_i < _numberOfPosition}, {_i = _i + 1}] do
	{ 
		private _tempPos = [_targetPosition, (_minDistance), (_maxDistance), 8, 0, 0.30, 0, [], [[0,0,0],[0,0,0]]] call BIS_fnc_findSafePos;
		_tempPos pushBack 0;
		_AvalaiblePositions pushBack (_tempPos);
	};
	_AvalaiblePositions
};

getPositionAroundTargetNoSafeZone = 
{
	//Define parameters
	_targetPosition = _this select 0;
	_minDistance = _this select 1;
	_maxDistance = _this select 2;
	_numberOfPosition = _this select 3;
	
	AvalaiblePositions = [];
	

	AvalaiblePositions pushBack ([_targetPosition, (_minDistance), (_maxDistance), 3, 0, 0.25, 0, [], [[0,0,0],[0,0,0]]] call BIS_fnc_findSafePos);
	
	AvalaiblePositions#0
};

isLocationOnMap = {
	params ["_testedLocation"];
	_isLocationOnMap = false;

	//Test default location
	if (!([_testedLocation , [0,0,0]] call BIS_fnc_areEqual)) then 
	{

		//Test out of bound location
		if (_testedLocation select 0 > worldSize || _testedLocation select 1 > worldSize || _testedLocation select 1 < 0 || _testedLocation select 1 < 0) then 
		{
			_isLocationOnMap = true;
		};
	} else 
	{
		_isLocationOnMap = true;
	};

	_isLocationOnMap
};

//Find good positions roads near positions
findPositionsNearRoads = {
	params ["_position", "_distance", "_numberOfPositions"];

	//Result positions 
	_candidateResultPositions = [];
	
	_IEDs = [];
	_roads = _position nearroads _distance; //grabbing all roads within _distance
	//systemchat str count _roads;

	while {count _roads > 0} do {
		_rndRoad = selectRandom _roads; //picking a random road segment
		_roads = _roads select {_x distance2d _rndRoad >= 1000}; //removing any roads closer than 1km to that random segment
		//_IEDs pushback _rndroad; //store the random segment in an array for later usage

		//some markers to visualize the entire thing
		//Uncomment for debug
		// _marker = createmarker [str _rndRoad,getposatl _rndRoad];
		// _marker setmarkertype "hd_dot";
		// _marker setmarkercolor "ColorRed";
		// _marker setmarkertext format ["IED %1",_IEDs find _rndRoad];
		_candidateResultPositions pushBack (getposatl _rndRoad);
	};

	_resultPositions = [];
	if (count _candidateResultPositions > _numberOfPositions) then 
	{
		for [{_i = 0}, {_i < _numberOfPositions}, {_i = _i + 1}] do 
		{
			_resultPositions pushBack (selectRandom _candidateResultPositions); //Can be optimize, it can return same position twice
		};
	} else 
	{
		_resultPositions = _candidateResultPositions;
	};

	//that's it
	_resultPositions
};

//Search a road for a RoadBlock
findRoadBlockPosition = 
{
	params ["_startingPosition", "_maxRadius"];

	_roads = _startingPosition nearRoads _maxRadius;

	_roadsSorted = [_roads,[],{_startingPosition distance _x},"ASCEND"] call BIS_fnc_sortBy;

	_nearestRoad = _roadsSorted select 0;

	_roadConnectedTo = roadsConnectedTo _nearestRoad;

	_connectedRoad = _roadConnectedTo select 0;

	_roadCenter = getPos _nearestRoad;

	_roadDir = [_nearestRoad, _connectedRoad] call BIS_fnc_DirTo;

	[_roadCenter, _roadDir]
};


//Find closest locationPosition 
getClosest = {
	params ["_position", "_allPositions"];
	_allPositions = [_allPositions, [], {_position distance _x}, "ASCEND"] call BIS_fnc_sortBy;
	_allPositions#0;
};


getDepthAtLocation = {
	params ["_position"];
	private _depth = 0;
	private _terrainHeight = getTerrainHeightASL _position;

	if (_terrainHeight < 0) then {
		_depth = abs _terrainHeight; // On transforme la valeur négative en profondeur positive
	} else {
		_depth = 0; // On est sur la terre ferme
	};

	_depth
};

searchLocationWithWaterDepth = {
	params [["_numberOfAttempts", 3]];

	private _searchResult = [[], false];

	_positionCandidate = [nil, ["ground"]] call BIS_fnc_randomPos; // Ou une position fixe ex: [1200, 4500, 0]

	//Search max 4 times water at 20 meters deep
	for [{_i = 0}, {_i < _numberOfAttempts}, {_i = _i + 1}] do
	{ 
		_depthAtLoc = [_positionCandidate] call getDepthAtLocation;
		if (20 < _depthAtLoc) then 
		{
			_searchResult set [0, _positionCandidate];
			_searchResult set [1, true];
		} else 
		{
			_positionCandidate = [nil, ["ground"]] call BIS_fnc_randomPos;
		};
	};
	_searchResult
};


getEdgePoints = {
    params [
        ["_destination", [0,0,0], [[]], [2,3]],   // accepte [x,y] et [x,y,z]
        ["_minLength", 500, [0]]                  // longueur mini du segment (m)
    ];

    private _mapSize = worldSize;

    // Ramener la destination dans la carte
    private _destX = ((_destination select 0) max 0) min _mapSize;
    private _destY = ((_destination select 1) max 0) min _mapSize;

    private _result = [];

    for "_i" from 1 to 20 do {
        private _angle = random 360;
        private _minLen = _minLength;

        // Dernier essai : direction vers le centre de la carte, sans longueur mini
        if (_i == 20) then {
            _angle = 90 - ([_destX, _destY] getDir [_mapSize / 2, _mapSize / 2]);
            _minLen = 0;
        };

        private _dx = cos _angle;
        private _dy = sin _angle;

        // Éviter la division par zéro
        if (abs _dx < 1e-6) then { _dx = 1e-6 };
        if (abs _dy < 1e-6) then { _dy = 1e-6 };

        // Intersections de la droite avec les bandes x∈[0,size] et y∈[0,size]
        private _tx1 = (0 - _destX) / _dx;
        private _tx2 = (_mapSize - _destX) / _dx;
        private _ty1 = (0 - _destY) / _dy;
        private _ty2 = (_mapSize - _destY) / _dy;

        private _tMin = ((_tx1 min _tx2) max (_ty1 min _ty2));
        private _tMax = ((_tx1 max _tx2) min (_ty1 max _ty2));

        if ((_tMax - _tMin) >= _minLen) exitWith {
            _result = [
                [
                    ((_destX + _tMin * _dx) max 0) min _mapSize,
                    ((_destY + _tMin * _dy) max 0) min _mapSize,
                    0
                ],
                [
                    ((_destX + _tMax * _dx) max 0) min _mapSize,
                    ((_destY + _tMax * _dy) max 0) min _mapSize,
                    0
                ]
            ];
        };
    };

    _result
};


/*
	Function: getAirbaseLocation
	Locality: run on the SERVER (uses allPlayers + a server-side registry)

	Description:
		Picks a random location suitable for an air base. Two kinds of
		locations are considered:
			1) AIRPORT : any airport defined in the map config (primary or secondary).
			2) FLAT    : a large, flat, empty, dry area found by random sampling.
		Every returned location is stored in a registry, so the same place
		(or a place closer than _minSpacing to a previous one) is never
		proposed twice.

	Parameters:
		0: NUMBER - (optional) Radius of the flat/empty area required, in meters.
					Default: 60
		1: NUMBER - (optional) Minimum distance between two registered locations, in meters.
					Default: 1500
		2: NUMBER - (optional) Probability (0..1) to prefer an airport when one is still available.
					Default: 0.5
		3: NUMBER - (optional) Max number of random samples when searching a flat area.
					Default: 300
		4: NUMBER - (optional) Minimum distance to any player, in meters.
					Default: 800

	Returns:
		ARRAY - Selected position [x, y, 0], or [] if nothing suitable was found.

	Side effects:
		missionNamespace "AB_usedAirbaseLocations" : registry (array of positions)
		missionNamespace "AB_lastAirbaseType"      : "AIRPORT" or "FLAT" (type of the last result)

	Notes:
		- For airports, the returned position is the ILS position defined in the
		map config (roughly the runway threshold), not the middle of the airfield.
		- Use AB_lastAirbaseType to decide whether it makes sense to spawn a FOB
		there (you probably don't want to build a FOB on top of an airport).

	Example:
		private _pos = [] call getAirbaseLocation;
		private _pos = [80, 2000, 0.3] call getAirbaseLocation;
*/
getAirbaseLocation = {
	params [
		["_flatRadius",     60,   [0]],
		["_minSpacing",     1500, [0]],
		["_airportChance",  0.5,  [0]],
		["_maxTries",       300,  [0]],
		["_minPlayerDist",  800,  [0]]
	];

	// Registry variables (kept in missionNamespace so they survive between calls)
	private _registryVar = "AB_usedAirbaseLocations";
	private _registry    = missionNamespace getVariable [_registryVar, []];

	// ---------------------------------------------------------------------------
	// Helper: returns true if _pos is farther than _spacing from every registered location
	// ---------------------------------------------------------------------------
	private _fnc_isFree = {
		params ["_pos", "_registry", "_spacing"];
		(_registry findIf { (_x distance2D _pos) < _spacing }) == -1
	};

	// ---------------------------------------------------------------------------
	// Helper: reads every airport (primary + secondary) from the map config
	// ---------------------------------------------------------------------------
	private _fnc_getAirports = {
		private _world = configFile >> "CfgWorlds" >> worldName;
		private _list  = [];

		// Primary airport
		private _ils = getArray (_world >> "ilsPosition");
		if (count _ils >= 2 && { !(_ils isEqualTo [0, 0]) }) then {
			_list pushBack [_ils select 0, _ils select 1, 0];
		};

		// Secondary airports
		private _secondary = _world >> "SecondaryAirports";
		for "_i" from 0 to ((count _secondary) - 1) do {
			private _cfg = _secondary select _i;
			if (isClass _cfg) then {
				private _p = getArray (_cfg >> "ilsPosition");
				if (count _p >= 2 && { !(_p isEqualTo [0, 0]) }) then {
					_list pushBack [_p select 0, _p select 1, 0];
				};
			};
		};

		_list
	};

	// Airports that are still available (not registered, not next to a player)
	// (_x is shadowed inside findIf, so the airport is stored in a local variable first)
	private _freeAirports = (call _fnc_getAirports) select {
		private _airport = _x;
		([_airport, _registry, _minSpacing] call _fnc_isFree)
		&& { (allPlayers findIf { (_x distance2D _airport) < _minPlayerDist }) == -1 }
	};

	private _selected = [];
	private _type     = "";

	// ---------------------------------------------------------------------------
	// 1) Try an airport first (according to _airportChance)
	// ---------------------------------------------------------------------------
	if ((count _freeAirports) > 0 && { random 1 < _airportChance }) then {
		_selected = selectRandom _freeAirports;
		_type     = "AIRPORT";
	};

	// ---------------------------------------------------------------------------
	// 2) Otherwise search a big flat empty area by random sampling
	// ---------------------------------------------------------------------------
	if (_selected isEqualTo []) then {
		private _margin = _flatRadius + 200;               // stay away from map borders
		private _range  = worldSize - (2 * _margin);

		if (_range > 0) then {
			for "_i" from 1 to _maxTries do {
				private _p = [_margin + random _range, _margin + random _range, 0];

				private _ok = !(surfaceIsWater _p)
					// not too close to a previous location
					&& { [_p, _registry, _minSpacing] call _fnc_isFree }
					// not next to a player
					&& { (allPlayers findIf { (_x distance2D _p) < _minPlayerDist }) == -1 }
					// flat and free of objects (max gradient 0.1, no water)
					&& { (count (_p isFlatEmpty [_flatRadius, -1, 0.1, _flatRadius / 2, 0, false, objNull])) > 0 }
					// no buildings / power lines / walls around
					&& { (count (nearestTerrainObjects [_p, ["BUILDING", "HOUSE", "POWER LINES", "WALL", "FENCE"], _flatRadius + 20, false])) == 0 };

				// exitWith at loop-body level -> leaves the for loop
				if (_ok) exitWith {
					_selected = _p;
					_type     = "FLAT";
				};
			};
		};
	};

	// ---------------------------------------------------------------------------
	// 3) Fallback: flat search failed -> use an airport if one is left
	// ---------------------------------------------------------------------------
	if (_selected isEqualTo [] && { (count _freeAirports) > 0 }) then {
		_selected = selectRandom _freeAirports;
		_type     = "AIRPORT";
	};

	// Nothing found at all
	if (_selected isEqualTo []) exitWith {
		diag_log "[AB_fnc_findAirbaseLocation] No suitable location found.";
		[]
	};

	// ---------------------------------------------------------------------------
	// Register the location so it is never proposed again
	// ---------------------------------------------------------------------------
	_registry pushBack _selected;
	missionNamespace setVariable [_registryVar, _registry];
	missionNamespace setVariable ["AB_lastAirbaseType", _type];

	diag_log format ["[AB_fnc_findAirbaseLocation] %1 selected at %2", _type, _selected];

	// Return value
	_selected

};