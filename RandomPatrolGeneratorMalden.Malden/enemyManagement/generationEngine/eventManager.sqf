//New Event Manager hop this will handle more BIS_fnc_setCuratorAttributes
//First it will generate supply drop 


generateDropBox = compile preprocessFileLineNumbers "enemyManagement\generationEngine\generateDropBox.sqf";

_isDropAllowed = missionNameSpace getVariable ["enableEventSupplyDrop", 1];
isDropCurrentlyActive = false;
_harassAvailable = missionNameSpace getVariable ["numberOfHarassAvailable", 0];
isHarassCurrentlyActive = false;

while {sleep 600; true} do  
{
	sleep (random 400);

	if (_isDropAllowed == 1 && !isDropCurrentlyActive) then 
	{
		isDropCurrentlyActive = true;

		//Spawn supply box async
		[] spawn 
		{
			sleep (random 360);

			//Generate drop box (si de objective)
			//_randomPositionOnLand = [nil, ["water"]] call BIS_fnc_randomPos; //Full random
			private _playerPos = getPos (selectRandom allPlayers);
			_randomPositionOnLand = [[_playerPos, 3000], [[_playerPos, 1500], "water"]] call BIS_fnc_randomPos;
			[_randomPositionOnLand] call generateDropBox;

			//Debug only
			// _name = format ["DropBox%1", random 5000];
			// _pos = _randomPositionOnLand;
			// createMarkerLocal [_name, _pos];
			// _name setMarkerTypeLocal  "selector_selectedMission";
			// _name setMarkerTextLocal  _name;

			//Reset supply objective
			sleep 3600;
			isDropCurrentlyActive = false;
		};
	};

	_harassAvailable = missionNameSpace getVariable ["numberOfHarassAvailable", 0];
	if (0 < _harassAvailable) then 
	{
		//Do harass if available 
		if (!isHarassCurrentlyActive) then 
		{
			[_harassAvailable] spawn 
			{
				params ["_harassAvailable"];
				
				//Check air support
				private _thisAvailableOpforFixedWingTransport = baseEnemyFixedWingTransport;
    			private _thisAvailableOpforUnarmedChopperVehicle = baseEnemyUnarmedChopperGroup ;
				private _thisAvailableOpforArmedChopperVehicle = baseEnemyArmedChopperGroup;
				_isGroundOnly = false;
				if ((count _thisAvailableOpforFixedWingTransport == 0) && (count _thisAvailableOpforUnarmedChopperVehicle == 0)) then 
				{
					_isGroundOnly = true;
				};				

				//Begin harass
				private _missionFOBRegistry = missionNameSpace getVariable ["RPG_OPFORFobList",[]];
				private _missionAirBaseRegistry = missionNameSpace getVariable ["RPG_OPFORAirBaseList",[]];
				private _thingsHappens = true;

				if (count _missionAirBaseRegistry == 0) then 
				{
					_isGroundOnly = true;
				};

				//50% Air 50% Ground
				if ((random 100 <50) || (_isGroundOnly)) then 
				{
					private _closestResult = [_missionFOBRegistry] call fnc_findClosestPlayerPoint;
					private _distance = _closestResult#2;
					private _luckyPlayerToAttack = _closestResult#1;
					private _FOBLocation = _closestResult#0;
					private _positionToAttack = getPos (_luckyPlayerToAttack);

					//Not distance too close or too long
					if (_distance == -1) exitWith {_thingsHappens = false;};
					if (_distance < 250) exitWith {_thingsHappens = false;};
					if (_distance > 3000) exitWith {_thingsHappens = false;};

					private _numberOfOpforInCombat = [_luckyPlayerToAttack] call checkOpforUnitInCombatAround;
					if (_numberOfOpforInCombat < 3) exitWith {_thingsHappens = false;}; 

					//Have to generate enemy wave
					[_positionToAttack, _FOBLocation] call doGenerateHarassWithVehicleFromFOB;

					//Alert players 75% chance
					if (random 100>25) then 
					{
						[[_positionToAttack], {params ["_positionToAttack"]; ["STR_RPG_HC_NAME", "STR_RPG_HC_ENEMY_REINFORCEMENT_FROM_FOB", mapGridPosition (_positionToAttack)] call doDialog}] remoteExec ["spawn", 0]; 
					};
				} else 
				{
					private _luckyPlayer = selectRandom allPlayers;					
					private _numberOfOpforInCombat = [getpos _luckyPlayer] call checkOpforUnitInCombatAround;
					if (_numberOfOpforInCombat < 3) exitWith {_thingsHappens = false;};  // Player not detected
					_positionToAttack = getPos _luckyPlayer;
					_thingsHappens = false;
					
					//Chopper reinforcement 50%
					if (count _thisAvailableOpforUnarmedChopperVehicle != 0 &&  random 100 < 50) then 
					{
						[_positionToAttack] call doGenerateHarassWithChopper;
						_thingsHappens = true;
					};


					//Attack chopper reinforcement 25%
					if (missionNamespace getVariable ["enableArmedAicraft", false] && (count _thisAvailableOpforArmedChopperVehicle != 0 &&  random 100 < 25)) then 
					{
						[_positionToAttack] call generateChopperHarass;
						_thingsHappens = true;
					};

					//Chopper reinforcement 33%
					diag_log format ["Harass start on position %1", _positionToAttack];
					if (random 100 < 33) then 
					{
						[_positionToAttack] call doGenerateHarassWithChopperOrPlane;
						_thingsHappens = true;
					};

					//Alert players 25%
					if (random 100>75 && _thingsHappens) then 
					{
						[[_positionToAttack], {params ["_positionToAttack"]; ["STR_RPG_HC_NAME", "STR_RPG_HC_ENEMY_AIR_REINFORCEMENT", mapGridPosition (_positionToAttack)] call doDialog}] remoteExec ["spawn", 0]; 
					};
				};

				if (!_thingsHappens) exitWith {_thingsHappens = false;};

				//Tag harass 
				isHarassCurrentlyActive = true;
				missionNameSpace setVariable ["numberOfHarassAvailable", _harassAvailable-1, true]; //Reduce harass counter

				//Wait according to mission settings
				switch (missionNamespace getVariable ["opforReinforcement", 1])  do
				{
					//Few
					case 0:
					{
						sleep (1800+round (random 600));
					};
					//Normal
					case 1:
					{
						sleep (1200+round (random 600));
					};
					//Often
					case 2:
					{
						sleep (600+round (random 600));
					};
					default
					{
						//Bug ?
					};
				};
				isHarassCurrentlyActive = false;
			};
		};
	};
};