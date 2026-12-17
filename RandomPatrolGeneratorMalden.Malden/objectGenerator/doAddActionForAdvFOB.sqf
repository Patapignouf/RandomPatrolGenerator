params ["_deployableFOBItem", "_deployableFOBMounted"];

[
	_deployableFOBItem, 
	"Deploy advanced FOB", 
	"\a3\ui_f_oldman\data\IGUI\Cfg\holdactions\repair_ca.paa", 
	"\a3\ui_f_oldman\data\IGUI\Cfg\holdactions\repair_ca.paa", 
	"true",
	"true", 
	{
		// Action start code
	}, 
	{
		// Action on going code
	},  
	{
		// Action successfull code
		params ["_object","_caller","_ID","_param"];
		_avalaibleOutpost = _param select 0;

		//[TODO] Check distance from blufor spawn
		if (_caller distance initBlueforLocation > 100) then 
		{
			//Spawn advanced FOB
			[[_object, _avalaibleOutpost], {
				params ["_object", "_avalaibleOutpost"];
				[_object, _avalaibleOutpost] call doSpawnAdvancedFOB;
			}] remoteExec ["spawn", 2];
			
		} else {
			hint "Too close from base";
		};
	}, 
	{
		// Action failed code
	}, 
	[_deployableFOBMounted],  
	10,
	3, 
	true,
	false
] remoteExec ["BIS_fnc_holdActionAdd", 0, true];