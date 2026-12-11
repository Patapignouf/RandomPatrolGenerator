// Define global faction variables (default values)
// profileNamespace setVariable ["RPG_warEra", 3];
// profileNamespace setVariable ["RPG_bluforFaction", "BLU_F"]; // OTAN 2035
// profileNamespace setVariable ["RPG_opforFaction", "OPF_G_F"]; // Syndikat
// profileNamespace setVariable ["RPG_independentFaction", "IND_F"];
// profileNamespace setVariable ["RPG_civilianFaction", "21"];

// Mission vehicle settings (default values)
// profileNamespace setVariable ["RPG_enableArmedAicraft", false]; // Armed aircraft disabled
// profileNamespace setVariable ["RPG_enableArmoredVehicle", false]; // Armored vehicles disabled

// Mission configuration (default values)
profileNamespace setVariable ["RPG_enableCampaignMode", false]; // Campaign mode disabled
profileNamespace setVariable ["RPG_missionLength", 1];
missionDifficultyParam_loaded = 1; // Note : gardez cette valeur par défaut ou utilisez setVariable si vous souhaitez l'enregistrer dans le profil
profileNamespace setVariable ["RPG_missionDifficultyParam", 1];
// profileNamespace setVariable ["RPG_ironMan", false]; // Ironman mode disabled
profileNamespace setVariable ["RPG_startIntel", 1];
profileNamespace setVariable ["RPG_missionIASkill", 1];
// profileNamespace setVariable ["RPG_missionRespawnParam", 99999999999999];

// Mission objectives (default values)
profileNamespace setVariable ["RPG_avalaibleTypeOfObj", []];

//Save advanced settings when first setup UI is OK
{
	_paramsList = _x#0;
	_paramsName = _x#1;
	_paramsDefaultValue = _x#2;
	_paramsSettingName = _x#3;

	//Set default value
	profileNamespace setVariable [_paramsSettingName, _paramsDefaultValue, true];
} foreach baseParamsToManage;

saveProfileNamespace;