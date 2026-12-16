doGenerateCivilianDialog = {
	params ["_thisCivilian"];

	_thisCivilian linkItem "ItemRadio"; // So they can "talk" if they're editor-placed civilian units

	// Format action title with the talk icon
	private _actionTitle = format [
		"<img image='\a3\missions_f_oldman\data\img\holdactions\holdAction_talk_ca.paa' size='1.5'/> %1",
		localize "STR_RPG_MISC_TALKTOCIV"
	];

	// Add instant action to ask civilian for intel
	_ID = _thisCivilian addAction [
		_actionTitle,
		{
			params ["_target", "_caller", "_actionId", "_arguments"];

			// Open civilian dialog GUI
			[[_target], "GUI\dialogGUI\initDialogCivilian.sqf"] remoteExec ["BIS_fnc_execVM", _caller];
		},
		[_thisCivilian],
		1.5, // Priority
		true, // Show window on screen
		true, // Hide on use
		"", // Shortcut
		"(_this distance _target < 3) && (_this getVariable ['canTalkToCiv', true])", // Condition for action to be shown
		3 // Radius
	];

	_thisCivilian setVariable ["TAG_fnc_revealActionID", _ID]; // Can be used to remove this talk action later
};