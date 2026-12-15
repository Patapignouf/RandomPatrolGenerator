/*
	RPG_ConquestProgress.sqf

	Conquest progress persistence for the game mode.
	To be included from start.sqf with:  #include "RPG_ConquestProgress.sqf"

	The progress is stored in the profileNamespace of the machine running these
	functions (the admin, i.e. the player who sets up the mission), in a variable
	that is specific to the current map:  "RPG_ConquestProgress_<worldName>"

	Data layout (array, kept in missionNamespace as "RPG_ConquestData" while the
	mission is running, and mirrored to the profileNamespace on save):

		[
			0: version              (NUMBER)  data format version
			1: initBlueforLocation  (ARRAY)   Blufor base position, [] if not set yet
			2: civilMainTown        (ARRAY)   main civilian town position, [] if not set yet
			3: nextPoiId            (NUMBER)  counter used to generate unique POI ids
			4: pois                 (ARRAY)   list of POI entries
			5: credits              (NUMBER)  credits available to buy vehicles, etc.
			6: forwardBase          (ARRAY)   forward Blufor base position, [] if none
			7: unlockedVehicles     (ARRAY)   class names (STRING) of vehicles unlocked so far
		]

	POI entry layout:

		[
			0: id        (STRING)  unique id, e.g. "POI_3"
			1: type      (STRING)  free-form type, e.g. "OUTPOST", "RADIO_TOWER", "VILLAGE"
			2: position  (ARRAY)   [x, y, z]
			3: status    (STRING)  free-form status, e.g. "UNDISCOVERED", "ENEMY", "CAPTURED"
		]

	Public functions:
		RPG_fnc_conquestLoad
		RPG_fnc_conquestSave
		RPG_fnc_conquestReset
		RPG_fnc_conquestHasProgress
		RPG_fnc_conquestSetBlueforBase
		RPG_fnc_conquestGetBlueforBase
		RPG_fnc_conquestSetCivilTown
		RPG_fnc_conquestGetCivilTown
		RPG_fnc_conquestSetForwardBase
		RPG_fnc_conquestGetForwardBase
		RPG_fnc_conquestClearForwardBase
		RPG_fnc_conquestSetCredits
		RPG_fnc_conquestGetCredits
		RPG_fnc_conquestAddCredits
		RPG_fnc_conquestTrySpendCredits
		RPG_fnc_conquestUnlockVehicle
		RPG_fnc_conquestUnlockVehicles
		RPG_fnc_conquestLockVehicle
		RPG_fnc_conquestIsVehicleUnlocked
		RPG_fnc_conquestGetUnlockedVehicles
		RPG_fnc_conquestSetUnlockedVehicles
		RPG_fnc_conquestRegisterPOI
		RPG_fnc_conquestUpdatePOIStatus
		RPG_fnc_conquestGetPOI
		RPG_fnc_conquestGetPOIs
*/

// ---------------------------------------------------------------------------
// Constants
// ---------------------------------------------------------------------------

// Version of the saved data format (bump it if the layout above changes)
#define RPG_CQ_DATA_VERSION 3

// Indexes of the main data array
#define RPG_CQ_IDX_VERSION  0
#define RPG_CQ_IDX_BLUFOR   1
#define RPG_CQ_IDX_TOWN     2
#define RPG_CQ_IDX_NEXT_ID  3
#define RPG_CQ_IDX_POIS     4
#define RPG_CQ_IDX_CREDITS  5
#define RPG_CQ_IDX_FWD_BASE 6
#define RPG_CQ_IDX_VEHICLES 7

// Number of elements of the main data array
#define RPG_CQ_DATA_SIZE    8

// Indexes of a POI entry
#define RPG_CQ_POI_ID       0
#define RPG_CQ_POI_TYPE     1
#define RPG_CQ_POI_POS      2
#define RPG_CQ_POI_STATUS   3

// Status given to a POI when none is specified at registration time
#define RPG_CQ_DEFAULT_POI_STATUS "UNDISCOVERED"

// Two POIs of the same type closer than this distance (in meters) are
// considered to be the same POI (prevents duplicates when regenerating)
#define RPG_CQ_POI_MERGE_DISTANCE 1

// ---------------------------------------------------------------------------
// Internal helpers
// ---------------------------------------------------------------------------

/*
	Returns the name of the profileNamespace variable for the current map.
	Return: STRING
*/
RPG_fnc_conquestGetProfileVarName = {
	format ["RPG_ConquestProgress_%1", worldName]
};

/*
	Returns a fresh, empty data array.
	Return: ARRAY
*/
RPG_fnc_conquestCreateEmptyData = {
	[RPG_CQ_DATA_VERSION, [], [], 0, [], 0, [], []]
};

/*
	Returns the data array currently held in memory (loads it first if needed).
	The returned array is a reference: modifying it modifies the in-memory data.
	Return: ARRAY
*/
RPG_fnc_conquestGetData = {
	private _data = missionNamespace getVariable ["RPG_ConquestData", []];

	if (_data isEqualTo []) then {
		_data = call RPG_fnc_conquestLoad;
	};

	_data
};

// ---------------------------------------------------------------------------
// Load / save / reset
// ---------------------------------------------------------------------------

/*
	Loads the progress of the current map from the profileNamespace into
	missionNamespace ("RPG_ConquestData"). If nothing valid is found, an empty
	data set is created in memory (nothing is written to the profile yet).

	Return: ARRAY - the loaded data
*/
RPG_fnc_conquestLoad = {
	private _varName = call RPG_fnc_conquestGetProfileVarName;
	private _saved = profileNamespace getVariable [_varName, []];

	// Migrate older formats step by step (1 -> 2 -> 3)
	// Version 1 -> 2: credits and forward base were added
	if (
		_saved isEqualType []
		&& {count _saved == 5}
		&& {(_saved select RPG_CQ_IDX_VERSION) isEqualTo 1}
	) then {
		_saved = +_saved;
		_saved set [RPG_CQ_IDX_VERSION, 2];
		_saved pushBack 0;   // credits
		_saved pushBack [];  // forward base
	};

	// Version 2 -> 3: unlocked vehicles were added
	if (
		_saved isEqualType []
		&& {count _saved == 7}
		&& {(_saved select RPG_CQ_IDX_VERSION) isEqualTo 2}
	) then {
		_saved = +_saved;
		_saved set [RPG_CQ_IDX_VERSION, 3];
		_saved pushBack [];  // unlocked vehicles
	};

	// Validate the saved value: right type, right size, right version
	private _isValid = _saved isEqualType []
		&& {count _saved == RPG_CQ_DATA_SIZE}
		&& {(_saved select RPG_CQ_IDX_VERSION) isEqualTo RPG_CQ_DATA_VERSION};

	private _data = if (_isValid) then {
		// Deep copy so the in-memory data never aliases the profile data
		+_saved
	} else {
		call RPG_fnc_conquestCreateEmptyData
	};

	missionNamespace setVariable ["RPG_ConquestData", _data];

	_data
};

/*
	Writes the in-memory progress to the profileNamespace and flushes it to disk.

	Return: BOOL - true
*/
RPG_fnc_conquestSave = {
	private _varName = call RPG_fnc_conquestGetProfileVarName;
	private _data = call RPG_fnc_conquestGetData;

	// Store a deep copy so later in-memory changes do not silently alter the profile
	profileNamespace setVariable [_varName, +_data];
	saveProfileNamespace;

	true
};

/*
	Erases the saved progress of the current map (profile and memory).

	Return: BOOL - true
*/
RPG_fnc_conquestReset = {
	private _varName = call RPG_fnc_conquestGetProfileVarName;

	profileNamespace setVariable [_varName, nil];
	saveProfileNamespace;

	missionNamespace setVariable ["RPG_ConquestData", call RPG_fnc_conquestCreateEmptyData];

	true
};

/*
	Tells whether there is a progress to resume on the current map
	(a Blufor base, a forward base or at least one POI has been stored).

	Return: BOOL
*/
RPG_fnc_conquestHasProgress = {
	private _data = call RPG_fnc_conquestGetData;

	!((_data select RPG_CQ_IDX_BLUFOR) isEqualTo [])
	|| {!((_data select RPG_CQ_IDX_FWD_BASE) isEqualTo [])}
	|| {count (_data select RPG_CQ_IDX_POIS) > 0}
};

// ---------------------------------------------------------------------------
// Blufor base and main civilian town
// ---------------------------------------------------------------------------

/*
	Stores the location of the Blufor base (initBlueforLocation).

	Params:
		0: ARRAY or OBJECT - position of the base
		1: BOOL (optional, default true) - save to the profile immediately

	Return: BOOL - true
*/
RPG_fnc_conquestSetBlueforBase = {
	params ["_position", ["_autoSave", true]];

	if (_position isEqualType objNull) then {
		_position = getPosATL _position;
	};

	private _data = call RPG_fnc_conquestGetData;
	_data set [RPG_CQ_IDX_BLUFOR, +_position];

	if (_autoSave) then { call RPG_fnc_conquestSave; };

	true
};

/*
	Returns the stored Blufor base location.
	Return: ARRAY - position, or [] if not set
*/
RPG_fnc_conquestGetBlueforBase = {
	+((call RPG_fnc_conquestGetData) select RPG_CQ_IDX_BLUFOR)
};

/*
	Stores the location of the main civilian town.

	Params:
		0: ARRAY or OBJECT - position of the town
		1: BOOL (optional, default true) - save to the profile immediately

	Return: BOOL - true
*/
RPG_fnc_conquestSetCivilTown = {
	params ["_position", ["_autoSave", true]];

	if (_position isEqualType objNull) then {
		_position = getPosATL _position;
	};

	private _data = call RPG_fnc_conquestGetData;
	_data set [RPG_CQ_IDX_TOWN, +_position];

	if (_autoSave) then { call RPG_fnc_conquestSave; };

	true
};

/*
	Returns the stored main civilian town location.
	Return: ARRAY - position, or [] if not set
*/
RPG_fnc_conquestGetCivilTown = {
	+((call RPG_fnc_conquestGetData) select RPG_CQ_IDX_TOWN)
};

// ---------------------------------------------------------------------------
// Forward Blufor base
// ---------------------------------------------------------------------------

/*
	Stores the location of the forward Blufor base.
	Calling it again replaces the previous location.

	Params:
		0: ARRAY or OBJECT - position of the forward base
		1: BOOL (optional, default true) - save to the profile immediately

	Return: BOOL - true
*/
RPG_fnc_conquestSetForwardBase = {
	params ["_position", ["_autoSave", true]];

	if (_position isEqualType objNull) then {
		_position = getPosATL _position;
	};

	private _data = call RPG_fnc_conquestGetData;
	_data set [RPG_CQ_IDX_FWD_BASE, +_position];

	if (_autoSave) then { call RPG_fnc_conquestSave; };

	true
};

/*
	Returns the stored forward base location.
	Return: ARRAY - position, or [] if there is none
*/
RPG_fnc_conquestGetForwardBase = {
	+((call RPG_fnc_conquestGetData) select RPG_CQ_IDX_FWD_BASE)
};

/*
	Removes the forward base (e.g. when it is destroyed or dismantled).

	Params:
		0: BOOL (optional, default true) - save to the profile immediately

	Return: BOOL - true
*/
RPG_fnc_conquestClearForwardBase = {
	params [["_autoSave", true]];

	private _data = call RPG_fnc_conquestGetData;
	_data set [RPG_CQ_IDX_FWD_BASE, []];

	if (_autoSave) then { call RPG_fnc_conquestSave; };

	true
};

// ---------------------------------------------------------------------------
// Credits
// ---------------------------------------------------------------------------

/*
	Sets the credits to an absolute value (clamped to 0 or more).

	Params:
		0: NUMBER - new amount of credits
		1: BOOL (optional, default true) - save to the profile immediately

	Return: NUMBER - the new amount of credits
*/
RPG_fnc_conquestSetCredits = {
	params ["_amount", ["_autoSave", true]];

	_amount = (round _amount) max 0;

	private _data = call RPG_fnc_conquestGetData;
	_data set [RPG_CQ_IDX_CREDITS, _amount];

	if (_autoSave) then { call RPG_fnc_conquestSave; };

	_amount
};

/*
	Returns the current amount of credits (as loaded from the profile or
	modified since).

	Return: NUMBER
*/
RPG_fnc_conquestGetCredits = {
	(call RPG_fnc_conquestGetData) select RPG_CQ_IDX_CREDITS
};

/*
	Adds credits to the current amount. Use a negative value to remove credits
	without any check (the result never goes below 0). To pay for something,
	prefer RPG_fnc_conquestTrySpendCredits.

	Params:
		0: NUMBER - amount to add (can be negative)
		1: BOOL (optional, default true) - save to the profile immediately

	Return: NUMBER - the new amount of credits
*/
RPG_fnc_conquestAddCredits = {
	params ["_delta", ["_autoSave", true]];

	private _current = call RPG_fnc_conquestGetCredits;

	[_current + _delta, _autoSave] call RPG_fnc_conquestSetCredits
};

/*
	Spends credits only if there are enough of them (e.g. to buy a vehicle).

	Params:
		0: NUMBER - cost
		1: BOOL (optional, default true) - save to the profile immediately

	Return: BOOL - true if the credits were spent, false if not enough credits
*/
RPG_fnc_conquestTrySpendCredits = {
	params ["_cost", ["_autoSave", true]];

	private _current = call RPG_fnc_conquestGetCredits;

	if (_cost < 0 || {_current < _cost}) exitWith { false };

	[_current - _cost, _autoSave] call RPG_fnc_conquestSetCredits;

	true
};

// ---------------------------------------------------------------------------
// Unlocked vehicles
// ---------------------------------------------------------------------------

/*
	Unlocks a vehicle for the campaign. Does nothing if it is already unlocked.
	Class names are compared case-insensitively (as Arma does) and stored as given.

	Params:
		0: STRING - vehicle class name (e.g. "B_MRAP_01_hmg_F")
		1: BOOL (optional, default true) - save to the profile immediately

	Return: BOOL - true if newly unlocked, false if already unlocked or invalid class name
*/
RPG_fnc_conquestUnlockVehicle = {
	params ["_className", ["_autoSave", true]];

	if !(_className isEqualType "") exitWith { false };
	if (_className isEqualTo "") exitWith { false };

	// Already unlocked: nothing to do
	if ([_className] call RPG_fnc_conquestIsVehicleUnlocked) exitWith { false };

	private _data = call RPG_fnc_conquestGetData;
	(_data select RPG_CQ_IDX_VEHICLES) pushBack _className;

	if (_autoSave) then { call RPG_fnc_conquestSave; };

	true
};

/*
	Unlocks several vehicles at once, with a single write to the profile.

	Params:
		0: ARRAY of STRING - vehicle class names
		1: BOOL (optional, default true) - save to the profile immediately

	Return: NUMBER - how many vehicles were newly unlocked
*/
RPG_fnc_conquestUnlockVehicles = {
	params ["_classNames", ["_autoSave", true]];

	private _count = 0;

	{
		// Do not save on each vehicle, save once at the end
		if ([_x, false] call RPG_fnc_conquestUnlockVehicle) then {
			_count = _count + 1;
		};
	} forEach _classNames;

	if (_autoSave && {_count > 0}) then { call RPG_fnc_conquestSave; };

	_count
};

/*
	Removes a vehicle from the unlocked list (e.g. a campaign setback).

	Params:
		0: STRING - vehicle class name
		1: BOOL (optional, default true) - save to the profile immediately

	Return: BOOL - true if it was unlocked and has been removed, false otherwise
*/
RPG_fnc_conquestLockVehicle = {
	params ["_className", ["_autoSave", true]];

	private _data = call RPG_fnc_conquestGetData;
	private _vehicles = _data select RPG_CQ_IDX_VEHICLES;

	private _lowerName = toLower _className;
	private _index = _vehicles findIf { (toLower _x) isEqualTo _lowerName };

	if (_index < 0) exitWith { false };

	_vehicles deleteAt _index;

	if (_autoSave) then { call RPG_fnc_conquestSave; };

	true
};

/*
	Tells whether a vehicle is unlocked.

	Params:
		0: STRING - vehicle class name

	Return: BOOL
*/
RPG_fnc_conquestIsVehicleUnlocked = {
	params ["_className"];

	private _vehicles = (call RPG_fnc_conquestGetData) select RPG_CQ_IDX_VEHICLES;
	private _lowerName = toLower _className;

	(_vehicles findIf { (toLower _x) isEqualTo _lowerName }) >= 0
};

/*
	Returns a copy of the list of unlocked vehicles.

	Return: ARRAY of STRING
*/
RPG_fnc_conquestGetUnlockedVehicles = {
	+((call RPG_fnc_conquestGetData) select RPG_CQ_IDX_VEHICLES)
};

/*
	Replaces the whole list of unlocked vehicles (duplicates and invalid
	entries are discarded).

	Params:
		0: ARRAY of STRING - vehicle class names
		1: BOOL (optional, default true) - save to the profile immediately

	Return: NUMBER - number of vehicles in the new list
*/
RPG_fnc_conquestSetUnlockedVehicles = {
	params ["_classNames", ["_autoSave", true]];

	private _data = call RPG_fnc_conquestGetData;

	// Start from an empty list, then unlock each class name (handles duplicates)
	_data set [RPG_CQ_IDX_VEHICLES, []];
	[_classNames, false] call RPG_fnc_conquestUnlockVehicles;

	if (_autoSave) then { call RPG_fnc_conquestSave; };

	count (_data select RPG_CQ_IDX_VEHICLES)
};

// ---------------------------------------------------------------------------
// Points of interest
// ---------------------------------------------------------------------------

/*
	Registers a point of interest when it is generated.
	If a POI of the same type already exists at (almost) the same position,
	nothing is added and the existing POI id is returned. This makes it safe to
	call this function again when the mission regenerates POIs from a saved state.

	Params:
		0: STRING - POI type (free-form, e.g. "OUTPOST")
		1: ARRAY or OBJECT - POI position
		2: STRING (optional, default "UNDISCOVERED") - initial status
		3: BOOL (optional, default true) - save to the profile immediately
		   (pass false when registering many POIs in a row, then call
		   RPG_fnc_conquestSave once at the end)

	Return: STRING - id of the POI (new or already existing)
*/
RPG_fnc_conquestRegisterPOI = {
	params [
		"_type",
		"_position",
		["_status", RPG_CQ_DEFAULT_POI_STATUS],
		["_autoSave", true]
	];

	if (_position isEqualType objNull) then {
		_position = getPosATL _position;
	};

	private _data = call RPG_fnc_conquestGetData;
	private _pois = _data select RPG_CQ_IDX_POIS;

	// Look for an already registered POI of the same type at the same place
	private _existingIndex = _pois findIf {
		(_x select RPG_CQ_POI_TYPE) isEqualTo _type
		&& {((_x select RPG_CQ_POI_POS) distance2D _position) < RPG_CQ_POI_MERGE_DISTANCE}
	};

	if (_existingIndex >= 0) exitWith {
		(_pois select _existingIndex) select RPG_CQ_POI_ID
	};

	// Generate a unique id from the persistent counter
	private _nextId = _data select RPG_CQ_IDX_NEXT_ID;
	private _poiId = format ["POI_%1", _nextId];
	_data set [RPG_CQ_IDX_NEXT_ID, _nextId + 1];

	_pois pushBack [_poiId, _type, +_position, _status];

	if (_autoSave) then { call RPG_fnc_conquestSave; };

	_poiId
};

/*
	Updates the status of a point of interest.

	Params:
		0: STRING - POI id (as returned by RPG_fnc_conquestRegisterPOI)
		1: STRING - new status
		2: BOOL (optional, default true) - save to the profile immediately

	Return: BOOL - true if the POI was found, false otherwise
*/
RPG_fnc_conquestUpdatePOIStatus = {
	params ["_poiId", "_newStatus", ["_autoSave", true]];

	private _data = call RPG_fnc_conquestGetData;
	private _pois = _data select RPG_CQ_IDX_POIS;

	private _index = _pois findIf { (_x select RPG_CQ_POI_ID) isEqualTo _poiId };

	if (_index < 0) exitWith {
		diag_log format ["[RPG_Conquest] Unknown POI id '%1', status not updated.", _poiId];
		false
	};

	(_pois select _index) set [RPG_CQ_POI_STATUS, _newStatus];

	if (_autoSave) then { call RPG_fnc_conquestSave; };

	true
};

/*
	Returns a copy of a POI entry.

	Params:
		0: STRING - POI id

	Return: ARRAY - [id, type, position, status], or [] if not found
*/
RPG_fnc_conquestGetPOI = {
	params ["_poiId"];

	private _pois = (call RPG_fnc_conquestGetData) select RPG_CQ_IDX_POIS;
	private _index = _pois findIf { (_x select RPG_CQ_POI_ID) isEqualTo _poiId };

	if (_index < 0) exitWith { [] };

	+(_pois select _index)
};

/*
	Returns a copy of the stored POIs, optionally filtered by type and/or status.

	Params:
		0: STRING (optional, default "") - type filter, "" means any type
		1: STRING (optional, default "") - status filter, "" means any status

	Return: ARRAY - list of [id, type, position, status]
*/
RPG_fnc_conquestGetPOIs = {
	params [["_type", ""], ["_status", ""]];

	private _pois = (call RPG_fnc_conquestGetData) select RPG_CQ_IDX_POIS;

	private _result = _pois select {
		(_type isEqualTo "" || {(_x select RPG_CQ_POI_TYPE) isEqualTo _type})
		&& {_status isEqualTo "" || {(_x select RPG_CQ_POI_STATUS) isEqualTo _status}}
	};

	+_result
};
