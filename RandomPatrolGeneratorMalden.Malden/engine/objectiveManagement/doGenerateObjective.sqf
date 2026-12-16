#include "..\..\objectGenerator\vehicleManagement.sqf"
#include "..\..\enemyManagement\generationEngine\hostileGroupManager.sqf"

generateObjective =
{
	params ["_avalaibleTypeOfObj","_possibleObjectivePosition", "_generateShop"];

	//Log objective generation
	diag_log format ["RPG_generateObjective : _avalaibleTypeOfObj = %1, _possibleObjectivePosition = %2, _generateShop = %3", _avalaibleTypeOfObj, _possibleObjectivePosition, _generateShop];

	//Init mission objective status
	_completedObjectives = missionNamespace getVariable ["completedObjectives",[]];
	_missionObjectives = missionNamespace getVariable ["MissionObjectives",[]];
	_missionUncompletedObjectives = missionNamespace getVariable ["missionUncompletedObjectives",_missionObjectives];
	_warEra = missionNamespace getVariable "warEra";
	_basicEnemyGroups = [[opFaction, "BASIC"] call getBasicUnitsGroup, [opFaction, "AT"] call getBasicUnitsGroup];

	//Generate a new objective
	SupplyObjects =  [];
	SelectedObjectives = [];
	publicvariable "SupplyObjects";
	publicvariable "SelectedObjectives";
	
	//Define objective type
	currentObjType = selectRandom _avalaibleTypeOfObj;
	
	//Define objective position
	_selectedObjectivePosition = selectRandom _possibleObjectivePosition;
	_possibleObjectivePosition = _possibleObjectivePosition - [_selectedObjectivePosition];

	//GenerateAnimals 
	[[_selectedObjectivePosition, 40, 200, 7, 0, 0, 0, [], [[0,0,0],[0,0,0]]] call BIS_fnc_findSafePos] call doGenerateAnimalGroup;

	//Generate Jammed antenna 
	if ((missionNameSpace getVariable ["enableGPSJammerOnMap", 1]) == 1) then 
	{
		//20% chance to generate antenna
		if (random 100 < 20) then 
		{
			[_selectedObjectivePosition] call generateJammedAntenna;
		};
	};

	//GenerateShop Box
	if (_generateShop) then 
	{
		diag_log format ["RPG_generateObjective : start generate shop"];

		_boxLocation = ([_selectedObjectivePosition, 1, 60, 1, 0, 20, 0, [], [_selectedObjectivePosition, _selectedObjectivePosition]] call BIS_fnc_findSafePos);

		_boxObject = createVehicle ["Box_FIA_Wps_F", _boxLocation, [], 0, "NONE"];

		clearWeaponCargoGlobal _boxObject;
		clearMagazineCargoGlobal _boxObject;
		clearItemCargoGlobal _boxObject;
		clearBackpackCargoGlobal _boxObject;

		//Add shop to the box
		[_boxObject, [format ["<img size='2' image='\a3\ui_f_oldman\data\IGUI\Cfg\holdactions\map_ca.paa'/><t size='1'>%1</t>", localize "RPG_GUI_GENERAL_WEAPON_SHOP"],{
				params ["_object","_caller","_ID","_thisObjective"];
				[[[false, "OPFOR"]], "GUI\weaponShopGUI\weaponShopGUI.sqf"] remoteExec ['BIS_fnc_execVM', _caller];
			},[],10,true,false,"","_target distance _this <4"]] remoteExec ["addAction", 0, true];

		//Remove weapon shop if the box has been destroyed
		_boxObject addEventHandler ["Killed", {
			params ["_unit", "_killer", "_instigator", "_useEffects"];

			//Remove all actions
			[_unit] remoteExec ["removeAllEventHandlers", 0, true];
			[_unit] remoteExec ["removeAllActions", 0, true];
		}];

		diag_log format ["RPG_generateObjective : end generate shop"];
	};

	
	//Generate mission environement
	diag_log format ["RPG_generateObjective : start generate mission environement"];
	switch (currentObjType) do 
	{
		case "defendArea":
		{
			//Populate the area with only civilian randomly
			if (random 100 > 50) then 
			{
				[civilian_group, ((_selectedObjectivePosition) findEmptyPosition [5, 60]), civilian, "Civilian"] call doGenerateEnemyGroup;
			};

			//Generate mission objectives
			diag_log format ["_selectedObjectivePosition %1", _selectedObjectivePosition];
			_objectiveCreated = [currentObjType, _selectedObjectivePosition] call generateObjectiveObject; 

		};
		case "hostage":
		{
			//Populate biggest buildings with opfor
			_tempSelectedObjectivePosition = [_selectedObjectivePosition, 200, _basicEnemyGroups] call generateOpforInBiggestBuildings;
			_selectedObjectivePosition = _tempSelectedObjectivePosition;

			//Generate mission objectives
			diag_log format ["_selectedObjectivePosition %1", _selectedObjectivePosition];
			_objectiveCreated = [currentObjType, _selectedObjectivePosition] call generateObjectiveObject; 
		};
		case "destroyer":
		{
			//Add opfor destroyer
			_resultSearchLoc =  [10] call searchLocationWithWaterDepth;
			if (_resultSearchLoc#1) then 
			{
				_pos = _resultSearchLoc#0;
				if (!isNil"initBlueforLocation") then 
				{
					if (400 < initBlueforLocation distance _pos) then //Spawn at least at 400m from blufor
					{
						[_pos, true] execVM 'enemyManagement\generationEngine\generateDestroyer.sqf';
						[currentObjType, _pos] call generateObjectiveObject; 
					};
				} else {
					[_pos, true] execVM 'enemyManagement\generationEngine\generateDestroyer.sqf';
					[currentObjType, _pos] call generateObjectiveObject; 
				};
			};
		};
		default
		{
			//Generate mission objectives
			diag_log format ["_selectedObjectivePosition %1", _selectedObjectivePosition];
			_objectiveCreated = [currentObjType, _selectedObjectivePosition] call generateObjectiveObject; 

			if (random 100 < 10 && _warEra != 0) then 
			{
				//10% objective with hostile almost only civilian
				//Not avalaible on WWII era
				_handlePOIGeneration = [_basicEnemyGroups, baseEnemyVehicleGroup, baseEnemyLightArmoredVehicleGroup, baseEnemyHeavyArmoredVehicleGroup, civilian_group, _selectedObjectivePosition, _objectiveCreated] execVM 'enemyManagement\generationEngine\generateHostileCivPOI.sqf'; 
				waitUntil {isNull _handlePOIGeneration};
			} else 
			{
				//90% normal objective with opfor forces 
				_handlePOIGeneration = objNull;
				if ((missionNamespace getVariable "enableCiviliansOnObjectives") == 1) then 
				{
					_handlePOIGeneration = [baseEnemyVehicleGroup, baseEnemyLightArmoredVehicleGroup, baseEnemyHeavyArmoredVehicleGroup, baseEnemyTurretGroup, civilian_group, _selectedObjectivePosition, _objectiveCreated] execVM 'enemyManagement\generationEngine\generatePOI.sqf'; 
				} else 
				{
					_handlePOIGeneration = [baseEnemyVehicleGroup, baseEnemyLightArmoredVehicleGroup, baseEnemyHeavyArmoredVehicleGroup, baseEnemyTurretGroup, [], _selectedObjectivePosition, _objectiveCreated] execVM 'enemyManagement\generationEngine\generatePOI.sqf'; 
				};
				waitUntil {isNull _handlePOIGeneration};
			};

			//Generate outpost
			_numberOfOutpostDesired = selectRandom [0,0,1,1,2];
			for [{_outpostIndex = 0}, {_outpostIndex < _numberOfOutpostDesired}, {_outpostIndex = _outpostIndex + 1}] do
			{	
				[_selectedObjectivePosition] call generateOutpost;
			};

			//If there are no building near operation area
			if (!([_selectedObjectivePosition] call isAroundWithBuilding) && ((missionNamespace getVariable ["addFOBOnObjective",1]) == 1)) then 
			{
				_spawnAttempts = 0;
				// _mapBorder = [
				// 	[-5000, call BIS_fnc_mapSize + 5000,0], [50, -5000,0], //left rectangle
				// 	[-5000, call BIS_fnc_mapSize + 5000,0], [call BIS_fnc_mapSize+5000, call BIS_fnc_mapSize,0], //Top rectangle
				// 	[call BIS_fnc_mapSize, call BIS_fnc_mapSize + 5000,0], [call BIS_fnc_mapSize  +5000, -5000,0], //Right rectangle
				// 	[-5000, 50,0], [call BIS_fnc_mapSize  +5000, -5000,0] //left rectangle
				// ];

				[_selectedObjectivePosition, allUnits select {side _x == opfor && (_selectedObjectivePosition distance _x < 180 )}] call generateObjectiveOpforBase;
				
				//Cut grass of FOB
				_thisTriggerGrassCutter = createTrigger ["EmptyDetector", _selectedObjectivePosition];
				_thisTriggerGrassCutter setTriggerArea [50, 50, 0, true];
				[_thisTriggerGrassCutter, 20, 20] execvm "engine\grassCutter.sqf";

				// _OpforFobLocation = [_selectedObjectivePosition, 0, (200), 20, 0, 0.20, 0, [_mapBorder], [[0,0,0],[0,0,0]]] call BIS_fnc_findSafePos;
				// while {([_OpforFobLocation] call isLocationOnMap) && _spawnAttempts <10} do 
				// {
				// 	_OpforFobLocation = [initCityLocation, 400, (aoSize+1500), 30, 0, 0.20, 0, [_mapBorder], [[0,0,0],[0,0,0]]] call BIS_fnc_findSafePos;
				// 	_spawnAttempts = _spawnAttempts +1;
				// };
				// hint format ["%1", _OpforFobLocation];
				// if (!([_OpforFobLocation] call isLocationOnMap)) then 
				// {
				// 	[_OpforFobLocation, allUnits select {side _x == opfor && (_selectedObjectivePosition distance _x < 180 )}] call generateObjectiveOpforBase;
				// };
			};
		};
	};

	diag_log format ["RPG_generateObjective : end generate mission environement, returned position %1", _possibleObjectivePosition];

	//Return objective selected location
	_possibleObjectivePosition;
};
   

generateObjectives = {
	params ["_avalaibleTypeOfObjList","_possibleObjectivePositions", "_numberOfObjPerPosition", ["_controlObjectiveLimit", true]];

	//Log objective generation
	diag_log format ["RPG_generateObjectives : _avalaibleTypeOfObjList = %1, _possibleObjectivePositions = %2, _numberOfObjPerPosition = %3", _avalaibleTypeOfObjList, _possibleObjectivePositions, _numberOfObjPerPosition];
	
	_possibleObjectivePositionResult = objNull;

	//Add weapon shop
	_mustGenerateShop = (missionNameSpace getVariable ["enableOpforWeaponShop",1] == 2);

	for [{_indexObj = 0}, {_indexObj < _numberOfObjPerPosition}, {_indexObj = _indexObj + 1}] do
	{
		if ((maxObjectivesGeneratedSetting != count MissionObjectives) || (!_controlObjectiveLimit)) then 
		{
			//Generate mission
			_possibleObjectivePositionResult = [_avalaibleTypeOfObjList, _possibleObjectivePositions, _mustGenerateShop] call generateObjective;
			_mustGenerateShop = false; //Generate shop once
		};
	}; 

	_possibleObjectivePositionResult;
};


generateRewardDocument = {
	params ["_rewardPos"];

	//Reward 
	_rewardObject = createVehicle [selectRandom ["Land_File_research_F"], _rewardPos, [], 0, "CAN_COLLIDE"];

	[_rewardObject, ["<img size='2' image='\a3\ui_f_oldman\data\IGUI\Cfg\holdactions\map_ca.paa'/><t size='1'>Collect confidential intel</t>",{
		params ["_object","_caller","_ID","_thisObjective"];

		//Give token to players
		[[], 
		{
			params ["_unit", "_instigator"];
			[] call shopRelatedReward;
		}
		] remoteExec ["spawn", 0]; 

		//Try to unlock vehicle
		if ((missionNameSpace getVariable ["EnableConquestMode", 1] == 1) && (missionNameSpace getVariable ["addAmbientOpforLoc", 1] == 1) && (missionNameSpace getVariable ["EnableConquestModeVehicleUnlock", 1] == 1)) then 
		{
			_result = [] call fnc_get_randomVehicle;
			if (count _result != 0) then 
			{
				[[_result], 
				{
					params ["_result"];

					//Unlock in conquest mode
					[_result#0] call RPG_fnc_conquestUnlockVehicle;

					//Broadcast new variables
					[_result#0, _result#1] call AddAndBroadCastVehicleUpdate;

					//Display result
					[[_result], 
					{
						params ["_result"];
						[_result#0] call fnc_show_vehicleUnlocked;   
					}
					] remoteExec ["spawn", 0]; 
				}
				] remoteExec ["spawn", 2];
			};
		};

		//Manage respawn and delete object
		deleteVehicle _object;
		if ((["Respawn",1] call BIS_fnc_getParamValue) == 1) then 
		{
			[[], "engine\respawnManagement\respawnManager.sqf"] remoteExec ['BIS_fnc_execVM', 0];
		};
	},[],10,true,true,"","_target distance _this <4"]] remoteExec ["addAction", 0, true];
	_rewardObject
};


generateJammedAntenna = 
{
	params ["_antennaPos"];
	//Jammed Area init 
	_randomPosMapNoWater = [[[_antennaPos, 400]], ["water"]] call BIS_fnc_randomPos;
	_missionJammer = missionNameSpace getVariable ["jammedArea", []];
	_trgJammer = createTrigger ["EmptyDetector", _randomPosMapNoWater];
	_trgJammer setTriggerArea [400, 400, 0, false];
	_missionJammer pushBack [true, _trgJammer];
	missionNameSpace setVariable ["jammedArea", _missionJammer, true];

	if (missionNameSpace getVariable ["displayGPSJammerOnMap", 1] == 1) then 
	{		
		[_trgJammer] call displayTriggerOnMap;
	};

	//Create antenna
	_antenna = createVehicle [selectRandom avalaibleJammedAntenna,[_randomPosMapNoWater#0,_randomPosMapNoWater#1,0],[],0,"NONE"];

	//Decrease jammed antena health
	_antenna setDamage 0.8;

	//Delete antenna
	[_antenna, _trgJammer] spawn 
	{
		params ["_antenna", "_trgJammer"];
		waitUntil {!alive _antenna};
		_missionJammer = missionNameSpace getVariable ["jammedArea", []];
		missionNameSpace setVariable ["jammedArea", _missionJammer - [[true, _trgJammer]], true];
		deleteVehicle _trgJammer;
	};

	//Add eventhandler killed
	_antenna addEventHandler ["Killed", {
		params ["_unit", "_killer", "_instigator", "_useEffects"];

		if (isPlayer _instigator) then 
		{
			[{[5, "RPG_ranking_repair"] call doUpdateRank}] remoteExec ["call", _instigator];
		} else {
			//Debug IA killed log
			diag_log format ["The IA %1 has been killed by %2", name _unit, name _instigator];
		}; 
	}];

	//Add sabotage action
	[
		_antenna, 
		"Sabotage the antenna", 
		"\a3\ui_f\data\IGUI\Cfg\holdactions\holdAction_search_ca.paa", 
		"\a3\ui_f\data\IGUI\Cfg\holdactions\holdAction_search_ca.paa", 
		"(_this distance _target < 100) && (_this getVariable 'role' == 'engineer') ",		// Condition for the action to be shown
		"_caller distance _target < 100",		// Condition for the action to progress
		{
			// Action start code
		}, 
		{
			// Action on going code
		},  
		{
			// Action successfull code
			params ["_object","_caller","_ID","_objectParams","_progress","_maxProgress"];
			
			[format ["The antenna will be destroyed in 90 secs", name _caller]] remoteExec ["hint", _caller,true];
			sleep 90;
			_object setDamage 1;
			[{[5, "RPG_ranking_repair"] call doUpdateRank}] remoteExec ["call", _caller];
		}, 
		{
			// Action failed code
		}, 
		[],  
		5,
		5, 
		true, 
		false
	] remoteExec ["BIS_fnc_holdActionAdd", 0, true];
};

generateOutpostProcess = {
	params ["_basePosition"];
	[_basePosition, 30] execVM 'objectGenerator\doCleanArea.sqf'; 

	//Replace basic outpost with Halo outpost
	if (isClass (configFile >> "CfgPatches" >> "OPTRE_Core")) then 
	{
		Outpost = OutpostHalo;
	};

	_spawnFOBObjects = [_basePosition, (random 360), selectRandom Outpost] call BIS_fnc_ObjectsMapper;
	_OpforFobStandardOpforLocation = nearestObjects [_basePosition, ["Sign_Arrow_Large_F"], 50];

	//ShuffleArrows
	_OpforFobStandardOpforLocation = [_OpforFobStandardOpforLocation, [], { random 100 }, "ASCEND"] call BIS_fnc_sortBy;

	//Generate units
	_tempBaseGroup = [opFaction, "BASIC"] call getBasicUnitsGroup;
	_outpostUnits = [_tempBaseGroup, _basePosition, east, "DefenseInfantry"] call doGenerateEnemyGroup;
	_outpostUnits = units _outpostUnits;

	//Clean arrows
	_unitNumber = 0;
	{
		if (_unitNumber < count _outpostUnits) then 
		{
			(_outpostUnits#_unitNumber) setPosASL (getPosASL _x);
			(_outpostUnits#_unitNumber) disableAI "PATH";
			
			//Add guard animation to outpost
			[(_outpostUnits#_unitNumber), selectRandom ["STAND", "STAND_IA", "WATCH", "WATCH1", "WATCH2"], "FULL", { false }] call BIS_fnc_ambientAnimCombat;

			//80% to leave the position if fired
			if (random 100>80) then 
			{ 
				(_outpostUnits#_unitNumber) addEventHandler["Fired",
					{
						params ["_unit"];
						_unit enableAI "PATH";
						_unit dofollow leader _unit;
						_unit setUnitPos "AUTO";
						_unit removeEventHandler ["Fired",_thisEventHandler];
					}];
			};
			_unitNumber = _unitNumber+1;
		};
		deleteVehicle _x;
	} foreach _OpforFobStandardOpforLocation;

	//50% chance to have a specific side task assigned
	if (random 100 < 50) then 
	{
		//Generate side objective
		[[format ["%1%2","_sideQuestFOB", random 10000],"AttackOutpost", _basePosition, objNull], "engine\objectiveManagement\doGenerateSideObjective.sqf"] remoteExec ['BIS_fnc_execVM', 2];
		
		//Locate on map
		if (missionNameSpace getVariable ["enableObjectiveExactLocation", 0] != 0) then 
		{
			[["Outpost", "ColorRed", "b_installation", _basePosition, blufor], 'objectGenerator\doGenerateMarker.sqf'] remoteExec ['BIS_fnc_execVM', 0, true];
		};
	};
};

generateOutpost = {
	params ["_selectedObjectivePosition"];
	_OutpostPosition = [_selectedObjectivePosition, 75, 400, 20, 0, 0.20, 0, [], [[0,0,0],[0,0,0]]] call BIS_fnc_findSafePos;
	if (!([_OutpostPosition, [0,0,0]] call BIS_fnc_areEqual)) then 
	{
		[_OutpostPosition] call generateOutpostProcess;
	};
};

generateObjectiveOpforBase = 
{
	params ["_basePosition", "_objectivesUnits"];
	// //Check if there is building near the location
	// if (count ((nearestTerrainObjects [locationPosition _x, ["house", "FORTRESS", "BUNKER"], 150, false, true])) == 0) then 
	// {
	// 	//Remove the location
	// 	_LocList = _LocList - [_x];
	// };
	[_basePosition, 50] execVM 'objectGenerator\doCleanArea.sqf'; 
	_spawnFOBObjects = [_basePosition, (random 360), selectRandom avalaibleEnemyFOB] call BIS_fnc_ObjectsMapper;
	_OpforFobStandardOpforLocation = nearestObjects [_basePosition, ["Sign_Arrow_Large_F"], 100];
	_OpforFobTurretOpforLocation = nearestObjects [_basePosition, ["Sign_Arrow_Large_Yellow_F"], 100];

	//ShuffleArrows
	_OpforFobStandardOpforLocation = [_OpforFobStandardOpforLocation, [], { random 100 }, "ASCEND"] call BIS_fnc_sortBy;
	_OpforFobTurretOpforLocation = [_OpforFobTurretOpforLocation, [], { random 100 }, "ASCEND"] call BIS_fnc_sortBy;

	//Clean arrows
	_unitNumber = 0;
	{
		if (_unitNumber < count _objectivesUnits) then 
		{
			(_objectivesUnits#_unitNumber) setPosASL (getPosASL _x);
			(_objectivesUnits#_unitNumber) disableAI "PATH";

			//80% to leave the position if fired
			if (random 100>80) then 
			{ 
				(_objectivesUnits#_unitNumber) addEventHandler["Fired",
					{
						params ["_unit"];
						_unit enableAI "PATH";
						_unit dofollow leader _unit;
						_unit setUnitPos "AUTO";
						_unit removeEventHandler ["Fired",_thisEventHandler];
					}];
			};
			_unitNumber = _unitNumber+1;
		};
		deleteVehicle _x;
	} foreach _OpforFobStandardOpforLocation + _OpforFobTurretOpforLocation;

};


generateObjectiveObject = 
{
	params ["_thisObjectiveType","_thisObjectivePosition"];

	//Define specific objective data
	_thisObjective = [];
	_thistempObjectivePosition = [];
	_warEra = missionNamespace getVariable "warEra";

	//Try to find position with building if avalaible
	if (_thisObjectiveType != "hostage") then 
	{
		_allBuildings = nearestTerrainObjects [_thisObjectivePosition, ["house", "FORTRESS", "BUNKER"], 100, false, true];
		_allPositions = [];
		_allBuildings apply {_allPositions append (_x buildingPos -1)};

		//Check if there is an eligible building to the objective
		if (count _allPositions != 0) then 
		{
			_thistempObjectivePosition = selectRandom _allPositions;
		};
	};

	
	//Test if there's an avalaible position
	if (_thisObjectiveType != "hostage" && _thisObjectiveType != "destroyer") then 
	{
		if (count _thistempObjectivePosition != 0) then 
		{
			_thisObjectivePosition = _thistempObjectivePosition;
		} else 
		{
			_thisObjectivePosition = [( _thisObjectivePosition), 1, 25, 5, 0, 20, 0, [], [_thisObjectivePosition,_thisObjectivePosition]] call BIS_fnc_findSafePos;
			_thisObjectivePosition pushBack 0;
		};
	};

	//Place IED 
	//No IED on WWII
	if (_warEra != 0) then 
	{
		_possibleIEDLocation = [_thisObjectivePosition, 1000, round (random 4)] call findPositionsNearRoads;
		if (count _possibleIEDLocation >0) then 
		{
			{
				_tempIED = createVehicle [selectRandom avalaibleIED, [[[_x, 10]], []] call BIS_fnc_randomPos, [], 0, "NONE"];
				[_tempIED, selectRandom [1,2,3], false] execVM "objectGenerator\iedBlast.sqf";
			} foreach _possibleIEDLocation;
		};
	};


	//50% chance to spawn mines around the objective
	if (random 100 > 50) then 
	{
		_mineBlackListTrigger = createTrigger ["EmptyDetector", _thisObjectivePosition];
		_mineBlackListTrigger setTriggerArea [400, 400, 0, true];
		
		//generate 2 minefields
		for [{_i = 0}, {_i < 2}, {_i = _i + 1}] do
		{		

			_pos = [[[_thisObjectivePosition, 1000]], ["water", _mineBlackListTrigger]] call BIS_fnc_randomPos;
			[[_pos], 'objectGenerator\doGenerateMineField.sqf'] remoteExec ['BIS_fnc_execVM', 0];
		};
	};


	//Place roadblock
	[_thisObjectivePosition, (floor (random 2))] call generateRoadBlock;


	//Define random pos for objective generation
	_currentRandomPos = [nil, ["water"]] call BIS_fnc_randomPos;

	switch (_thisObjectiveType) do
	{
		case "supply":
			{
				//Generate objective object
				_objectiveObject = createVehicle [selectRandom avalaibleSupplyBox, _currentRandomPos, [], 0, "NONE"];
				_objectiveObject setVariable ["isObjectiveObject", true, true];

				//Search safe position around objective position
				_objectiveObject setPos ([( _thisObjectivePosition), 1, 25, 5, 0, 20, 0] call BIS_fnc_findSafePos);

				_thisObjective = [_objectiveObject, _thisObjectiveType] call generateObjectiveTracker;

				//Manage objective completion
				[_thisObjective] execVM 'engine\objectiveManagement\checkObjectInArea.sqf';  

				//Objective failed
				_objectiveObject setVariable ["thisTask", _thisObjective select 2, true];
				_objectiveObject addEventHandler ["Killed", {
					params ["_unit", "_killer", "_instigator", "_useEffects"];
					//get task associated to the object
					_thisTaskID = _unit getVariable "thisTask";
					//Manage objective
					_missionFailedObjectives = missionNamespace getVariable ["missionFailedObjectives", []];
					_missionFailedObjectives = _missionFailedObjectives + [_thisTaskID]; //needs to be improved
					missionNamespace setVariable ["missionFailedObjectives", _missionFailedObjectives, true];

					//Add penalty
					[{[-50,3] call doUpdateRankWithPenalty}] remoteExec ["call", _instigator];

					//Delete task marker
					if (missionNameSpace getVariable ["enableObjectiveExactLocation",0] == 1) then 
					{
						[_thisTaskID] remoteExec ["deleteMarker", 0, true];
					};

					//Manage task system
					if ("RealismMode" call BIS_fnc_getParamValue == 1 ) then 
					{
						[_thisTaskID, "FAILED"] call BIS_fnc_taskSetState;
					};
				}];
			};
		case "ammo":
			{
				//Generate objective object
				//Try to get better position
				_bestPosition = [( _thisObjectivePosition), 1, 60, 5, 0, 20, 0,[], [[[[[_thisObjectivePosition, 150]], ["water"]] call BIS_fnc_randomPos], [[[[_thisObjectivePosition, 150]], ["water"]] call BIS_fnc_randomPos]]] call BIS_fnc_findSafePos;
				
				//Create vehicle take only 2D coordonates
				_currentRandomPos resize 2;
				_ammoBox = selectRandom avalaibleAmmoBox;

				diag_log format ["ammo %2 Pos : %1", _currentRandomPos, _ammoBox];
				
				_objectiveObject = createVehicle [_ammoBox, _bestPosition, [], 0, "NONE"];

				//wait for the object to generate
				sleep 1;
				
				//Sometimes don't know why but generation failed
				if (isNull _objectiveObject) then 
				{
					_objectiveObject = createVehicle [selectRandom avalaibleAmmoBox, _bestPosition, [], 0, "NONE"];
					diag_log format ["second try ammo %2 Pos : %1", _currentRandomPos, _ammoBox];
				};

				_objectiveObject setVariable ["isObjectiveObject", true, true];
				_thisObjective = [_objectiveObject, _thisObjectiveType] call generateObjectiveTracker;

				//Clear weapon
				clearWeaponCargoGlobal _objectiveObject;

				_objectiveObject setVariable ["thisTask", _thisObjective select 2, true];

				//Manage objective completion
				[_thisObjective] execVM 'engine\objectiveManagement\checkObjectInArea.sqf';
				[_thisObjective] execVM 'engine\objectiveManagement\checkDeadVehicle.sqf';  

				[
					_objectiveObject, 
					"Destroy ammo box", 
					"\a3\ui_f_oldman\data\IGUI\Cfg\holdactions\destroy_ca.paa", 
					"\a3\ui_f_oldman\data\IGUI\Cfg\holdactions\destroy_ca.paa", 
					"_this distance _target < 3 && _this getVariable 'role' == 'engineer'",						// Condition for the action to be shown
					"_caller distance _target < 3",						// Condition for the action to progress
					{
						// Action start code
					}, 
					{
						// Action on going code
					},  
					{
						// Action successfull code
						params ["_object","_caller","_ID","_objectParams","_progress","_maxProgress"];
						_thisObjective = _objectParams select 0;
						sleep 5;
						_object setDamage 1;

					}, 
					{
						// Action failed code
					}, 
					[_thisObjective],  
					2,
					0, 
					true, 
					false
				] remoteExec ["BIS_fnc_holdActionAdd", 0, true];
			};
		case "bomb":
			{
				//Generate objective object
				_objectiveObject = createVehicle [selectRandom avalaibleBomb, _currentRandomPos, [], 0, "NONE"];
				_objectiveObject setVariable ["isObjectiveObject", true, true];

				//Add intel action to the intel case
				_objectiveObject setPosATL _thisObjectivePosition;

				_thisObjective = [_objectiveObject, _thisObjectiveType] call generateObjectiveTracker;

				_objectiveObject setVariable ["thisTask", _thisObjective select 2, true];

				//Bomb code
				_code = random [10000000000,
								55555555555,
								99999999999];				
   				_code = [_code] call BIS_fnc_numberText;	

				_code = _code regexReplace  [" ", ""]; 
				_objectiveObject setVariable ["RPG_DefuseCode", _code, true];


				//BombID
				_bombID = random [1000000,
								5555555,
								9999999];				
   				_bombID = [_bombID] call BIS_fnc_numberText;	

				_bombID = _bombID regexReplace  [" ", ""]; 
				_objectiveObject setVariable ["RPG_BombID", _bombID, true];


				//systemChat _code;

				//Detecting player in the area to begin the countdown 
				[_objectiveObject] spawn 
				{
					params ["_objectiveObject"];

					//Generate objective object
					_bombTrigger = createTrigger ["EmptyDetector", getPos _objectiveObject]; //create a trigger area created at object with variable name my_object

					//Add trigger to detect cleared area
					_bombTrigger setTriggerArea [200, 200, 0, false]; // trigger area with a radius of 200m.

					_playersInBombTrigger = false;

					while {sleep 15; !_playersInBombTrigger} do 
					{
						
						if ((count ((allPlayers select {alive _x} ) inAreaArray _bombTrigger))>0) then 
						{
							_playersInBombTrigger = true;
						};
					};

					//Clean trigger
					deleteVehicle _bombTrigger;

					//wait 30 minutes
					sleep 1800;

					//If objective is clear do nothing else detonate 
					if (alive _objectiveObject) then 
					{
						//Objective failed
						_thisTaskID = _objectiveObject getVariable "thisTask";

						_missionFailedObjectives = missionNamespace getVariable ["missionFailedObjectives", []];
						_missionFailedObjectives = _missionFailedObjectives + [_thisTaskID]; //needs to be improved
						missionNamespace setVariable ["missionFailedObjectives", _missionFailedObjectives, true];

						//Delete task marker
						if (missionNameSpace getVariable ["enableObjectiveExactLocation",0] == 1) then 
						{
							[_thisTaskID] remoteExec ["deleteMarker", 0, true];
						};

						//Manage task system
						if ("RealismMode" call BIS_fnc_getParamValue == 1 ) then 
						{
							[_thisTaskID, "FAILED"] call BIS_fnc_taskSetState;
						};



						//Explode
						_bombType = "Bo_GBU12_LGB" createVehicle (getPosATL _objectiveObject);
						soilCrater = "Land_ShellCrater_02_large_F" createVehicle (getPos _objectiveObject);

						//Clean bomb
						deleteVehicle _objectiveObject;

						//Bomb timer end
						[[], {["STR_RPG_HC_NAME", "STR_RPG_HC_TIMER_BOMB"] call doDialog}] remoteExec ["spawn", 0]; 
						diag_log format ["Bomb's timer end"];
					};
				};

				//play sound to help player
				[_objectiveObject] spawn {
					params ["_objectiveObject"];
					while {sleep 3; alive _objectiveObject} do 
					{
						playSound3D ["a3\sounds_f\sfx\beep_target.wss", _objectiveObject, true, getPosASL _objectiveObject, 3, 1, 20, 0, false];
					};
				};

				//systemChat str _thisObjectivePosition;
				[_objectiveObject, ["<img size='2' image='\a3\ui_f_oldman\data\IGUI\Cfg\holdactions\map_ca.paa'/><t size='1'>Defuse the bomb</t>",{
					params ["_object","_caller","_ID","_thisObjective"];

						[_object, _caller, _thisObjective] spawn 
						{
							params ["_object", "_caller", "_thisObjective"];
							disableSerialization;
							code = _object getVariable "RPG_DefuseCode";
							//diag_log format ["The bomb code is %1",code];
							private _display = findDisplay 46 createDisplay "RscDisplayEmpty";
							private _ctrlGroup = _display ctrlCreate ["RscControlsGroupNoScrollbars", -1];
							private _ctrlBackground = _display ctrlCreate ["RscTextMulti", -1, _ctrlGroup];
							IDD_EDIT_BOX = 123;
							private _ctrlEdit = _display ctrlCreate ["RscEditMulti", IDD_EDIT_BOX, _ctrlGroup];
							private _ctrlButton = _display ctrlCreate ["RscShortcutButton", -1, _ctrlGroup];
							_ctrlGroup ctrlSetPosition [0.5, 0.5, 0, 0];
							_ctrlGroup ctrlCommit 0;
							_ctrlBackground ctrlSetPosition [0, 0, 0.5, 0.5];
							_ctrlBackground ctrlSetBackgroundColor [0.5, 0.5, 0.5, 0.9];
							_ctrlBackground ctrlSetText format ["BOMB %1\nENTER THE DEFUSE CODE :", _object getVariable "RPG_BombID"];
							_ctrlBackground ctrlEnable false;
							_ctrlBackground ctrlCommit 0;
							_ctrlEdit ctrlSetPosition [0.01, 0.12, 0.45, 0.25];
							_ctrlEdit ctrlSetBackgroundColor [0, 0, 0, 0.5];
							_ctrlEdit ctrlCommit 0;
							_ctrlButton ctrlSetPosition [0.185, 0.42, 0.13, 0.05];
							_ctrlButton ctrlCommit 0;
							_ctrlButton ctrlSetText "DEFUSE";

							thisObjective = _thisObjective;

							_ctrlButton ctrlAddEventHandler ["ButtonClick",
							{
								params ["_ctrl"];
								_display = ctrlParent _ctrl;
								_text = ctrlText (_display displayCtrl IDD_EDIT_BOX);
								hint _text;
								_display closeDisplay 1;
								diag_log format ["test %1 == %2",code,_text];

								_objectiveObject = thisObjective#0;

								if (code == _text) then 
								{
									//Success
									//Call next mini game 
									[[_objectiveObject, 30, 5], 'GUI\bombGUI\bombDefuseGUI.sqf'] remoteExec ['BIS_fnc_execVM', player];

									//Remove all action on the bomb
									[_objectiveObject] remoteExec ["removeAllActions", 0, true];
								} else 
								{
									//Objective failed
									_thisTaskID = _objectiveObject getVariable "thisTask";

									_missionFailedObjectives = missionNamespace getVariable ["missionFailedObjectives", []];
									_missionFailedObjectives = _missionFailedObjectives + [_thisTaskID]; //needs to be improved
									missionNamespace setVariable ["missionFailedObjectives", _missionFailedObjectives, true];

									//Delete task marker
									if (missionNameSpace getVariable ["enableObjectiveExactLocation",0] == 1) then 
									{
										[_thisTaskID] remoteExec ["deleteMarker", 0, true];
									};

									//Manage task system
									if ("RealismMode" call BIS_fnc_getParamValue == 1 ) then 
									{
										[_thisTaskID, "FAILED"] call BIS_fnc_taskSetState;
									};

									//Explode
									_bombType = "Bo_GBU12_LGB" createVehicle (getPosATL _objectiveObject);
									soilCrater = "Land_ShellCrater_02_large_F" createVehicle (getPos _objectiveObject);

									//Clean bomb
									deleteVehicle _objectiveObject;

									diag_log format ["Wrong code boom %1 != %2",code, _text];
								};
							}];
							ctrlSetFocus _ctrlEdit;
							_ctrlGroup ctrlSetPosition [0.25, 0.25, 0.5, 0.5];
							_ctrlGroup ctrlCommit 0.1;
							playSound "Hint3";
						};
				},_thisObjective,10,true,false,"","_target distance _this <4"]] remoteExec ["addAction", 0, true];
				
				_objectiveObject setVariable ["thisObjective", _thisObjective, true];

				//Disable physics on the bomb
				[_objectiveObject] spawn 
				{
					params ["_objectiveObject"];
					sleep 3;
					//_objectiveObject enableSimulationGlobal false;
				};
			};
		case "hvt":
			{
				//Generate objective object
				_objectiveObject = leader ([_currentRandomPos, east, [selectRandom avalaibleHVT],[],[],[],[],[], random 360] call BIS_fnc_spawnGroup);
				_objectiveObject disableAI "PATH";
				diag_log format ["HVT %2 _thisObjectivePosition : %1",_thisObjectivePosition, _objectiveObject];
				_objectiveObject setVariable ["isObjectiveObject", true, true];
				_objectiveObject setVariable ["isObjectiveObject", true, true];

				//Define HVT location
				_objectiveObject setPos _thisObjectivePosition;

				_thisObjective = [_objectiveObject, _thisObjectiveType] call generateObjectiveTracker;
				diag_log format ["HVT %2 _thisObjectivePosition : %1",_thisObjectivePosition, _objectiveObject];

				_objectiveObject setVariable ["thisObjective", _thisObjective, true];

				_objectiveObject addEventHandler ["Killed", {
					params ["_unit", "_killer", "_instigator", "_useEffects"];

					//Manage Completed Objective
					_thisObjectiveToComplete = _unit getVariable "thisObjective";
					_completedObjectives = missionNamespace getVariable ["completedObjectives",[]];
					_completedObjectives pushBack _thisObjectiveToComplete;
					missionNamespace setVariable ["completedObjectives",_completedObjectives,true];	
					//Manage UncompletedObjective
					_missionUncompletedObjectives = missionNamespace getVariable ["missionUncompletedObjectives",[]];
					_missionUncompletedObjectives = _missionUncompletedObjectives - [_thisObjectiveToComplete];
					missionNamespace setVariable ["missionUncompletedObjectives",_missionUncompletedObjectives,true];
					//Manage player's feedback
					if ("RealismMode" call BIS_fnc_getParamValue == 1) then 
					{
						[] call doIncrementAllCredits;	
						[_thisObjectiveToComplete] execVM 'engine\objectiveManagement\completeObjective.sqf'; 
						[{[50, "RPG_ranking_objective_complete"] call doUpdateRank}] remoteExec ["call", 0];
					};
					//Manage respawn 
					if (["Respawn",1] call BIS_fnc_getParamValue == 1) then 
					{
						[[], "engine\respawnManagement\respawnManager.sqf"] remoteExec ['BIS_fnc_execVM', 0];
					};
				}];


			};
		case "vip":
			{
				//Generate objective object
				_objectiveObject =  leader ([_currentRandomPos, civilian, [selectRandom avalaibleVIP],[],[],[],[],[], random 360] call BIS_fnc_spawnGroup);
				removeAllWeapons _objectiveObject;
				_objectiveObject setVariable ["isObjectiveObject", true, true];

				diag_log format ["VIP task setup ! : %1", _objectiveObject];
				_objectiveObject setPos _thisObjectivePosition;

				_thisObjective = [_objectiveObject, _thisObjectiveType] call generateObjectiveTracker;

				//Play random dialog to help players to find objective
				[_objectiveObject] spawn {
					params ["_objectiveObject"];
					while {sleep 10; alive _objectiveObject} do 
					{
						_currentlyVoice = ["a3\dubbing_f_epc\c_in1\14_ambient_talk_04\c_in1_14_ambient_talk_04_abb_1.ogg",
											"a3\dubbing_f_epc\c_in1\14_ambient_talk_04\c_in1_14_ambient_talk_04_abb_0.ogg",
											"a3\dubbing_f_epc\c_in1\14_ambient_talk_04\c_in1_14_ambient_talk_04_aba_0.ogg",
											"a3\dubbing_f_epc\c_in1\13_ambient_talk_03\c_in1_13_ambient_talk_03_aba_0.ogg",
											"a3\dubbing_f_epc\c_in1\11_ambient_talk_01\c_in1_11_ambient_talk_01_aba_1.ogg"
										];
						playSound3D [selectRandom _currentlyVoice, _objectiveObject, true, getPosASL _objectiveObject, 5, 1, 20, 0, false];
					};
				};

				//Use ACE function to set hancuffed
				if (isClass (configFile >> "CfgPatches" >> "ace_medical")) then 
				{
					[_objectiveObject, true] call ACE_captives_fnc_setHandcuffed;
				};
				
				//Objective failed
				_objectiveObject setVariable ["thisTask", _thisObjective, true];
				
				//Manage objective completion
				[_thisObjective] execVM 'engine\objectiveManagement\checkObjectInArea.sqf';  
				
				_objectiveObject addEventHandler ["Killed", {
					params ["_unit", "_killer", "_instigator", "_useEffects"];
					//get task associated to the object
					_thisObjective = _unit getVariable "thisTask";
					_thisTaskID = _thisObjective#2;

					//Remove all actions
					[_unit] remoteExec ["removeAllEventHandlers", 0, true];
					[_unit] remoteExec ["removeAllActions", 0, true];

					//Punish player
					if (isPlayer _instigator) then 
					{
						//Add penalty
						[{[-50,3] call doUpdateRankWithPenalty}] remoteExec ["call", _instigator];

						//Inform other players
						[[_instigator], {params ["_instigator"]; ["STR_RPG_HC_NAME", "STR_RPG_HC_VIPKILL", name _instigator] call doDialog}] remoteExec ["spawn", side _instigator]; 
					};

					//Manage objective
					_missionFailedObjectives = missionNamespace getVariable ["missionFailedObjectives", []];
					_missionFailedObjectives = _missionFailedObjectives + [_thisObjective]; //needs to be improved
					missionNamespace setVariable ["missionFailedObjectives", _missionFailedObjectives, true];

					//Delete task marker
					if (missionNameSpace getVariable ["enableObjectiveExactLocation",0] == 1) then 
					{
						[_thisTaskID] remoteExec ["deleteMarker", 0, true];
					};

					//Manage task system
					if ("RealismMode" call BIS_fnc_getParamValue == 1) then 
					{
						[_thisTaskID, "FAILED"] call BIS_fnc_taskSetState;
					};
				}];
			};
		case "hostage":
			{
				//Generate objective object
				_objectiveObject =  leader ([_thisObjectivePosition, civilian, [selectRandom avalaibleVIP],[],[],[],[],[], random 360] call BIS_fnc_spawnGroup);
				_objectiveObject setVariable ["isObjectiveObject", true, true];

				diag_log format ["Hostage task setup ! : %1 on pos %2", _objectiveObject, _thisObjectivePosition];
				_objectiveObject setPos _thisObjectivePosition;

				_thisObjective = [_objectiveObject, _thisObjectiveType] call generateObjectiveTracker;

				//Use ACE function to set hancuffed
				_objectiveObject setcaptive true;                              // keep tangos from targeting hostage until breach trigger fires
				[_objectiveObject, "acts_aidlpsitmstpssurwnondnon_loop"] remoteExec ["switchMove", 0, true];
				_objectiveObject setBehaviour "CARELESS";   
				_objectiveObject disableAI "PATH";

				//Objective failed
				_objectiveObject setVariable ["thisTask", _thisObjective, true];
				
				//Manage objective completion
				[
					_objectiveObject, 
					"Free the hostage", 
					"\a3\ui_f\data\IGUI\Cfg\holdactions\holdAction_unbind_ca.paa", 
					"\a3\ui_f\data\IGUI\Cfg\holdactions\holdAction_unbind_ca.paa", 
					"_this distance _target < 3",						// Condition for the action to be shown
					"_caller distance _target < 3",						// Condition for the action to progress
					{
						params ["_object","_caller","_ID","_objectParams"];

						// Action start code
						_caller playMoveNow "AinvPknlMstpSnonWnonDnon_medic_1";
					}, 
					{
						// Action on going code
					},  
					{
						// Action successfull code
						params ["_object","_caller","_ID","_objectParams","_progress","_maxProgress"];
						_thisObjective = _objectParams select 0;

						//Manage Completed Objective
						_completedObjectives = missionNamespace getVariable ["completedObjectives",[]];
						_completedObjectives pushBack _thisObjective;
						missionNamespace setVariable ["completedObjectives",_completedObjectives,true];	
						//Manage UncompletedObjective
						_missionUncompletedObjectives = missionNamespace getVariable ["missionUncompletedObjectives",[]];
						_missionUncompletedObjectives = _missionUncompletedObjectives - [_thisObjective];
						missionNamespace setVariable ["missionUncompletedObjectives",_missionUncompletedObjectives,true];

						//Free the hostage
						_object setcaptive false;                              // keep tangos from targeting hostage until breach trigger fires
						[_object, ""] remoteExec ["switchMove", 0, true];
						_object setBehaviour "CARELESS";   
						_object enableAI "PATH";
						removeAllWeapons _object;

						[{["STR_RPG_OBJ_HOSTAGE", "STR_RPG_OBJ_HOSTAGE_THANK"] call doDialog}] remoteExec ["call", side _caller];

						//Manage player's feedback
						if ("RealismMode" call BIS_fnc_getParamValue == 1) then 
						{
							[] call doIncrementAllCredits;	
							[_thisObjective] execVM 'engine\objectiveManagement\completeObjective.sqf'; 
							[{[50, "RPG_ranking_objective_complete"] call doUpdateRank}] remoteExec ["call", 0];
						};
						//Manage respawn and remove actions from NPC 
						removeAllActions _object;
						[_object] remoteExec ["removeAllActions", 0, true];
						if (["Respawn",1] call BIS_fnc_getParamValue == 1) then 
						{
							[[], "engine\respawnManagement\respawnManager.sqf"] remoteExec ['BIS_fnc_execVM', 0];
						};
					}, 
					{
						// Action failed code
					}, 
					[_thisObjective],  
					10,
					10, 
					true, 
					false
				] remoteExec ["BIS_fnc_holdActionAdd", 0, true];
				
				_objectiveObject addEventHandler ["Killed", {
					params ["_unit", "_killer", "_instigator", "_useEffects"];
					//get task associated to the object
					_thisObjective = _unit getVariable "thisTask";
					_thisTaskID = _thisObjective#2;

					//Remove all actions
					[_unit] remoteExec ["removeAllEventHandlers", 0, true];
					[_unit] remoteExec ["removeAllActions", 0, true];

					//Punish player
					if (isPlayer _instigator) then 
					{
						//Add penalty
						[{[-50,3] call doUpdateRankWithPenalty}] remoteExec ["call", _instigator];

						//Inform other players
						[[_instigator], {params ["_instigator"]; ["STR_RPG_HC_NAME", "STR_RPG_HC_VIPKILL", name _instigator] call doDialog}] remoteExec ["spawn", side _instigator]; 
					};

					//Manage objective
					_missionFailedObjectives = missionNamespace getVariable ["missionFailedObjectives", []];
					_missionFailedObjectives = _missionFailedObjectives + [_thisObjective]; //needs to be improved
					missionNamespace setVariable ["missionFailedObjectives", _missionFailedObjectives, true];

					//Delete task marker
					if (missionNameSpace getVariable ["enableObjectiveExactLocation",0] == 1) then 
					{
						[_thisTaskID] remoteExec ["deleteMarker", 0, true];
					};

					//Manage task system
					if ("RealismMode" call BIS_fnc_getParamValue == 1) then 
					{
						[_thisTaskID, "FAILED"] call BIS_fnc_taskSetState;
					};
				}];
			};
		case "steal":
			{
				//Generate objective object
				_objectiveObject = createVehicle [selectRandom avalaibleStealVehicle, _currentRandomPos, [], 0, "NONE"];
				_objectiveObject setVariable ["isObjectiveObject", true, true];

				diag_log format ["Steal task setup ! : %1", _objectiveObject];
				_objectiveObject setPos ([( _thisObjectivePosition), 1, 100, 7, 0, 20, 0] call BIS_fnc_findSafePos);

				_thisObjective = [_objectiveObject, _thisObjectiveType] call generateObjectiveTracker;

				//Manage objective completion
				[_thisObjective] execVM 'engine\objectiveManagement\checkObjectInArea.sqf';  

				//Objective failed
				_objectiveObject setVariable ["thisTask", _thisObjective select 2, true];
				_objectiveObject addEventHandler ["Killed", {
					params ["_unit", "_killer", "_instigator", "_useEffects"];
					//get task associated to the object
					_thisTaskID = _unit getVariable "thisTask";
					//Manage objective
					_missionFailedObjectives = missionNamespace getVariable ["missionFailedObjectives", []];
					_missionFailedObjectives = _missionFailedObjectives + [_thisTaskID]; //needs to be improved
					missionNamespace setVariable ["missionFailedObjectives", _missionFailedObjectives, true];

					//Add penalty
					[{[-50,3] call doUpdateRankWithPenalty}] remoteExec ["call", _instigator];

					//Delete task marker
					if (missionNameSpace getVariable ["enableObjectiveExactLocation",0] == 1) then 
					{
						[_thisTaskID] remoteExec ["deleteMarker", 0, true];
					};					

					//Manage task system
					if ("RealismMode" call BIS_fnc_getParamValue == 1 ) then 
					{
						[_thisTaskID, "FAILED"] call BIS_fnc_taskSetState;
					};
				}];
			};
		case "clearArea":
			{
				//Generate objective object
				_objectiveObject = createTrigger ["EmptyDetector", _currentRandomPos]; //create a trigger area created at object with variable name my_object
				_objectiveObject setVariable ["isObjectiveObject", true, true];

				//Add trigger to detect cleared area
				_objectiveObject setPos _thisObjectivePosition; //create a trigger area created at object with variable name my_object

				//Define objective metadata
				_thisObjective = [_objectiveObject, _thisObjectiveType] call generateObjectiveTracker;

				//Define objective property
				_objectiveObject setTriggerArea [200, 200, 0, false]; // trigger area with a radius of 200m.
				_objectiveObject setVariable ["associatedTask", _thisObjective];
				[_objectiveObject] execVM 'engine\objectiveManagement\checkClearArea.sqf'; 
			};
		case "defendArea":
			{
				//Generate objective object
				_objectiveObjectBox = createVehicle [selectRandom avalaibleAmmoBox, _currentRandomPos, [], 0, "NONE"];
				_objectiveObjectBox setVariable ["isObjectiveObject", true, true];
				_tempPosition = [_thisObjectivePosition, 200] call BIS_fnc_nearestRoad;

				//Place the box on the nearest road if avalaible
				if (!(isNull _tempPosition)) then 
				{
					_objectiveObjectBox setPos (getPos (_tempPosition));
				} else 
				{
					_objectiveObjectBox setPos _thisObjectivePosition;
				};		

				//Define the objective
				_thisObjective = [_objectiveObjectBox, _thisObjectiveType] call generateObjectiveTracker;


				[_objectiveObjectBox, ["<img size='2' image='\a3\ui_f_orange\Data\CfgOrange\Missions\action_aaf_ca.paa'/><t color='#af5d00ff'>Send signal to defend the location</t>",{
					params ["_object","_caller","_ID","_thisObjective"];

					//Remove object interaction
					[_object] remoteExec ["removeAllActions", 0, true];

					//Generate objective trigger
					_objectiveObject = createTrigger ["EmptyDetector", getPos _object]; //create a trigger area created at object with variable name my_object
					_objectiveObject setVariable ["isObjectiveObject", true, true];

					//Add trigger to detect cleared area
					_objectiveObject setTriggerArea [150, 150, 0, false]; // trigger area with a radius of 200m.
					_objectiveObject setVariable ["associatedTask", _thisObjective, true];
							
					//Tell the player that enemy wave is incoming
					[{["STR_RPG_HC_NAME", "STR_RPG_HC_OPFOR_AROUND"] call doDialog}] remoteExec ["call", side _caller];

					//Start defend
					[[_objectiveObject, missionNameSpace getVariable ["defenseNumberWaves", 1]], 'engine\objectiveManagement\checkDefendArea.sqf'] remoteExec ['BIS_fnc_execVM', 2];
				},_thisObjective, 10,true,true,"","_target distance _this <3"]] remoteExec ["addAction", 0, true];
				
				//Set objective box invincible
				[_objectiveObjectBox] spawn 
				{
					params ["_objectiveObject"];
					sleep 3;
					_objectiveObject enableSimulationGlobal false;
				};

			};
		case "takeAndHold":
			{
				//Generate objective object
				_objectiveObject = createTrigger ["EmptyDetector", _currentRandomPos]; //create a trigger area created at object with variable name my_object
				_objectiveObject setVariable ["isObjectiveObject", true, true];

				_objectiveObject setPos _thisObjectivePosition; //create a trigger area created at object with variable name my_object

				_thisObjective = [_objectiveObject, _thisObjectiveType] call generateObjectiveTracker;

				//Add trigger to detect cleared area
				_objectiveObject setTriggerArea [200, 200, 0, false]; // trigger area with a radius of 200m.
				_objectiveObject setVariable ["associatedTask", _thisObjective];
				[_objectiveObject, 1] execVM 'engine\objectiveManagement\checkDefendArea.sqf';
			};
		case "destroyer":
			{
				//Generate objective object
				_objectiveObject = createTrigger ["EmptyDetector", _currentRandomPos]; //create a trigger area created at object with variable name my_object
				_objectiveObject setVariable ["isObjectiveObject", true, true];

				_objectiveObject setPos _thisObjectivePosition; //create a trigger area created at object with variable name my_object

				_thisObjective = [_objectiveObject, _thisObjectiveType] call generateObjectiveTracker;

				//Add trigger to detect cleared area
				_objectiveObject setTriggerArea [200, 200, 0, false]; // trigger area with a radius of 200m.
				_objectiveObject setVariable ["associatedTask", _thisObjective];
				[_objectiveObject, false] execVM 'engine\objectiveManagement\checkClearArea.sqf'; 
			};		
		case "collectIntel":
			{
				//Generate objective object
				_objectiveObject = createVehicle [selectRandom avalaibleCollectIntel, _currentRandomPos, [], 0, "NONE"];
				_objectiveObject setVariable ["isObjectiveObject", true, true];
				_thisObjective = [_objectiveObject, _thisObjectiveType] call generateObjectiveTracker;

				//play sound to help player
				[_objectiveObject] spawn {
					params ["_objectiveObject"];
					while {sleep 10; alive _objectiveObject} do 
					{
						playSound3D ["a3\sounds_f\debugsound.wss", _objectiveObject, true, getPosASL _objectiveObject, 3, 1, 20, 0, false];
					};
				};

				//Add intel action to the intel case
				_objectiveObject setPosATL _thisObjectivePosition;
				[_objectiveObject, ["<img size='2' image='\a3\ui_f_oldman\data\IGUI\Cfg\holdactions\map_ca.paa'/><t size='1'>Collect intel</t>",{
					params ["_object","_caller","_ID","_thisObjective"];
					//Manage Completed Objective
					_completedObjectives = missionNamespace getVariable ["completedObjectives",[]];
					_completedObjectives pushBack _thisObjective;
					missionNamespace setVariable ["completedObjectives",_completedObjectives,true];	
					//Manage UncompletedObjective
					_missionUncompletedObjectives = missionNamespace getVariable ["missionUncompletedObjectives",[]];
					_missionUncompletedObjectives = _missionUncompletedObjectives - [_thisObjective];
					missionNamespace setVariable ["missionUncompletedObjectives",_missionUncompletedObjectives,true];

					//Reveal minor intel for the caller
					[[_caller, "documentIntel"], 'engine\objectiveManagement\revealMinorIntel.sqf'] remoteExec ['BIS_fnc_execVM', _caller];

					//Manage player's feedback
					if ("RealismMode" call BIS_fnc_getParamValue == 1) then 
					{
						[] call doIncrementAllCredits;	
						[_thisObjective] execVM 'engine\objectiveManagement\completeObjective.sqf'; 
						[{[50, "RPG_ranking_objective_complete"] call doUpdateRank}] remoteExec ["call", 0];
					};
					//Manage respawn and delete object
					deleteVehicle _object;
					if (["Respawn",1] call BIS_fnc_getParamValue == 1) then 
					{
						[[], "engine\respawnManagement\respawnManager.sqf"] remoteExec ['BIS_fnc_execVM', 0];
					};
				},_thisObjective,10,true,true,"","_target distance _this <4"]] remoteExec ["addAction", 0, true];
			};
		case "captureFlag":
			{
				//Generate objective object
				_objectiveObject = createVehicle ["Flag_Red_F", _currentRandomPos, [], 0, "NONE"];
				_objectiveObject setVariable ["isObjectiveObject", true, true];

				//Search safe position around objective position
				_objectiveObject setPos ([( _thisObjectivePosition), 1, 25, 5, 0, 20, 0] call BIS_fnc_findSafePos);

				_thisObjective = [_objectiveObject, _thisObjectiveType] call generateObjectiveTracker;

				//Add capture action to the flag
				[
					_objectiveObject, 
					"Capture the flag", 
					"\a3\ui_f_orange\Data\CfgOrange\Missions\action_fragment_back_ca.paa", 
					"\a3\ui_f_orange\Data\CfgOrange\Missions\action_fragment_back_ca.paa", 
					"_this distance _target < 5", 
					"_caller distance _target < 5", 
					{
						// Action start code
						params ["_object","_caller","_ID","_objectParams"];
						{
							//Play animation 
							_caller playMoveNow "AinvPknlMstpSnonWnonDnon_medic_1";

							//Check every opfor group near the flag
							if ((_object distance (leader _x)) < 150 ) then 
							{
								//Remove current opfor group action if LAMBS is enable
								if (isClass (configFile >> "CfgPatches" >> "lambs_danger")) then 
								{
									[_x] call lambs_wp_fnc_taskReset; //reset current task
								};

								//Enable MOVE and PATH for all opfor units in the area
								{
									_x enableAI "PATH";
									_x enableAI "MOVE";
								}
								foreach (units _x);
								
								//Ask opfor group to go to the flag
								[_x, getPos _object] call doAttack;
							};
						} foreach (allGroups select {side _x == opfor});
					}, 
					{
						// Action on going code
					},  
					{
						// Action successfull code
						params ["_object","_caller","_ID","_objectParams","_progress","_maxProgress"];
						_thisObjective = _objectParams select 0;

						// Old flag position and rotation
						_flagPos = getPosASL _object;
						_flagVectorDir = vectorDir _object;
						_flagVectorUp = vectorUp _object;

						// Create new flag
						_newFlag = createVehicle ["Flag_Blue_F", _flagPos];
						// createVehicle is a bit random so need to reset position after creation
						_newFlag setPosASL _flagPos;
						// Set flag rotation
						_newFlag setVectorDir _flagVectorDir;
						_newFlag setVectorUp _flagVectorUp;

						// Olg flag removed
						deleteVehicle (_object);

						//Manage Completed Objective
						_completedObjectives = missionNamespace getVariable ["completedObjectives",[]];
						_completedObjectives pushBack _thisObjective;
						missionNamespace setVariable ["completedObjectives",_completedObjectives,true];	
						//Manage UncompletedObjective
						_missionUncompletedObjectives = missionNamespace getVariable ["missionUncompletedObjectives",[]];
						_missionUncompletedObjectives = _missionUncompletedObjectives - [_thisObjective];
						missionNamespace setVariable ["missionUncompletedObjectives",_missionUncompletedObjectives,true];
						//Manage player's feedback
						if ("RealismMode" call BIS_fnc_getParamValue == 1) then 
						{
							[] call doIncrementAllCredits;	
							[_thisObjective] execVM 'engine\objectiveManagement\completeObjective.sqf'; 
							[{[50, "RPG_ranking_objective_complete"] call doUpdateRank}] remoteExec ["call", 0];
							
						};
						//Manage respawn and remove actions from NPC
						removeAllActions _object;
						[_object] remoteExec ["removeAllActions", 0, true];
						if (["Respawn",1] call BIS_fnc_getParamValue == 1) then 
						{
							[[], "engine\respawnManagement\respawnManager.sqf"] remoteExec ['BIS_fnc_execVM', 0];
						};
					}, 
					{
						// Action failed code
					}, 
					[_thisObjective],  
					30,
					10, 
					true, 
					false
				] remoteExec ["BIS_fnc_holdActionAdd", 0, true];

			};

		case "informant":
			{
				//Generate objective object
				_objectiveObject = leader ([_currentRandomPos, civilian, [selectRandom avalaibleVIP],[],[],[],[],[], random 360] call BIS_fnc_spawnGroup);
				_objectiveObject setVariable ["isObjectiveObject", true, true];
				_objectiveObject disableAI "PATH";
				removeAllWeapons _objectiveObject;

				//Add dialog to the informant
				diag_log format ["Informant task setup ! : %1", _objectiveObject];
				_objectiveObject setPos ( _thisObjectivePosition);
				_thisObjective = [_objectiveObject, _thisObjectiveType] call generateObjectiveTracker;

				//Play random dialog to help players to find objective
				[_objectiveObject] spawn {
					params ["_objectiveObject"];
					while {sleep 10; alive _objectiveObject} do 
					{
						_currentlyVoice = ["a3\dubbing_f_epc\c_in1\14_ambient_talk_04\c_in1_14_ambient_talk_04_abb_1.ogg",
											"a3\dubbing_f_epc\c_in1\14_ambient_talk_04\c_in1_14_ambient_talk_04_abb_0.ogg",
											"a3\dubbing_f_epc\c_in1\14_ambient_talk_04\c_in1_14_ambient_talk_04_aba_0.ogg",
											"a3\dubbing_f_epc\c_in1\13_ambient_talk_03\c_in1_13_ambient_talk_03_aba_0.ogg",
											"a3\dubbing_f_epc\c_in1\11_ambient_talk_01\c_in1_11_ambient_talk_01_aba_1.ogg"
										];
						playSound3D [selectRandom _currentlyVoice, _objectiveObject, true, getPosASL _objectiveObject, 5, 1, 20, 0, false];
					};
				};
				
				
				[
					_objectiveObject, 
					"Talk to the informant", 
					"\a3\missions_f_oldman\data\img\holdactions\holdAction_talk_ca.paa", 
					"\a3\missions_f_oldman\data\img\holdactions\holdAction_talk_ca.paa", 
					"_this distance _target < 3",						// Condition for the action to be shown
					"_caller distance _target < 3",						// Condition for the action to progress
					{
						// Action start code
					}, 
					{
						// Action on going code
					},  
					{
						// Action successfull code
						params ["_object","_caller","_ID","_objectParams","_progress","_maxProgress"];
						_thisObjective = _objectParams select 0;

						//Manage Completed Objective
						_completedObjectives = missionNamespace getVariable ["completedObjectives",[]];
						_completedObjectives pushBack _thisObjective;
						missionNamespace setVariable ["completedObjectives",_completedObjectives,true];	
						//Manage UncompletedObjective
						_missionUncompletedObjectives = missionNamespace getVariable ["missionUncompletedObjectives",[]];
						_missionUncompletedObjectives = _missionUncompletedObjectives - [_thisObjective];
						missionNamespace setVariable ["missionUncompletedObjectives",_missionUncompletedObjectives,true];

						//Reveal minor intel for the caller
						[[_caller, "civilianAsking"], 'engine\objectiveManagement\revealMinorIntel.sqf'] remoteExec ['BIS_fnc_execVM', _caller];

						//Manage player's feedback
						if ("RealismMode" call BIS_fnc_getParamValue == 1) then 
						{
							[] call doIncrementAllCredits;	
							[_thisObjective] execVM 'engine\objectiveManagement\completeObjective.sqf'; 
							[{[50, "RPG_ranking_objective_complete"] call doUpdateRank}] remoteExec ["call", 0];
						};
						//Manage respawn and remove actions from NPC
						removeAllActions _object;
						[_object] remoteExec ["removeAllActions", 0, true];
						if (["Respawn",1] call BIS_fnc_getParamValue == 1) then 
						{
							[[], "engine\respawnManagement\respawnManager.sqf"] remoteExec ['BIS_fnc_execVM', 0];
						};
					}, 
					{
						// Action failed code
					}, 
					[_thisObjective],  
					2,
					0, 
					true, 
					false
				] remoteExec ["BIS_fnc_holdActionAdd", 0, true];

				//Objective failed
				_objectiveObject setVariable ["thisTask", _thisObjective select 2, true];
				_objectiveObject addEventHandler ["Killed", {
					params ["_unit", "_killer", "_instigator", "_useEffects"];
					//get task associated to the object
					_thisTaskID = _unit getVariable "thisTask";
					//Manage objective
					_missionFailedObjectives = missionNamespace getVariable ["missionFailedObjectives", []];
					_missionFailedObjectives = _missionFailedObjectives + [_thisTaskID]; //needs to be improved
					missionNamespace setVariable ["missionFailedObjectives", _missionFailedObjectives, true];

					//Remove all actions
					[_unit] remoteExec ["removeAllEventHandlers", 0, true];
					[_unit] remoteExec ["removeAllActions", 0, true];

					//Punish player
					if (isPlayer _instigator) then 
					{
						//Add penalty
						[{[-50,3] call doUpdateRankWithPenalty}] remoteExec ["call", _instigator];

						//Inform players 
						[[_instigator], {params ["_instigator"]; ["STR_RPG_HC_NAME", "STR_RPG_HC_VIPKILL", name _instigator] call doDialog}] remoteExec ["spawn", side _instigator]; 
					};

					//Delete task marker
					if (missionNameSpace getVariable ["enableObjectiveExactLocation",0] == 1) then 
					{
						[_thisTaskID] remoteExec ["deleteMarker", 0, true];
					};					

					//Manage task system
					if ("RealismMode" call BIS_fnc_getParamValue == 1) then 
					{
						[_thisTaskID, "FAILED"] call BIS_fnc_taskSetState;
					};
				}];
			};
		default { 
			//hint "default" 
			};
	};

	//Setup all missions database
	currentMissionObjectives = missionNamespace getVariable ["MissionObjectives",[]];
	currentMissionObjectives pushBack _thisObjective;
	missionNamespace setVariable ["MissionObjectives",currentMissionObjectives,true];

	//Setup all uncompleted missions database
	_currentUncompletedObjectives = missionNamespace getVariable ["missionUncompletedObjectives",[]];
	_currentUncompletedObjectives pushBack _thisObjective;
	missionNamespace setVariable ["missionUncompletedObjectives",_currentUncompletedObjectives,true];

	diag_log format ["MissionObjectives setup ! : %1", currentMissionObjectives];
	_thisObjective;
};



generateObjectiveTracker = 
{
	params ["_thisObjectiveObject","_thisObjectiveType"];
	_thisObjective = [];
	_thisObjective pushBack _thisObjectiveObject;
	_thisObjective pushBack _thisObjectiveType;
	_objectiveUniqueID = format ["%1%2",_thisObjectiveType, random 10000];
	_thisObjective pushBack _objectiveUniqueID;
	_thisObjective pushBack (getPos _thisObjectiveObject);
	_thisObjective;
};

//Intel are defined in revealMinorIntel.sqf
doAddMinorIntel = {
	params ["_intelType","_intelPos", ["_intelObject", objNull]];

	_missionEnemyInfo = missionNamespace getVariable ["MissionEnemyInfo",[]];
	_missionEnemyInfo pushBack [_intelType, _intelPos, _intelObject];
	missionNamespace setVariable ["MissionEnemyInfo", _missionEnemyInfo, true];
};


isFarFromExistingObjective = {
	params ["_positionToCheck", ["_distance", 250]];

	private _UncompletedObjective = missionNamespace getVariable ["missionUncompletedObjectives",[]];
	private _UncompletedObjectivePositionList = _UncompletedObjective apply {
		if (count _x > 3) then 
		{
			_x#3
		} else 
		{
			[0,0,0]
		};
	};

	_UncompletedObjectivePositionListFromDistance = _UncompletedObjectivePositionList select { _x distance _positionToCheck < _distance};
	
	(count _UncompletedObjectivePositionListFromDistance == 0)
};



doGenerateObjectiveOnConquest = {
	private _listOfPotentialLocations = (call RPG_fnc_conquestGetPOIs) select {_x#1 == "fullHostile" && _x#3 != "TERMINATE"};

	if (count _listOfPotentialLocations != 0) then 
	{
		private _selectedPosLocation = (selectRandom _listOfPotentialLocations)#2;
		private _numberOfObjectivePerLocation = missionNameSpace getVariable ["objectivePerLocation", 1];;
		private _objectiveTypeArray = ["ammo", "hvt", "bomb", "clearArea", "informant", "collectIntel", "captureFlag", "hostage", "takeAndHold"];

		//Generate objective
		[_objectiveTypeArray, [_selectedPosLocation], _numberOfObjectivePerLocation, false] call generateObjectives;
	};
}; 