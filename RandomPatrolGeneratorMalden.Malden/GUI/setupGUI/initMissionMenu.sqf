disableSerialization;
#include "loadSettings.sqf"
#include "..\..\database\missionParameters.sqf"


//Create GUI
createDialog "DialogSetupParams";

//Specify all GUI items
//Define a comboBox foreach faction
private _mainDisplay = (findDisplay 6000);
private _comboBoxBlufor = _mainDisplay displayCtrl 6100;
private _comboBoxOpfor = _mainDisplay displayCtrl 6101;
private _comboBoxIndependent = _mainDisplay displayCtrl 6102;
private _comboBoxCivilian = _mainDisplay displayCtrl 6103;
private _comboBoxWarEra = _mainDisplay displayCtrl 6104;
private _comboBoxEnableArmedAicraft = _mainDisplay displayCtrl 6105;
private _comboBoxEnableArmoredVehicle = _mainDisplay displayCtrl 6106;
private _comboBoxEnableCampaignMode = _mainDisplay displayCtrl 6107;
private _comboBoxMissionLength = _mainDisplay displayCtrl 6108;
private _comboBoxMissionDifficulty = _mainDisplay displayCtrl 6109;
private _comboBoxIronman = _mainDisplay displayCtrl 6110;
private _comboBoxStartIntel = _mainDisplay displayCtrl 6112;
private _comboBoxIASkill = _mainDisplay displayCtrl 6113;
private _comboBoxRespawnParam = _mainDisplay displayCtrl 6114;
private _btnNextRespawnParam = _mainDisplay displayCtrl 6200;
private _btnGameSetup = _mainDisplay displayCtrl 6201;
private _btnOpforSetup = _mainDisplay displayCtrl 6202;
private _btnMissionSetup = _mainDisplay displayCtrl 6203;
private _btnPresetsSetup = _mainDisplay displayCtrl 6204;


normalClose = false;

//Specify all GUI content 
//Populate faction comboBox

//Give focus to next button
ctrlSetFocus _btnNextRespawnParam;

//Setup Blufor and independent Factions
{
	_currentComboBox = _x;

	//Add random faction
	_currentComboBox lbAdd format ["%1", "RANDOM"];
	_currentComboBox lbSetData [0, format ["%1", "RANDOM"]];

	//Add rest of the factions
	{
		if (_x#3) then 
		{
			_currentComboBox lbAdd format ["%1", _x select 2];
			_currentComboBox lbSetData [(lbSize _currentComboBox)-1, format ["%1",_x select 1]];
		};
	} foreach factionInfos;
} foreach [_comboBoxBlufor, _comboBoxIndependent];

//Setup Opfor Factions
_currentComboBox = _comboBoxOpfor;

//Add random faction
_currentComboBox lbAdd format ["%1", "RANDOM"];
_currentComboBox lbSetData [0, format ["%1", "RANDOM"]];
{
	//add opfor factions
	if (_x#4) then 
	{
		_currentComboBox lbAdd format ["%1", _x select 2];
		_currentComboBox lbSetData [(lbSize _currentComboBox)-1, format ["%1",_x select 1]];
	};
} foreach factionInfos;

//Setup Civilian Factions
_currentComboBox = _comboBoxCivilian;
{
	if (_x#5) then 
	{
		_currentComboBox lbAdd format ["%1", _x select 2];
		_currentComboBox lbSetData [(lbSize _currentComboBox)-1, format ["%1",_x select 1]];
	};
} foreach factionInfos;

//War Era
_currentComboBox = _comboBoxWarEra;
{
	_currentComboBox lbAdd format ["%1", _x select 1];
	_currentComboBox lbSetData [(lbSize _currentComboBox)-1, format ["%1",_x select 0]];
} foreach warEraSelection;

//Populate Missions vehicle settings
{
	_currentComboBox = _x;
	{
		_currentComboBox lbAdd format ["%1", _x];
		_currentComboBox lbSetData [(lbSize _currentComboBox)-1, format ["%1",_x]];
	} foreach booleanSelection;
} foreach [_comboBoxEnableArmedAicraft, _comboBoxEnableArmoredVehicle, _comboBoxIronman];

//Populate mission configuration
//Campaign
_currentComboBox = _comboBoxEnableCampaignMode;
{
	_currentComboBox lbAdd format ["%1", _x];
	_currentComboBox lbSetData [(lbSize _currentComboBox)-1, format ["%1",_x]];
} foreach booleanSelection;

//Mission length
_currentComboBox = _comboBoxMissionLength;
{
	_currentComboBox lbAdd format ["%1", _x select 1];
	_currentComboBox lbSetData [(lbSize _currentComboBox)-1, format ["%1",_x select 0]];
} foreach missionLengthSelection;

//Mission difficulty
_currentComboBox = _comboBoxMissionDifficulty;
{
	_currentComboBox lbAdd format ["%1", _x select 1];
	_currentComboBox lbSetData [(lbSize _currentComboBox)-1, format ["%1",_x select 0]];
} foreach missionDifficultySelection;

//Mission start intel
_currentComboBox = _comboBoxStartIntel;
{
	_currentComboBox lbAdd format ["%1", _x select 1];
	_currentComboBox lbSetData [(lbSize _currentComboBox)-1, format ["%1",_x select 0]];
} foreach missionStartIntelSelection;

//Mission IA Skill
_currentComboBox = _comboBoxIASkill;
{
	_currentComboBox lbAdd format ["%1", _x select 1];
	_currentComboBox lbSetData [(lbSize _currentComboBox)-1, format ["%1",_x select 0]];
} foreach missionIASkill;


_currentComboBox = _comboBoxRespawnParam;
{
	_currentComboBox lbAdd format ["%1", _x select 1];
	_currentComboBox lbSetData [(lbSize _currentComboBox)-1, format ["%1",_x select 0]];
} foreach missionRespawnParamSettings;


//Default faction
//Manage random
if (bluforFaction_loaded == "RANDOM") then 
{
	_comboBoxBlufor lbSetCurSel 0;
} else 
{
	_comboBoxBlufor lbSetCurSel (factionInfos select {_x#3} apply {_x select 1} find (bluforFaction_loaded))+1; //Manage first random choice
};

//Manage random
if (opforFaction_loaded == "RANDOM") then 
{
	_comboBoxOpfor lbSetCurSel 0;
} else 
{
	_comboBoxOpfor lbSetCurSel (factionInfos select {_x#4} apply {_x select 1} find (opforFaction_loaded))+1; //Manage first random choice
};

//Manage random
if (independentFaction_loaded == "RANDOM") then 
{
	_comboBoxIndependent lbSetCurSel 0;
} else 
{
	_comboBoxIndependent lbSetCurSel (factionInfos select {_x#3} apply {_x select 1} find (independentFaction_loaded))+1; //Manage first random choice
};
_comboBoxCivilian lbSetCurSel (factionInfos select {_x#5} apply {_x select 1} find (civilianFaction_loaded));
_comboBoxWarEra lbSetCurSel (warEraSelection apply {_x select 0} find (warEra_loaded));

//Default values
_comboBoxEnableArmedAicraft lbSetCurSel (booleanSelection find enableArmedAicraft_loaded); //Disable
_comboBoxEnableArmoredVehicle lbSetCurSel (booleanSelection find enableArmoredVehicle_loaded); //Disable
_comboBoxIronman lbSetCurSel (booleanSelection find ironMan_loaded); 

//Default values 
_comboBoxEnableCampaignMode lbSetCurSel (booleanSelection find enableCampaignMode_loaded); //Syndikat
_comboBoxMissionLength lbSetCurSel (missionLengthSelection apply {_x select 0} find (missionLength_loaded)); //Syndikat
_comboBoxMissionDifficulty lbSetCurSel (missionDifficultySelection apply {_x select 0} find (missionDifficultyParam_loaded)); //Syndikat
_comboBoxStartIntel lbSetCurSel (missionStartIntelSelection apply {_x select 0} find (startIntel_loaded)); //Blufor must take intel
_comboBoxIASkill lbSetCurSel (missionIASkill apply {_x select 0} find (missionIASkill_loaded)); //IA Skill default value : Balanced
_comboBoxRespawnParam lbSetCurSel (missionRespawnParamSettings apply {_x select 0} find (missionRespawnParam_loaded)); //IA Skill default value : Balanced


//Button to go on the next setup
_btnGameSetup ctrlAddEventHandler [
	"ButtonClick",{
	normalClose = true; 

	//Allow asynchroneous execution
	[] spawn 
	{
		_execParse = [false] execVM 'GUI\setupGUI\startGUIMenu.sqf';
		waitUntil { isNull _execParse};
		_execSave = [] execVM 'GUI\setupGUI\saveSettings.sqf';
		waitUntil { isNull _execSave};
		[[baseGameParamToManage], 'GUI\setupGUI\advancedSetup.sqf'] remoteExec ['BIS_fnc_execVM', player];
	};
}];

_btnOpforSetup ctrlAddEventHandler [
	"ButtonClick",{
	normalClose = true; 

	//Allow asynchroneous execution
	[] spawn 
	{
		_execParse = [false] execVM 'GUI\setupGUI\startGUIMenu.sqf';
		waitUntil { isNull _execParse};
		_execSave = [] execVM 'GUI\setupGUI\saveSettings.sqf';
		waitUntil { isNull _execSave};
		[[baseOpforParamToManage], 'GUI\setupGUI\advancedSetup.sqf'] remoteExec ['BIS_fnc_execVM', player];
	};
}];

_btnMissionSetup ctrlAddEventHandler [
	"ButtonClick",{
	normalClose = true; 

	//Allow asynchroneous execution
	[] spawn 
	{
		_execParse = [false] execVM 'GUI\setupGUI\startGUIMenu.sqf';
		waitUntil { isNull _execParse};
		_execSave = [] execVM 'GUI\setupGUI\saveSettings.sqf';
		waitUntil { isNull _execSave};
		[[baseMissionParamToManage], 'GUI\setupGUI\advancedSetup.sqf'] remoteExec ['BIS_fnc_execVM', player];
	};
}];

_btnPresetsSetup ctrlAddEventHandler [
	"ButtonClick",{
	normalClose = true; 

	presets = [
		["Classic Operation", "CO", "Classic with all the objective from the begining. Complete the objectives to end mission.", "images\ClassicOperationMap.jpeg"],
		["Classic campaign", "CC", "Classic campaign with objective generated one after another, end where there is no more objective to generate.", "images\ClassicCampaignMap.jpeg"],
		["Free campaign", "FC" , "Campaign without objective on start, create task on demand. Look at the 'Ask For Mission' action on map board or tent.", "images\FreeCampaignMap.jpeg"],
		["Conquest campaign", "LB", "Long campaign defined objective on start but every location has been populate with side task. This game mode is very similar to the well-known 'Liberation' mode from ArmA 3, featuring territory conquest, resource collection, and dynamic difficulty that scales based on points of interest.", "images\ConquestMap.jpeg"]
	];

	//Allow asynchroneous execution
	[] spawn 
	{
		_execParse = [false] execVM 'GUI\setupGUI\startGUIMenu.sqf';
		waitUntil { isNull _execParse};
		_execSave = [] execVM 'GUI\setupGUI\saveSettings.sqf';
		waitUntil { isNull _execSave};

		//Display presets 
		//Create display too choose reporter player
		_display = (findDisplay 46) createDisplay "RscDisplayEmpty";

		_backGround = _display ctrlCreate[ "ctrlStaticPicture", -1 ];
		_backGround ctrlSetPosition[ -0.1, -0.1, 1.3, 1.2 ];
		_backGround ctrlSetText "#(argb,8,8,3)color(0.35,0.35,0.35,1)";
		_backGround ctrlCommit 0;

		//Create dropdownlist title on the left side
		_RcsBodyLeftDialog = _display ctrlCreate ["RscStructuredText", 6205];
		_RcsBodyLeftDialog ctrlSetStructuredText  (parseText "");
		_RcsBodyLeftDialog ctrlSetPosition[(0.35 * safezoneW + safezoneX),(0.30 * safezoneH + safezoneY),(0.25 * safezoneW),(0.20* safezoneH)];
		_RcsBodyLeftDialog ctrlSetTextColor [1, 1, 1, 1];
		//_RcsBodyLeftDialog ctrlSetBackgroundColor [0,0,0,0.8];
		_RcsBodyLeftDialog ctrlCommit 0;

		_ctrlPic = _display ctrlCreate ["RscPicture", 6206];
		_ctrlPic ctrlSetPosition[(0.35 * safezoneW + safezoneX),(0.40 * safezoneH + safezoneY),(0.25 * safezoneW),(0.30* safezoneH)];
		_ctrlPic ctrlCommit 0;

		_RcsTitleDialog = _display ctrlCreate ["RscStructuredText", -1];
		_RcsTitleDialog ctrlSetStructuredText parseText "<t size='0.5'>&#160;</t><br/><t size='1' align='center'>Presets&#160;&#160;</t>";
		_RcsTitleDialog ctrlSetPosition [ -0.1, -0.1, 1.3, 0.07 ];
		_RcsTitleDialog ctrlSetBackgroundColor [0.8,0.5,0,1];
		_RcsTitleDialog ctrlSetTextColor [1, 1, 1, 1];
		_RcsTitleDialog ctrlCommit 0;

		_dropdown = _display ctrlCreate ["RscCombo", 100];
		_dropdown ctrlSetPosition [0, 0, 1, 0.04];
		_dropdown ctrlCommit 0;

		choosenPreset = "";

		{
			_item = _dropdown lbAdd format ["%1", _x#0];
			_dropdown lbSetData [_item, _x#1];
		} forEach presets;

		_dropdown ctrlAddEventHandler ["LBSelChanged",
		{
			params ["_control", "_selectedIndex"];
			if (_control lbData (lbCurSel _control) != "") then 
			{
				//Select specific player
				choosenPreset = (_control lbData (lbCurSel _control));

				//Update description
				private _RcsBodyLeftDescription = (ctrlParent _control) displayCtrl 6205;
				_RcsBodyLeftDescription ctrlSetStructuredText  (parseText ((presets select {_x#1 == choosenPreset})#0#2));

				//Update picture
				private _ctrlPic = (ctrlParent _control) displayCtrl 6206;
				_ctrlPic ctrlSetText  (((presets select {_x#1 == choosenPreset})#0#3));
			}
		}];

		//Button to go on the next setup
		_ButtonRight = _display ctrlCreate ["RscButton", -1];
		_ButtonRight ctrlSetPosition [(0.55 * safezoneW + safezoneX),(0.75 * safezoneH + safezoneY),(0.09 * safezoneW),(0.025* safezoneH)];
		_ButtonRight ctrlSetBackgroundColor [0,0,0,0.7];
		_ButtonRight ctrlCommit 0;
		ctrlSetFocus _ButtonRight;
		_ButtonRight ctrlEnable true;
		_ButtonRight ctrlSetText "Next";
		_ButtonRight ctrlAddEventHandler ["ButtonClick",{
				params ["_ctrl"];

				if (choosenPreset == "") then 
				{
					systemChat str format ["You have to choose at least one preset to load"];
				} else 
				{
					systemChat str format ["Preset %1 loaded", (presets select {_x#1 == choosenPreset})#0#0];

					[choosenPreset] spawn 
					{
						params ["_choosenPreset"];

						_execReset = [] execVM 'GUI\setupGUI\resetSettings.sqf';
						waitUntil { isNull _execReset};

						//Do process
						switch (_choosenPreset) do
						{
							case "CO":
							{	
								//Standard settings 
								profileNamespace setVariable ["RPG_enableCampaignMode", false];
								profileNamespace setVariable ["RPG_missionLength", 1];
								profileNamespace setVariable ["RPG_startIntel", 1];

								//Advanced settings
								profileNamespace setVariable ["enableCivilianOnCity", 1];
								profileNamespace setVariable ["addAmbientOpforLoc", 0];
								profileNamespace setVariable ["ambientOpforNumberOfGroups", 1]; //-1 for auto scale
								profileNamespace setVariable ["EnableConquestMode", 0];
								profileNamespace setVariable ["maxObjectivesGeneratedSetting", 1];
								profileNamespace setVariable ["missionAreaSize", 1]; //2 for huge
								profileNamespace setVariable ["campaignExtended", 0];
								profileNamespace setVariable ["enableCivilianCityLocationMarker", 1];
							};
							case "CC":
							{
								//Standard settings 
								profileNamespace setVariable ["RPG_enableCampaignMode", true];
								profileNamespace setVariable ["RPG_missionLength", 1];
								profileNamespace setVariable ["RPG_startIntel", 1];

								//Advanced settings
								profileNamespace setVariable ["enableCivilianOnCity", 1];
								profileNamespace setVariable ["addAmbientOpforLoc", 0];
								profileNamespace setVariable ["ambientOpforNumberOfGroups", 1]; //-1 for auto scale
								profileNamespace setVariable ["EnableConquestMode", 0];
								profileNamespace setVariable ["maxObjectivesGeneratedSetting", 5];
								profileNamespace setVariable ["missionAreaSize", 2]; //2 for huge
								profileNamespace setVariable ["campaignExtended", 0];
								profileNamespace setVariable ["enableCivilianCityLocationMarker", 1];
							};
							case "FC":
							{
								//Standard settings 
								profileNamespace setVariable ["RPG_enableCampaignMode", true];
								profileNamespace setVariable ["RPG_missionLength", 1];
								profileNamespace setVariable ["RPG_startIntel", 1];

								//Advanced settings
								profileNamespace setVariable ["enableCivilianOnCity", 1];
								profileNamespace setVariable ["addAmbientOpforLoc", 1];
								profileNamespace setVariable ["ambientOpforNumberOfGroups", 2]; //-1 for auto scale
								profileNamespace setVariable ["EnableConquestMode", 0];
								profileNamespace setVariable ["maxObjectivesGeneratedSetting", 10];
								profileNamespace setVariable ["missionAreaSize", 2]; //2 for huge
								profileNamespace setVariable ["campaignExtended", 1];
								profileNamespace setVariable ["enableCivilianCityLocationMarker", 0];
							};
							case "LB":
							{
								//Standard settings 
								profileNamespace setVariable ["RPG_enableCampaignMode", true];
								profileNamespace setVariable ["RPG_missionLength", 1];
								profileNamespace setVariable ["RPG_startIntel", 1];

								//Advanced settings
								profileNamespace setVariable ["enableCivilianOnCity", 1];
								profileNamespace setVariable ["addAmbientOpforLoc", 1];
								profileNamespace setVariable ["ambientOpforNumberOfGroups", -1]; //-1 for auto scale
								profileNamespace setVariable ["EnableConquestMode", 1];
								profileNamespace setVariable ["maxObjectivesGeneratedSetting", 10];
								profileNamespace setVariable ["missionAreaSize", 2]; //2 for huge
								profileNamespace setVariable ["campaignExtended", 1];
								profileNamespace setVariable ["enableCivilianCityLocationMarker", 0];
							};
							default
							{
								//Do nothing
							};
						}; 

						//Open classic setup
						[[], 'GUI\setupGUI\initMissionMenu.sqf'] remoteExec ['BIS_fnc_execVM', player];
					};

					//Close current display
					(ctrlParent _ctrl) closeDisplay 1;
				};
			}];	

		//Button to go on the next setup
		_ButtonLeft = _display ctrlCreate ["RscButton", -1];
		_ButtonLeft ctrlSetPosition [(0.40 * safezoneW + safezoneX),(0.75 * safezoneH + safezoneY),(0.09 * safezoneW),(0.025* safezoneH)];
		_ButtonLeft ctrlSetBackgroundColor [0,0,0,0.7];
		_ButtonLeft ctrlCommit 0;
		ctrlSetFocus _ButtonLeft;
		_ButtonLeft ctrlEnable true;
		_ButtonLeft ctrlSetText "Previous";
		_ButtonLeft ctrlAddEventHandler ["ButtonClick",{
				params ["_ctrl"];

				//Close current display
				(ctrlParent _ctrl) closeDisplay 1;

				//Open classic setup
				[[], 'GUI\setupGUI\initMissionMenu.sqf'] remoteExec ['BIS_fnc_execVM', player];
			}];	
	};
}];



//Disable space button in dialog
waituntil {(IsNull (findDisplay 6000))};

//If the control is closed by bug, set normal respawn
if (!normalClose) then 
{
	uiSleep 2;
	[[], 'GUI\setupGUI\initMissionMenu.sqf'] remoteExec ['BIS_fnc_execVM', player];
};