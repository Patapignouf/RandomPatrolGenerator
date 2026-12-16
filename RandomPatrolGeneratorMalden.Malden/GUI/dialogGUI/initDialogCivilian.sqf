disableSerialization;
#include "..\..\database\objectLibrary.sqf"

params ["_civ"];

createDialog "DialogCivilian";
private _display = findDisplay 10000;
if (isNull _display) exitWith {};

// The civilian is stored on the display (no more global "thisCivilian")
_display setVariable ["civ", _civ];

// ------------------------------------------------------------
// Helper functions (stored in uiNamespace so event handlers can use them)
// ------------------------------------------------------------

// Random refusal answer (displayed by doDialog)
uiNamespace setVariable ["civDlg_refuse", {
    private _key = selectRandom [
        "STR_RPG_INTEL_CIV_REFUSE_0",
        "STR_RPG_INTEL_CIV_REFUSE_1",
        "STR_RPG_INTEL_CIV_REFUSE_2",
        "STR_RPG_INTEL_CIV_REFUSE_3"
    ];
    ["STR_RPG_CIVILIAN_NAME", _key] spawn doDialog;
}];

// Lock a civilian variable for _time seconds
uiNamespace setVariable ["civDlg_cooldown", {
    params ["_civ", "_var", "_time"];
    _civ setVariable [_var, true, true];
    [_civ, _var, _time] spawn {
        params ["_civ", "_var", "_time"];
        sleep _time;
        _civ setVariable [_var, false, true];
    };
}];

// ------------------------------------------------------------
// Title
// ------------------------------------------------------------
(_display displayCtrl 10100) ctrlSetText format ["You are talking to %1", name _civ];

// ------------------------------------------------------------
// Button: ask for a task
// ------------------------------------------------------------
(_display displayCtrl 10201) ctrlAddEventHandler ["ButtonClick", {
    params ["_ctrl"];
    private _display = ctrlParent _ctrl;
    private _civ = _display getVariable "civ";
    private _refuse = uiNamespace getVariable "civDlg_refuse";

    if (_civ getVariable ["hasAlreadyGiveTask", false]) exitWith { [] call _refuse };

    // Wait 5 minutes before this civilian can be asked again
    [_civ, "hasAlreadyGiveTask", 300] call (uiNamespace getVariable "civDlg_cooldown");

    // Can this civilian give intel? (limits how often civilians help)
    if ((missionNamespace getVariable ["TAG_fnc_civsAsked", 0]) >= 1) exitWith {
        if ((missionNamespace getVariable ["EnableConquestMode", 1] != 1) || (missionNamespace getVariable ["addAmbientOpforLoc", 1] != 1)) then {
            // Reveal objective to the player
            private _mainPlayerSide = blufor;
            if ({isPlayer _x && side _x == independent} count allUnits != 0) then { _mainPlayerSide = independent };
            [player, [], _mainPlayerSide] execVM 'engine\objectiveManagement\revealObjective.sqf';
        } else {
            if (count (missionNamespace getVariable ["missionUncompletedObjectives", []]) == 0) then {
                [[player], {
                    params ["_unit"];
                    [] call doGenerateObjectiveOnConquest;
                    private _mainPlayerSide = blufor;
                    if ({isPlayer _x && side _x == independent} count allUnits != 0) then { _mainPlayerSide = independent };
                    [_unit, [], _mainPlayerSide] execVM 'engine\objectiveManagement\revealObjective.sqf';
                }] remoteExec ["spawn", 2];
            };
        };
        missionNamespace setVariable ["TAG_fnc_civsAsked", round random 1, true];
    };

    [] call _refuse;

    // Counter to prevent civilians from giving too much intel
    missionNamespace setVariable ["TAG_fnc_civsAsked", (missionNamespace getVariable ["TAG_fnc_civsAsked", 0]) + 1, true];
}];

// ------------------------------------------------------------
// Button: ask for intel
// ------------------------------------------------------------
(_display displayCtrl 10202) ctrlAddEventHandler ["ButtonClick", {
    params ["_ctrl"];
    private _display = ctrlParent _ctrl;
    private _civ = _display getVariable "civ";
    private _refuse = uiNamespace getVariable "civDlg_refuse";

    if (_civ getVariable ["hasAlreadyGiveTask", false]) exitWith { [] call _refuse };
    [_civ, "hasAlreadyGiveTask", 300] call (uiNamespace getVariable "civDlg_cooldown");

    if ((missionNamespace getVariable ["TAG_fnc_civsAsked", 0]) >= 1) exitWith {
        // Reveal minor intel to the caller
        [player, "civilianAsking"] execVM 'engine\objectiveManagement\revealMinorIntel.sqf';
        [1, "RPG_ranking_intel_collect"] call doUpdateRank;
        missionNamespace setVariable ["TAG_fnc_civsAsked", round random 1, true];
    };

    [] call _refuse;
    missionNamespace setVariable ["TAG_fnc_civsAsked", (missionNamespace getVariable ["TAG_fnc_civsAsked", 0]) + 1, true];
}];

// ------------------------------------------------------------
// Button: ask civilian to join the team
// ------------------------------------------------------------
(_display displayCtrl 10203) ctrlAddEventHandler ["ButtonClick", {
    params ["_ctrl"];
    private _display = ctrlParent _ctrl;
    private _civ = _display getVariable "civ";
    private _refuse = uiNamespace getVariable "civDlg_refuse";

    if (_civ getVariable ["hasAlreadyAnswerJoinTeam", false]) exitWith { [] call _refuse };

    // Wait 20 minutes before asking again
    [_civ, "hasAlreadyAnswerJoinTeam", 1200] call (uiNamespace getVariable "civDlg_cooldown");

    private _hasToJoin = switch (missionNamespace getVariable ["CivJoinableFaction", 0]) do {
        case 1: { side player == independent };
        case 2: { side player == blufor };
        case 3: { true };
        default { false };
    };

    // 50% chance to accept
    if !(_hasToJoin && {random 1 < 0.5}) exitWith { [] call _refuse };

    cutText ["Ok let's go !", "PLAIN", 0.5];

    [_civ] remoteExec ["removeAllActions", 0, true];
    _civ removeAllMPEventHandlers "mpkilled";
    _civ switchMove "";

    // Civilian joins the player squad
    private _tempGroup = createGroup (side player); // Specific line to debug units which don't change side
    [_civ] joinSilent _tempGroup;
    [_civ] joinSilent (group player);
    _civ doFollow player;

    // Loadout: player's weapon + vest + ammo
    private _civLoadout = getUnitLoadout _civ;
    private _weaponArray = ["", "", "", "", [], [], ""];
    _weaponArray set [0, ((getUnitLoadout player) select 0) select 0];
    _civLoadout set [0, _weaponArray];
    _civLoadout set [4, ["V_BandollierB_rgr", []]];
    _civ setUnitLoadout _civLoadout;

    for "_i" from 0 to 3 do { _civ addItem (currentMagazine player) };
    reload _civ;

    (ctrlParent _ctrl) closeDisplay 1;
}];

// ------------------------------------------------------------
// Button: close
// ------------------------------------------------------------
(_display displayCtrl 10200) ctrlAddEventHandler ["ButtonClick", {
    (ctrlParent (_this select 0)) closeDisplay 1;
}];

// ------------------------------------------------------------
// Disable the space bar inside the dialog
// ------------------------------------------------------------
_display displayAddEventHandler ["KeyDown", {
    params ["_display", "_dik"];
    _dik == 57   // true = key consumed (space ignored)
}];
