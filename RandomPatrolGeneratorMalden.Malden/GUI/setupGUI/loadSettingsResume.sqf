//Load profile variables
//Broadcast variable
//Define global faction variable 
missionNamespace setVariable ["warEra", profileNamespace getVariable ["RPG_warEra", 3], true]; // GUI generation mission boolean flag
missionNamespace setVariable ["bluforFaction", profileNamespace getVariable ["RPG_bluforFaction", "BLU_F"], true]; //Default faction 14 -> OTAN 2035
missionNamespace setVariable ["opforFaction", profileNamespace getVariable ["RPG_opforFaction", "OPF_G_F"], true]; //Default faction 3 -> Syndikat
missionNamespace setVariable ["independentFaction", profileNamespace getVariable ["RPG_independentFaction", "IND_F"], true]; //Default faction 3 -> Syndikat
missionNamespace setVariable ["civilianFaction", profileNamespace getVariable ["RPG_civilianFaction", "21"], true]; //Default faction 3 -> Syndikat


//Missions vehicle settings
missionNamespace setVariable ["enableArmedAicraft", profileNamespace getVariable ["RPG_enableArmedAicraft", false], true]; //Default armed aircraft are disabled
missionNamespace setVariable ["enableArmoredVehicle", profileNamespace getVariable ["RPG_enableArmoredVehicle", false], true]; //Default armored vehicle are disabled


//Mission configuration
missionNamespace setVariable ["enableCampaignMode", profileNamespace getVariable ["RPG_enableCampaignMode", false], true]; //Default armored vehicle are disabled
missionNamespace setVariable ["missionLength", profileNamespace getVariable ["RPG_missionLength", 2], true]; //Default armored vehicle are disabled
missionNamespace setVariable ["missionDifficultyParam", profileNamespace getVariable ["RPG_missionDifficultyParam", 1], true]; //Default armored vehicle are disabled
missionNamespace setVariable ["ironMan", profileNamespace getVariable ["RPG_ironMan", false], true]; //Default disable ironman mode
missionNamespace setVariable ["startIntel", profileNamespace getVariable ["RPG_startIntel", 1], true]; //Default disable ironman mode
missionNamespace setVariable ["missionIASkill", profileNamespace getVariable ["RPG_missionIASkill", 1], true]; //Default disable ironman mode
missionNamespace setVariable ["missionRespawnParam", profileNamespace getVariable ["RPG_missionRespawnParam", 99999999999999], true]; //Default disable ironman mode


//Mission objectives
missionNamespace setVariable ["avalaibleTypeOfObj", profileNamespace getVariable ["RPG_avalaibleTypeOfObj", []], true]; //Default disable ironman mode