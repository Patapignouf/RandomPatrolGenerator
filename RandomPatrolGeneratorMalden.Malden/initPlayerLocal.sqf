//init tp to be able to spawn on the ground on each map
cutText ["FINISHING LOADING MISSION", "BLACK FADED", 100];

player setPos [worldSize,worldSize, 1000];
player enableSimulationGlobal false;
player allowdamage false;
setPlayerRespawnTime 99999999; //Init respawn time

#include "engine\modManager.sqf"
#include "database\missionParameters.sqf"
#include "enemyManagement\behaviorEngine\unitsBehaviorFunctions.sqf"
#include "engine\searchLocation.sqf"
#include "engine\hintManagement\customDialog.sqf"
#include "GUI\scoreBoardGUI\scoreFunctions.sqf"
#include "GUI\qteGUI\qteFunction.sqf"
#include "GUI\missionGUI\missionSetupGUI.sqf"
call compile preprocessFileLineNumbers "engine\challengeSystem.sqf";


forceBluforSetup = "ForceBluforSetup" call BIS_fnc_getParamValue;

//Wait player load
if (!hasInterface || isDedicated) exitWith {};
waitUntil {alive player};
waitUntil {!isNull player && (getClientStateNumber>=10||!isMultiplayer)};
waitUntil {!isNil "factionInfos"};

diag_log format ["Setup Player %1 at position 0", name player];


//prevent player from drowning in loading
[] spawn {
	while {!isTouchingGround player} do { 
		player setOxygenRemaining 100; 
	};
};

enableSentences false;


player setVariable ["role", player getVariable ["initRole","rifleman"], true];

[selectRandom ["LeadTrack01_F","LeadTrack01a_F","LeadTrack01b_F","LeadTrack03_F","LeadTrack01_F_Heli","LeadTrack04_F_EXP","LeadTrack01_F_Mark"], 10, 0.2] call BIS_fnc_playMusic;

cutText ["PREPARING MISSION SETUP", "BLACK FADED", 100];

//Wait for UI totaly loaded
uiSleep 3;

//Define player who configure mission
//Independent leader can choose mission
waitUntil {!isNil "adminExist"};
if (!didJIP) then 
{
	//Check if there is an admin to setup the mission
	if (isMultiplayer && adminExist) then 
	{
		if (call BIS_fnc_admin != 0) then 
		{
			cutText ["PREPARING SETUP", "BLACK FADED", 100];
			player setVariable ["isSetupMission", true];
			player setVariable ["isAdmin", true, true];

				waitUntil { !isNull findDisplay 46 };
				[[], 'GUI\setupGUI\initMissionMenu.sqf'] remoteExec ['BIS_fnc_execVM', player];
		};
	} else 
	{
		//Solo setup or game without  admin setup
		if ( ({isPlayer _x && side _x == independent} count (call BIS_fnc_listPlayers) != 0 && forceBluforSetup == 0)) then 
		{
			if (side player == independent && player == (leader (group player))) then 
			{
				//Display setup menu
				cutText ["PREPARING SETUP", "BLACK FADED", 100];
				player setVariable ["isSetupMission", true];
				waitUntil { !isNull findDisplay 46 };

				[[], 'GUI\setupGUI\initMissionMenu.sqf'] remoteExec ['BIS_fnc_execVM', player];
			};
		} else {
			
			//If there is no independent, blufor leader can choose mission
			if (side player == blufor && player == (leader (group player))) then 
			{
				//Display setup menu
				cutText ["", "BLACK FADED", 100];
				player setVariable ["isSetupMission", true];

				waitUntil { !isNull findDisplay 46 };
				[[], 'GUI\setupGUI\initMissionMenu.sqf'] remoteExec ['BIS_fnc_execVM', player];
			};
		};
	};
};


//Show loading message
[] spawn {

	if (player getVariable ["isSetupMission", false]) then 
	{
		cutText ["", "BLACK FADED", 100];
	} else 
	{
		[[], 'engine\showWaitingSetupScreen.sqf'] remoteExec ['BIS_fnc_execVM', player];
	};
};

//Start custom hint engine
[[], 'engine\hintManagement\customHintManager.sqf'] remoteExec ['BIS_fnc_execVM', player];

//Wait mission setup
waitUntil {missionNamespace getVariable "generationSetup" == true};

//Prevent JIP player from spawn corruption
if (didJIP) then 
{
	waitUntil {!isNil "missionGenerated"};
};

//Format mission settings display to other players
_missionSettings = "";
{
	_currentParam = _x;
	_paramName = _currentParam#1;
	_paramValue = ((_currentParam#0) select {(missionNameSpace getVariable [_currentParam#3,0]) == _x#0})#0#1;
	_missionSettings = format ["%1%2 : %3<br />", _missionSettings, _paramName, _paramValue];
} foreach baseParamsToManage;
[format ["<t color='#ffffff' align='left' size='.6'>Mission settings :<br />%1</t>", _missionSettings],1,-0.1,15,1,-1,789] spawn BIS_fnc_dynamicText;


if (player getVariable ["isSetupMission", false]) then 
{
	player setVariable ["isSetupMission", false];
	[[], 'engine\showWaitingSetupScreen.sqf'] remoteExec ['BIS_fnc_execVM', player];
};

//Wait auto faction builder
waitUntil {!isNil "missionFactionSetup"};
waitUntil {!isNil "missionInitFactionSetup"};


//Load every mission settings dependencies
#include "database\arsenalLibrary.sqf"
#include "objectGenerator\vehicleManagement.sqf"

enableThermal = "EnableThermal" call BIS_fnc_getParamValue;
enableHalo = missionNamespace getVariable "enableHalo";

bluFaction = missionNamespace getVariable "bluforFaction";
indFaction = missionNamespace getVariable "independentFaction";
enableArmedAicraft = missionNamespace getVariable "enableArmedAicraft"; //Default armed aircraft are disabled
enableArmoredVehicle = missionNamespace getVariable "enableArmoredVehicle"; //Default armored vehicle are disabled

//Optimize scripts
private _disableThermal = compile preprocessFileLineNumbers "engine\disableThermal.sqf";
private _generateCivDialogs = compile preprocessFileLineNumbers "enemyManagement\generationEngine\generateCivDialogs.sqf";

//////////////////////////
////Event Handler/////////
//////////////////////////

//Arsenal without save/load when ironMan mode
if (ironMan) then 
{
	[missionNamespace, "arsenalOpened", {
		disableSerialization;
		params ["_display"];
		_display displayAddEventHandler ["keydown", "_this select 3"];
		{(_display displayCtrl _x) ctrlShow false} forEach [44151, 44150, 44146, 44147, 44148, 44149, 44346];
	}] call BIS_fnc_addScriptedEventHandler;
};


// //Validate current player's stuff
// if ((missionNameSpace getVariable "enableLoadoutRestriction") == 1) then 
// {
// 	[missionNamespace, "arsenalClosed", {
// 		disableSerialization;
// 		params ["_display"];

// 		//Check loadout
// 		[player] call validateLoadout;
// 		["AmmoboxExit", player] call BIS_fnc_arsenal;
// 	}] call BIS_fnc_addScriptedEventHandler;
// };


//Init disableThermal
if (enableThermal==0) then 
{
	[] spawn _disableThermal;
};

//Validate mods
if ((missionNameSpace getVariable "enableModChecker") == 1) then 
{
	[] call doCheckRunningModsOnClient;
};

//Hide HUD group to debug the UI 
showHUD [
  true, // scriptedHUD
  true, // info
  true, // radar
  true, // compass
  true, // direction
  true, // menu
  false, // group
  true, // cursors
  true, // panels
  false, // kills
  false  // showIcon3D
];

//Disable miniMap GPS for ACE Player (use microDAGR instead)
if (isClass (configFile >> "CfgPatches" >> "ace_medical")) then 
{
	player enableInfoPanelComponent ["left", "MinimapDisplay", false];
	player enableInfoPanelComponent ["right", "MinimapDisplay", false];
};


//Add ace fortify budget management
if (isClass (configFile >> "CfgPatches" >> "ace_medical")) then 
{
	["ace_fortify_deployFinished", {
		_caller = _this#0#0;
		_price = 50;

		//Add real cost to ace fortifications
		if (side _caller == blufor) then 
		{
			bluforVehicleAvalaibleSpawnCounter = missionNamespace getVariable "bluforVehicleAvalaibleSpawn";
			if (_price <= bluforVehicleAvalaibleSpawnCounter) then 
			{
				_haveCredits = true;
				bluforVehicleAvalaibleSpawnCounter = bluforVehicleAvalaibleSpawnCounter - _price;
				missionNamespace setVariable ["bluforVehicleAvalaibleSpawn", bluforVehicleAvalaibleSpawnCounter, true];
			};	
		} else 
		{
			independentVehicleAvalaibleSpawnCounter = missionNamespace getVariable "bluforVehicleAvalaibleSpawn";
			if (_price <= independentVehicleAvalaibleSpawnCounter) then 
			{
				_haveCredits = true;
				independentVehicleAvalaibleSpawnCounter = independentVehicleAvalaibleSpawnCounter - _price;
				missionNamespace setVariable ["bluforVehicleAvalaibleSpawn", independentVehicleAvalaibleSpawnCounter, true];
			};					
		};
	}] call CBA_fnc_addEventHandler;

	["acex_fortify_objectDeleted", {
		_caller = _this#0;
		_price = 50;

		//Add real cost to ace fortifications
		if (side _caller == blufor) then 
		{
			bluforVehicleAvalaibleSpawnCounter = missionNamespace getVariable "bluforVehicleAvalaibleSpawn";
			if (_price <= bluforVehicleAvalaibleSpawnCounter) then 
			{
				_haveCredits = true;
				bluforVehicleAvalaibleSpawnCounter = bluforVehicleAvalaibleSpawnCounter + _price;
				missionNamespace setVariable ["bluforVehicleAvalaibleSpawn", bluforVehicleAvalaibleSpawnCounter, true];
			};	
		} else 
		{
			independentVehicleAvalaibleSpawnCounter = missionNamespace getVariable "bluforVehicleAvalaibleSpawn";
			if (_price <= independentVehicleAvalaibleSpawnCounter) then 
			{
				_haveCredits = true;
				independentVehicleAvalaibleSpawnCounter = independentVehicleAvalaibleSpawnCounter + _price;
				missionNamespace setVariable ["bluforVehicleAvalaibleSpawn", independentVehicleAvalaibleSpawnCounter, true];
			};					
		};
	}] call CBA_fnc_addEventHandler;

};

//Prevent players from instant death
if !(isClass (configFile >> "CfgPatches" >> "ace_medical")) then 
{
	_handleDamageEH = player addEventHandler ["HandleDamage",{
		private["_damage"];
		if ((lifeState player == "INCAPACITATED")||(lifeState player == "SHOOTING")) then {
			_damage = 0;
		};    
		_damage    
	}];
	
	player setVariable ["HandleDamageEH", _handleDamageEH, true];
} else 
{
	//Only do weapon jamming if loadout restriction is enable
	if ((missionNameSpace getVariable "enableLoadoutRestriction") == 1) then 
	{
		if (missionNameSpace getVariable ["enableOverHeat",1] == 1) then 
		{
			//Add ACE cookoff high probability on enemy weapon
			player addEventHandler["Fired",{
				params ["_unit", "_weapon", "_muzzle", "_mode", "_ammo", "_magazine", "_projectile", "_gunner"];
				[_weapon] call adjustCookOf;
			}];

			//Reduce cookoff on jammed weapon
			["ace_weaponJammed", {
				_this call reduceCookOff;
			}] call CBA_fnc_addEventHandler;
		};
	};

	//Display message to abort when unconscious
	["ace_unconscious", {
		params ["_unit", "_status"];
		
		//Exclude other players
		if (player != _unit) exitWith {}; 

		//Disable physX collision 
		//_unit setPhysicsCollisionFlag !_status;
		_unit setVariable ["isUnconscious", _status, true]; 

		//If unit become unconscious
		if (_status) then 
		{
			[_unit] spawn {
				params ["_unit"];
				sleep 60;
				if (lifeState _unit == "INCAPACITATED" && count (allPlayers select {alive _x && _x distance _unit <5 && lifeState _x != "INCAPACITATED"}) == 0) then 
				{
					private _result = ["No one seems to be helping you, die and go to spectate ?", "Confirm", true, true] call BIS_fnc_guiMessage;

					if (_result) then {
						//systemChat "The player is sure.";
						_unit setDamage 1;
					} else {
						//systemChat "The player is not sure.";
					};
				};
			};

			//Setup timer GUI
			if (missionNameSpace getVariable ["enableSelfRespawnTimer", 0] == 0) then 
			{
				//No self respawn timer (directed by the server)
				[] spawn {
					private _respawnDelay = missionNamespace getVariable "missionRespawnParam";
					(format ["%1%2", name player, random 1000]) cutRsc ["RscTitleDisplayEmpty", "PLAIN"];
					private _display = uiNamespace getVariable "RscTitleDisplayEmpty";
					if (isNull _display) exitWith {};

					// Dimensions et position (coordonnées "safezone"), centré en haut de l'écran
					private _boxW = 0.35;
					private _boxH = 0.05;
					private _boxX = safezoneX + safezoneW * 0.5 - _boxW * 0.5;
					private _boxY = safezoneY + 0.15;

					// Fond de l'interface
					private _ctrlBg = _display ctrlCreate ["RscText", -1];
					_ctrlBg ctrlSetPosition [_boxX, _boxY, _boxW, _boxH];
					_ctrlBg ctrlSetBackgroundColor [0, 0, 0, 0.6];
					_ctrlBg ctrlCommit 0;

					// Texte du décompte
					private _ctrlText = _display ctrlCreate ["RscText", -1];
					_ctrlText ctrlSetPosition [_boxX, _boxY, _boxW, _boxH];
					_ctrlText ctrlSetBackgroundColor [0, 0, 0, 0];
					_ctrlText ctrlSetTextColor [1, 0.25, 0.25, 1];
					_ctrlText ctrlSetFont "RobotoCondensedBold";
					_ctrlText ctrlSetText "";
					_ctrlText ctrlCommit 0;

					{ _x ctrlShow false } forEach [_ctrlBg, _ctrlText];

					private	_currentRespawnTimer = missionNamespace getVariable "missionRespawnParam";
					private	_deathTime = -1;

					private _isShown = false;

					while {!isNull _ctrlBg} do {
						private _notHealthy = (!alive player) || (!(lifeState player == "HEALTHY"));

						if (_notHealthy) then {
							
							_deathTime = _currentRespawnTimer - (round (serverTime) % _currentRespawnTimer);

							if (!_isShown) then {
								{ _x ctrlShow true } forEach [_ctrlBg, _ctrlText];
								_isShown = true;
							};

							_ctrlText ctrlSetText format [localize "RPG_GUI_OVERLAY_RESPAWN", [(_deathTime)/60+.01,"HH:MM"] call BIS_fnc_timetostring];
						} else {

							if (_isShown) then {
								{ _x ctrlShow false } forEach [_ctrlBg, _ctrlText];
								_isShown = false;
							};
						};

						sleep 0.2;
					};
				};
			} else 
			{
				_respawnTimer = missionNamespace getVariable "missionRespawnParam";
				_initialCountDown = [_respawnTimer, false] call BIS_fnc_countDown;
				addMissionEventHandler ["EachFrame",
					{
						if (!(lifeState player == "HEALTHY")) then 
						{
							hintSilent format["Respawn : %1", [(([0, false] call BIS_fnc_countdown)/60)+.01,"HH:MM"] call BIS_fnc_timetostring]
						};
					}
				];
			};

			//Display nearest medic GUI
			[[_unit] , "GUI\displayNearestMedicGUI\displayNearestMedicGUI.sqf"] remoteExec ['BIS_fnc_execVM', _unit];
		};
	}] call CBA_fnc_addEventHandler;

	// player addEventHandler ["HandleDamage", {
	// 	params ["_unit", "_selection", "_damage", "_source", "_projectile", "_hitIndex", "_instigator", "_hitPoint"];

	// 	if (lifeState _unit == "INCAPACITATED") then 
	// 	{
	// 		_unit setVariable ["isUnconscious", true, true]; 
	// 	};

	// 	// Retourner la valeur du dommage pour l’appliquer normalement
	// 	_damage
	// }];
};

//Init player rank
[[player, true], 'engine\rankManagement\rankManager.sqf'] remoteExec ['BIS_fnc_execVM', player];

//Init player survivor objective
[[player], 'engine\objectiveManagement\survivorObjectiveManagement.sqf'] remoteExec ['BIS_fnc_execVM', player];

//Init player respawn ticket
[player, -1, true] call BIS_fnc_respawnTickets;


//Corpse manager
_respawnEH = player addEventHandler ["Respawn",{ 
	params ["_unit", "_corpse"];
	_corpse setVariable ["isPlayerObject",true, true];
	[_corpse] spawn {
		params ["_corpse"];
		uiSleep 500;
		deleteVehicle _corpse;
	};
}];
player setVariable ["RespawnEH", _respawnEH, true];

diag_log format ["Setup Player %1 at position 1", name player];

//Setup briefing 
player createDiarySubject ["RPG", "RPG"];
_diaryIntel = player createDiaryRecord ["RPG", ["RPG intel", "You can see here all intels collected : <br/>"]];
player setVariable ["diaryIntel", _diaryIntel];
player createDiaryRecord ["RPG", ["RPG respawn",localize "STR_DIARY_RESPAWN"]];
player createDiaryRecord ["RPG", ["RPG arsenal",localize "STR_DIARY_ARSENAL"]];
player createDiaryRecord ["RPG", ["RPG experience",localize "STR_DIARY_EXPERIENCE"]];
player createDiaryRecord ["RPG", ["RPG side tasks",localize "STR_DIARY_SIDE_TASK"]];
player createDiaryRecord ["RPG", ["RPG tokens",localize "STR_DIARY_TOKENS"]];


if (side player == independent) then 
{
	//Setup briefing independent
	player createDiaryRecord ["RPG", ["RPG objectives", "Help the people in the civilian location. Complete the tasks assigned to your unit to finish the mission. You can also ask citizens for intel to help you prepare the operation.
	"]];

	if (player == (leader (group player))) then
	{	
		//Disable ind VIP feature
		// if (!didJIP) then 
		// {
		// 	diag_log format ["Warlord is set to player : %1", name player];
		// 	player addEventHandler ["Killed", {
		// 		params ["_unit", "_killer", "_instigator", "_useEffects"];
		// 		diag_log format ["Warlord has been killed by : %1", _killer];
		// 		diag_log format ["Mission end !"];
		// 		[['IND_DEAD'], 'engine\objectiveManagement\endMission.sqf'] remoteExec ['BIS_fnc_execVM', 2];
		// 	}];
		// };
	};

	//Wait for the player to choose position
	waitUntil {!isNil "missionGenerated"};

	player setVariable ["sideBeforeDeath","independent"];
	_spawnPos = [initCityLocation, 1, 30, 3, 0, 20, 0, [], [initCityLocation,initCityLocation]] call BIS_fnc_findSafePos;
	diag_log format ["Player %1 has spawn on position %2", name player, _spawnPos];
	player setPos (_spawnPos);

	//Manage loadout
	[player, indFaction] call doInitializeLoadout;
	player setVariable ["spawnLoadout", getUnitLoadout player];

	//Manage arsenal	
	[VA1] call setupPlayerLoadout;

	//Add vehicle shop
	VA1 addAction [format ["<img size='2' image='\a3\ui_f_oldman\data\IGUI\Cfg\holdactions\holdAction_market_ca.paa'/><t size='1'>%1</t>", localize "STR_ACTIONS_OPEN_VEHICLE_SHOP"],{
			//Define parameters
			params ["_object","_caller","_ID","_avalaibleVehicle"];

			//Define independent shop vehicle
			_independentUnarmedVehicle = bluforUnarmedVehicle_db select {_x select 1  == indFaction} select 0 select 0;
			_independentUnarmedChopper = bluforUnarmedVehicleChopper_db select {_x select 1  == indFaction} select 0 select 0;

			[["independentVehicleAvalaibleSpawn", _independentUnarmedVehicle, [], [], _independentUnarmedChopper, [], [], [], [], [], []], 'GUI\vehicleSpawnerGUI\vehicleSpawner.sqf'] remoteExec ['BIS_fnc_execVM', _caller];
	},_x,3,true,false,"","(_target distance _this <5) && (_this getVariable 'role' == 'leader' || _this getVariable 'role' == 'pilot')"];

	waituntil {!isNil "isBluforAttacked" && !isNil "isIndAttacked"};
	if (isIndAttacked) then
	{
			[["Vos informateurs vous informent qu'une attaque est en cours sur votre position.",independent], 'engine\doGenerateMessage.sqf'] remoteExec ['BIS_fnc_execVM', 0];
			[["Le QG vous informe qu'une attaque est probablement en cours sur la ville alliée.",blufor], 'engine\doGenerateMessage.sqf'] remoteExec ['BIS_fnc_execVM', 0];
	};
};

if (side player == blufor) then
{
	//Setup briefing blufor
	player createDiaryRecord ["RPG", ["RPG objectives", localize "STR_DIARY_OBJECTIVE"]];
	player createDiaryRecord ["RPG", ["RPG FOB", localize "STR_DIARY_FOB"]];
	player createDiaryRecord ["RPG", ["RPG vehicles", localize "STR_DIARY_VEHICLE"]];
	
	diag_log format ["Setup Player %1 at position 2", name player];

	//Wait for the player to choose position
	waitUntil {!isNil "missionGenerated"};


	player setVariable ["sideBeforeDeath","blufor"];
	
	//manage carrier spawn
	//Move player
	_spawnPos = [];
	if (isNil "USS_FREEDOM_CARRIER") then 
	{
		_spawnPos = [initBlueforLocation, 1, 30, 1, 0, 30, 0, [], [initBlueforLocation, initBlueforLocation]] call BIS_fnc_findSafePos;
		player setPos (_spawnPos);
	} else 
	{
		waitUntil {(!(isNil "initBlueforLocation"))};
		waitUntil {((initBlueforLocation#2) == 24)};

		_spawnPos = initBlueforLocation;

		//Fix catapult on carrier
		[_spawnPos] spawn {
				params ["_spawnPos"];
				waitUntil { !(isNull (missionNamespace getVariable ["USS_FREEDOM_CARRIER",objNull])) };				

				["Carrier %1 Found. Client Initilising.",USS_FREEDOM_CARRIER] call BIS_fnc_logFormatServer;
				if (count (USS_FREEDOM_CARRIER getVariable ["bis_carrierParts", []]) == 0) then {
					["Carrier %1 is empty. Client Fixing.",str "bis_carrierParts"] call BIS_fnc_logFormatServer;
					private _carrierPartsArray = (configFile >> "CfgVehicles" >> typeOf USS_FREEDOM_CARRIER >> "multiStructureParts") call BIS_fnc_getCfgDataArray;
					private _partClasses = _carrierPartsArray apply {_x select 0};
					private _nearbyCarrierParts = nearestObjects [USS_FREEDOM_CARRIER,_partClasses,500];
					{
						private _carrierPart = _x;
						private _index = _forEachIndex;
						{
							if ((_carrierPart select 0) isEqualTo typeOf _x) exitWith { _carrierPart set [0,_x]; };
						} forEach _nearbyCarrierParts;
						_carrierPartsArray set [_index,_carrierPart];
					} forEach _carrierPartsArray;
					USS_FREEDOM_CARRIER setVariable ["bis_carrierParts",_nearbyCarrierParts];
					["Carrier %1 was empty. Now contains %2.",str "bis_carrierParts",USS_FREEDOM_CARRIER getVariable ["bis_carrierParts", []]] call BIS_fnc_logFormatServer;
				};

				//End init
				[USS_FREEDOM_CARRIER,_spawnPos] spawn { 
					params ["_USSCarrier","_spawnPos"];
					_handleScirpt = _USSCarrier call BIS_fnc_Carrier01Init;

					//Disable player physics until carrier has spawn
					player enableSimulationGlobal false;
					cutText ["ARRIVING ON CARRIER", "BLACK FADED", 100];
					//systemChat "_handleScirpt";

					//Loop
					while {sleep 1; !(isNull _handleScirpt)} do 
					{ 
						player enableSimulationGlobal false;
						cutText ["ARRIVING ON CARRIER", "BLACK FADED", 100];
						//systemChat "_handleScirpt";
					};

					//Play random radio sound
					[] spawn {
						playMusic ["RadioAmbient5", 1];
						sleep 4;
						playMusic "";
					};

					//Tp player on carrier
					sleep 15;
					player enableSimulationGlobal true;
					systemChat format ["position to move : %1", _spawnPos];
					player setVelocity [0, 0, 0];
					player setPosASL [_spawnPos#0-105 + random 15,_spawnPos#1-18+random 15,_spawnPos#2+0.5];
					titleCut ["WELCOME ON BOARD", "BLACK IN", 5];
				};
			};

			//Wait for USS Carrier spawn
			sleep 15;

			//Add Action for TP on the carrier
			_actionIdCarrier = player addAction ["Move to the carrier",{
				//Define parameters
				params ["_object","_caller","_ID","_spawnPos"];

				_caller setPosASL [_spawnPos#0-105 + random 15,_spawnPos#1-18+random 15,_spawnPos#2+0.5];

			},_spawnPos,1.5,true,false,"","(initBlueforLocation distance _this <150)"];
			player setUserActionText [_actionIdCarrier, "Move to the carrier", "<img size='3' image='\a3\ui_f_oldman\data\IGUI\Cfg\holdactions\map_ca.paa'/>"];

			//Add action moving to boat
			_actionIdBoat = player addAction ["Move to the boat",{
				//Define parameters
				params ["_object","_caller","_ID","_spawnPos"];

				_caller setPosASL [(_spawnPos#0)-40, (_spawnPos#1)+70,0];

			},_spawnPos,1.5,true,false,"","(initBlueforLocation distance _this <150)"];
			player setUserActionText [_actionIdBoat, "Move to the boat", "<img size='3' image='\a3\ui_f\data\igui\cfg\actions\loadvehicle_ca.paa'/>"];
	};

	[player, bluFaction] call doInitializeLoadout;
	diag_log format ["Player %1 has spawn on position %2", name player, _spawnPos];
	player setVariable ["spawnLoadout", getUnitLoadout player];

	//Manage arsenal
	waitUntil{!isNil "bluforFOBBuild"};
	if (ironMan) then 
	{
		[VA2] call setupPlayerLoadout;	
	} else 
	{
		[VA2] call setupPlayerLoadoutRemake;
	};

	[] spawn {
		waitUntil {!isNil "bluformobilehq"};
		
		//TODO FIX Mobile HQ Arsenal action
		if (ironMan) then 
		{
			[bluforMobileHQ] call setupPlayerLoadout;	
		} else 
		{
			[bluforMobileHQ] call setupPlayerLoadoutRemake;	
		};
	};


	//Add heal action to VA2
	_actionIdHeal = VA2 addAction 
	[
		"<img size='2' image='\a3\ui_f\data\IGUI\Cfg\holdactions\holdAction_reviveMedic_ca.paa'/><t color='#00bc1a'>Heal all players around here</t>", 
		{
			{
				if ((_x distance player) < 50) then
				{
					//Heal player if mission's setup wasn't safe 
					if (isClass (configFile >> "CfgPatches" >> "ace_medical")) then 
					{
						[objNull, _x] call ace_medical_treatment_fnc_fullHeal;
					} else 
					{
						_x setDamage 0;
					};

					//Display heal message information
					[["<t color='#6AA84F' size='.8'>You have been healed</t>",0,0,2,0,0,789], BIS_fnc_dynamicText] remoteExec ["spawn", _x];
				};
			} foreach allPlayers;

		
			// ["<t color='#6AA84F' size='.8'>You have been healed</t>",0,0,2,0,0,789] spawn BIS_fnc_dynamicText;
		},
		nil,		// arguments
		3,		// priority
		true,		// showWindow
		false,		// hideOnUse
		"",			// shortcut
		"true",		// condition
		50,			// radius
		false,		// unconscious
		"",			// selection
		""			// memoryPoint
	];


	//Add rank action to VA2
	_actionIdRankManager = VA2 addAction 
	[
		"<img size='2' image='\a3\ui_f\data\IGUI\Cfg\holdactions\holdAction_thumbsup_ca.paa'/><t color='#0433b1'>Show rank and experience</t>", 
		{
			//Open player rank manager
			[[], 'GUI\rankGUI\rankGUI.sqf'] remoteExec ['BIS_fnc_execVM', player];

		},
		nil,		// arguments
		4,		// priority
		true,		// showWindow
		false,		// hideOnUse
		"",			// shortcut
		"true",		// condition
		50,			// radius
		false,		// unconscious
		"",			// selection
		""			// memoryPoint
	];
	//player setUserActionText [_actionIdHeal, "Heal", "<img size='2' image='\a3\ui_f\data\IGUI\Cfg\Actions\heal_ca'/>"];

	//Add heal action to VA2
	_actionShowRoles = VA2 addAction 
	[
		"<img size='2' image='\a3\missions_f_oldman\data\img\holdactions\holdAction_follow_start_ca.paa'/><t color='#5400ac'>Show roles</t>", 
		{
			_playerRoles = "";
			{
				_playerRoles = format ["%1\n%2 %3",_playerRoles, _x getVariable "role" , name _x];
			} foreach (allPlayers select {side _x == blufor});
			hint _playerRoles;
		},
		nil,		// arguments
		3,		// priority
		true,		// showWindow
		false,		// hideOnUse
		"",			// shortcut
		"true",		// condition
		50,			// radius
		false,		// unconscious
		"",			// selection
		""			// memoryPoint
	];

	//Add vehicle spawn option 
	waitUntil{!isNil "TPFlag1"};
	if (isNil "USS_FREEDOM_CARRIER") then 
	{
		TPFlag1 addAction [format ["<img size='2' image='\a3\ui_f_oldman\data\IGUI\Cfg\holdactions\holdAction_market_ca.paa'/><t size='1'>%1</t>", localize "STR_ACTIONS_OPEN_VEHICLE_SHOP"],{

					//Define parameters
					params ["_object","_caller","_ID","_avalaibleVehicle"];

					[["bluforVehicleAvalaibleSpawn", bluforUnarmedVehicle, bluforArmedVehicle, bluforArmoredVehicle, bluforUnarmedVehicleChopper, bluforArmedChopper, bluforDrone, bluforFixedWing, bluforFixedWingTransport, bluforBoat, bluforStaticWeapon], 'GUI\vehicleSpawnerGUI\vehicleSpawner.sqf'] remoteExec ['BIS_fnc_execVM', _caller];
			},_x,3,true,false,"","(_target distance _this <5) && (_this getVariable 'role' == 'leader' || _this getVariable 'role' == 'pilot')"];	
	} else 
	{
		TPFlag1 addAction [format ["<img size='2' image='\a3\ui_f_oldman\data\IGUI\Cfg\holdactions\holdAction_market_ca.paa'/><t size='1'>%1</t>", localize "STR_ACTIONS_OPEN_VEHICLE_SHOP"],{

					//Define parameters
					params ["_object","_caller","_ID","_avalaibleVehicle"];

					[["bluforVehicleAvalaibleSpawn", bluforUnarmedVehicle, bluforArmedVehicle, bluforArmoredVehicle, bluforUnarmedVehicleChopper, bluforArmedChopper, bluforDrone, bluforFixedWing, bluforFixedWingTransport, bluforBoat, bluforStaticWeapon], 'GUI\vehicleSpawnerGUI\vehicleSpawnerCarrier.sqf'] remoteExec ['BIS_fnc_execVM', _caller];
			},_x,3,true,false,"","(_target distance _this <5) && (_this getVariable 'role' == 'leader' || _this getVariable 'role' == 'pilot')"];	
	};

	TPFlag1 addAction [format ["<img size='2' image='\a3\ui_f_oldman\data\IGUI\Cfg\holdactions\holdAction_market_ca.paa'/><t size='1'>%1</t>", localize "STR_ACTIONS_OPEN_SUPPORT_SHOP"],{
			//Define parameters
			params ["_object","_caller","_ID","_avalaibleVehicle"];

			[[true], 'GUI\supportGUI\supportGUI.sqf'] remoteExec ['BIS_fnc_execVM', _caller];
	},_x,3,true,false,"","_target distance _this <5"];

	//Ask for mission
	if ((missionNameSpace getVariable ["campaignExtended",0] == 1) && (missionNamespace getVariable "enableCampaignMode")) then 
	{
		//Add action on map object
		TPFlag1 addAction [format ["<img size='2' image='\a3\ui_f\data\IGUI\Cfg\holdactions\holdAction_search_ca.paa'/><t size='1'>%1</t>", localize "STR_ACTIONS_ASK_MISSION"],{
				//Define parameters
				params ["_object","_caller","_ID","_avalaibleVehicle"];

				private _objectiveToCheckList = avalaibleTypeOfObjectives;

				//Filter available objectives
				{
					_currentObjectiveToCheck = _x;
					if ((avalaibleTypeOfObj) findIf {_currentObjectiveToCheck#0 == (_x)} == -1) then 
					{
						_objectiveToCheckList = _objectiveToCheckList - [_x];
					};
				} foreach avalaibleTypeOfObjectives;

				_objectivesAvailable = [["Random", "random"]] + (_objectiveToCheckList apply {[_x#1,_x#0]});

				_objectivesAvailable call fnc_selectMissionGui;

		},_x,3,true,false,"","(_target distance _this <5) && ((_this getVariable 'role' == 'leader') || (_this getVariable ['isAdmin', false]))"];

		//Advice players
		player createDiaryRecord ["RPG", ["RPG Campaign",localize "STR_DIARY_EXTENDED_CAMPAIGN"]];
	};

	//Add fast travel 
	if (missionNameSpace getVariable ["fastTravel", 0] == 1) then
	{
		TPFlag1 addAction [format ["<img size='2' image='\a3\ui_f_orange\Data\CfgOrange\Missions\action_fragment_back_ca.paa'/><t size='1'>%1</t>", localize "STR_ACTIONS_OPEN_FAST_TRAVEL"],{
				//Define parameters
				params ["_object","_caller","_ID","_avalaibleVehicle"];

				
				[[true], 'GUI\respawnGUI\respawnMapGUI.sqf'] remoteExec ['BIS_fnc_execVM', _caller];
		},_x,5,true,false,"","_target distance _this <5"];
	};

	//Add abort action to TPFlag1
	_actionIdAbortMission = TPFlag1 addAction 
	[
		"<img size='2' image='\a3\ui_f\data\IGUI\Cfg\holdactions\holdAction_takeOff1_ca.paa'/><t color='#FF0000'>Abort mission</t>", 
		{
			[['ABORT', true], 'engine\objectiveManagement\endMission.sqf'] remoteExec ['BIS_fnc_execVM', 2];
		},
		nil,		// arguments
		0,		// priority
		true,		// showWindow
		false,		// hideOnUse
		"",			// shortcut
		"_this getVariable 'role' == 'leader'",		// condition
		5,			// radius
		false,		// unconscious
		"",			// selection
		""			// memoryPoint
	];
	
	waituntil {!isNil "isBluforAttacked" && !isNil "isIndAttacked"};
	if (isBluforAttacked) then
	{
			//There's an issue : this message will erase the first one for Blufor
			[["Le QG vous informe qu'une attaque est possiblement en cours sur vos positions dans quelques de minutes, quittez les lieux avant leur arrivée.",blufor], 'engine\doGenerateMessage.sqf'] remoteExec ['BIS_fnc_execVM', 0];
	};
};

//Disable revive if ACE medic is enable
if (isClass (configFile >> "CfgPatches" >> "ace_medical")) then 
{
	[player] call BIS_fnc_disableRevive;
};

//Init accuracy manager 
if (missionNameSpace getVariable ["enableAccuracyTrack", 1] == 1) then 
{	
	execVM "engine\accuracyManager.sqf";
};


//Generate civilian dialogs
[] spawn _generateCivDialogs;


//Weapon forbidden script 
if (missionNameSpace getVariable ["gunsOnly", 0] == 1) then 
{
	[player] spawn {
		params ["_choosenPlayer"];

		while {sleep 1; true} do 
		{
			//Get reporter weapon
			_primaryWeapon = primaryWeapon _choosenPlayer;
			//_secondaryWeapon = secondaryWeapon _choosenPlayer;

			if (_primaryWeapon != "") then
			{
				[["<t color='#ff0000' size='5'>RIFLES ARE NOT ALLOWED</t><br/>", "PLAIN", -1, true, true]] remoteExec ['cutText', _choosenPlayer];
			};
		};
	};
};


//Talk to civilian 
if (missionNameSpace getVariable ["talkToCiv", 1] == 1) then 
{
	player setVariable ["canTalkToCiv", true, true];
} else 
{
	player setVariable ["canTalkToCiv", false, true];
};


//Show a special message when there is a teamkill
_KilledEH = player addEventHandler ["Killed", {
	params ["_unit", "_killer", "_instigator", "_useEffects"];
	diag_log format ["%1 has been killed by : %2", name _unit, name _instigator];

	//Check if the killer is a player
	if (isPlayer _instigator) then 
	{
		//Check if player are on opposite side
		if ([side _instigator, playerSide] call BIS_fnc_sideIsEnemy) then 
		{
			//Find distance between killed unit and killer
			_distance = 0;

			if (isRemoteControlling _instigator) then 
			{
				_distance = (remoteControlled _instigator) distance _unit;
			} else 
			{
				_distance = _instigator distance _unit;
			};	
			
			//Store kill distance
			[[_distance], 
			{
				params ["_distance"];
				_infantryKillRange = player getVariable ["RPG_ranking_infantry_killRange", 0];

				if (_infantryKillRange < _distance) then 
				{
					player setVariable ["RPG_ranking_infantry_killRange", _distance, true];
				};
			}] remoteExec ["spawn", _instigator]; 


			if (_distance<100 || _distance>5000) then {_distance = nil};
			[[_distance], {params ["_distance"]; [1, "RPG_ranking_infantry_kill", _distance] call doUpdateRank;}] remoteExec ["spawn", _instigator]; 

		} else 
		{
			
			[[_unit, _instigator], {params ["_unit", "_instigator"]; ["STR_RPG_HC_NAME", "STR_RPG_HC_TEAMKILL", name _unit, name _instigator] call doDialog}] remoteExec ["spawn", side _instigator]; 

			if (_instigator != _unit) then 
			{
				//Punish killer with XP loss
				[{[-50,3] call doUpdateRankWithPenalty}] remoteExec ["call", _instigator];

				//Add dialog to punish the teamkiller
				[[_instigator], {
					params ["_instigator"]; 
						
						//Wait spectator mode
						sleep 5;

						// 1. display GUI
						("TAG_RscPunishPrompt" call BIS_fnc_rscLayer) cutRsc ["TAG_RscPunishPrompt", "PLAIN", 0, true];

						[_instigator] spawn {
							params ["_instigator"];
							// 2. wait display to be available
							private _titleDisplay = objNull;
							waitUntil {
								_titleDisplay = uiNamespace getVariable ["TAG_PunishPrompt_Display", objNull];
								!isNull _titleDisplay
							};

							// 3. move display and adjust content
							private _clickCtrl = _titleDisplay displayCtrl 9001;
							private _pos = ctrlPosition _clickCtrl; // [x, y, w, h]
							private _minX = _pos select 0;
							private _minY = _pos select 1;
							private _maxX = _minX + (_pos select 2);
							private _maxY = _minY + (_pos select 3);

							// store data on player
							player setVariable ["TAG_punishPrompt_Bounds", [_minX, _maxX, _minY, _maxY]];
							player setVariable ["TAG_punishPrompt_IsActive", true];
							player setVariable ["TAG_punishTeamKiller", _instigator];
							_clickCtrl ctrlSetStructuredText parseText format ["<a color='#ff0000' size='1'><t color='#ff0000'>Click here to punish %1</t></a>", name _instigator];

							// 4. Add listener to spectator mode
							private _mapDisplay = findDisplay 60492; // ID natif d'ArmA pour la carte principale

							TAG_healPrompt_MouseEHId = _mapDisplay displayAddEventHandler ["MouseButtonDown", {
								params ["_mapDisplay", "_button", "_mx", "_my"];
								
								// Listen left mouse button
								if (_button == 0 && {player getVariable ["TAG_punishPrompt_IsActive", false]}) then {
									private _bounds = player getVariable ["TAG_punishPrompt_Bounds", []];
									if (_bounds isEqualTo []) exitWith {};
									_bounds params ["_minX", "_maxX", "_minY", "_maxY"];

									// 5. check if the player click on the display
									if (_mx >= _minX && _mx <= _maxX && _my >= _minY && _my <= _maxY) then {
										
										_instigator = player getVariable "TAG_punishTeamKiller";
										_instigator setDamage 1;
										[[_instigator], {params ["_instigator"]; ["STR_RPG_HC_NAME", "STR_RPG_HC_PUNISH", name _instigator] call doDialog}] remoteExec ["spawn", side _instigator]; 

										// clean
										player setVariable ["TAG_punishPrompt_IsActive", false];
										("TAG_RscPunishPrompt" call BIS_fnc_rscLayer) cutFadeOut 0.1;
									};
								};
							}];
							
							//wait display to vanish
							sleep 10;
							// clean 
							player setVariable ["TAG_punishPrompt_IsActive", false];
							("TAG_RscPunishPrompt" call BIS_fnc_rscLayer) cutFadeOut 0.1;

						};
					}
				] remoteExec ["spawn", _unit]; 
			};
		};
	};
}];
player setVariable ["KilledEH", _KilledEH, true];

//If a player join in progress he will be teleported to his teamleader (WIP feature)
if (didJIP) then 
{
	diag_log format ["Player %1 has arrived on JIP", name player];
	//Check if player is trying to respawn by deco/reco method
	_deadPlayerList = [];
	if (missionNameSpace getVariable ["respawnCheat", 0] == 1) then
	{
		_deadPlayerList = missionNamespace getVariable "deadPlayer";
	};

	if (count (_deadPlayerList select { _x == (name player) }) == 0) then 
	{
		//Disable specific respawn menu
		player setVelocity [0, 0, 0];
		player setPos [worldSize,worldSize,0];
		player allowdamage false;
		[[], 'GUI\respawnGUI\initPlayerRespawnMenu.sqf'] remoteExec ['BIS_fnc_execVM', player];
	} else 
	{
		player setPos [-500,-500];
		player setDamage 1;
	};
} else {
	//Let's get it started !
	player setVelocity [0, 0, 0]; //reset speed
	player allowdamage true;
	player enableSimulationGlobal true;
};


//Remove arsenal from player 
[] spawn {
	uiSleep 5;
	player call RemoveArsenalActionFromGivenObject;
};

//Make the player doesn't count on RTB for 90 secs 
[] spawn 
{
	uiSleep 90;
	player setVariable ["canRTB", true, true];
};

if (didJIP && count (units group player) == 1 && count (allPlayers select {side _x == side player}) != 1) then 
{
	private _resultAlone = ["You seem to be alone in your squad, do you want to join another ?", "Confirm", true, true] call BIS_fnc_guiMessage;

	if (_resultAlone) then {
		//systemChat "The player is sure.";
		[player] joinSilent (group (selectRandom (allPlayers select {side _x == side player && _x != player})));
	} else {
		//systemChat "The player is not sure.";
	};
};

//Add RPG menu 
[] spawn
{
	waitUntil {!isNull(findDisplay 46)};
	
	(findDisplay 46) displayAddEventHandler ["KeyDown",
	{
		if(_this select 1 == profileNameSpace getVariable ["RPG_Menu_Key", 0x16])
		then
		{
			[[], 'GUI\RPGMenuGUI\RPGMenu.sqf'] remoteExec ['BIS_fnc_execVM', player];
		};
	}];
};

//Setup default TFAR radio frequency
if (isClass (configFile >> "CfgPatches" >> "task_force_radio")) then {
	"50" call TFAR_fnc_setPersonalRadioFrequency;
};

//Heal player if mission's setup wasn't safe 
if (isClass (configFile >> "CfgPatches" >> "ace_medical")) then 
{
	[objNull, player] call ace_medical_treatment_fnc_fullHeal;
} else 
{
	player setDamage 0;
};


#include "GUI\mapIndicatorGUI\GPSJamManager.sqf"
#include "GUI\mapIndicatorGUI\mapRealTimeMarkers.sqf"
#include "engine\tentActionManagement.sqf"

//Add solo tank crew feature
if (missionNameSpace getVariable ["enableSoloCrewTank", 1] == 1) then 
{
	player addEventHandler ["GetInMan", {
		params ["_unit", "_role", "_vehicle", "_turret"];

		// check if the vehicle is a tank or tank like
		if (_vehicle isKindOf "Tank" || _vehicle isKindOf "Wheeled_APC_F" || _vehicle isKindOf "TrackedAPC") then {
			
			// if the player enter as driver then start solo crew script
			if (_role == "driver") then {
				

				// 1. If turret is empty add an AI to make solo crew
				if (isNull (gunner _vehicle)) then {
					private _group = createGroup [side _unit, true];
					private _aiGunner = _group createUnit ["B_Survivor_F", [0,0,0], [], 0, "NONE"];
					
					_aiGunner hideObjectGlobal true; // make AI invisible
					_aiGunner allowDamage false;     // Invincible
					_aiGunner moveInGunner _vehicle; // Move AI to gunner place, maybe driver is better :p
					
					// Keep ai variable in the vehicle to allow cleaning
					_vehicle setVariable ["my_solo_ai_gunner", _aiGunner, true];
				};

				// 2. Give control to gunner
				_unit action ["TakeVehicleControl", _vehicle];
				
				//Move player to turret role to allow solo crew
				_unit action ["MoveToGunner", _vehicle];  
			};
		};
	}];

	// Clean when player leave vehicle
	player addEventHandler ["GetOutMan", {
		params ["_unit", "_role", "_vehicle", "_turret"];

		private _aiGunner = _vehicle getVariable ["my_solo_ai_gunner", objNull];
		if (!isNull _aiGunner) then {
			deleteVehicle _aiGunner; // Delete AI
			_vehicle setVariable ["my_solo_ai_gunner", nil, true];
		};
	}];
};

//Joining message 
[format [(format ["%1", localize "STR_RPG_SETUP_ROLE_ANNOUNCEMENT"]), name player,  [player getVariable "role"] call getClassInformation]] remoteExec ["systemChat", 0, true]; //Display message to every client 

//Display welcome message
5 fadeMusic 0;
uiSleep 5;
playMusic "";
[parseText "<t font='PuristaBold' size='1.6'>Welcome to <br />Random Patrol Generator</t><br />by Patapignouf", true, nil, 7, 0.7, 0] spawn BIS_fnc_textTiles;
uiSleep 20;
[format ["Somewhere on %1",worldName], format ["Year %1", date select 0], mapGridPosition player] spawn BIS_fnc_infoText;


//Display tutorial for new players 
_playerCurrentXP = [player] call getExperience;
if (_playerCurrentXP < 50) then 
{
	localize "STR_RPG_TUTO_WELCOME" hintC [
		localize "STR_RPG_TUTO_OBJ",
		localize "STR_RPG_TUTO_LOADOUT",
		localize "STR_RPG_TUTO_VEHICLE",
		localize "STR_RPG_TUTO_RESPAWN"
	];
};