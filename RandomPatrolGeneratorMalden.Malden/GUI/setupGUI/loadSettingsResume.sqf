//Define global faction variable 
warEra = profileNamespace getVariable ["RPG_warEra", 3]; // GUI generation mission boolean flag
bluforFaction = profileNamespace getVariable ["RPG_bluforFaction", "BLU_F"]; //Default faction 14 -> OTAN 2035
opforFaction = profileNamespace getVariable ["RPG_opforFaction", "OPF_G_F"]; //Default faction 3 -> Syndikat
independentFaction = profileNamespace getVariable ["RPG_independentFaction", "IND_F"]; //Default faction 3 -> Syndikat
civilianFaction = profileNamespace getVariable ["RPG_civilianFaction", "21"]; //Default faction 3 -> Syndikat


//Missions vehicle settings
enableArmedAicraft = profileNamespace getVariable ["RPG_enableArmedAicraft", false]; //Default armed aircraft are disabled
enableArmoredVehicle = profileNamespace getVariable ["RPG_enableArmoredVehicle", false]; //Default armored vehicle are disabled

//Mission configuration
enableCampaignMode = profileNamespace getVariable ["RPG_enableCampaignMode", false]; //Default armored vehicle are disabled
missionLength = profileNamespace getVariable ["RPG_missionLength", 2]; //Default armored vehicle are disabled
missionDifficultyParam = profileNamespace getVariable ["RPG_missionDifficultyParam", 1]; //Default armored vehicle are disabled
ironMan = profileNamespace getVariable ["RPG_ironMan", false]; //Default disable ironman mode
startIntel = profileNamespace getVariable ["RPG_startIntel", 1]; //Default disable ironman mode
missionIASkill = profileNamespace getVariable ["RPG_missionIASkill", 1]; //Default disable ironman mode
missionRespawnParam = profileNamespace getVariable ["RPG_missionRespawnParam", 99999999999999]; //Default disable ironman mode

//Mission objectives
avalaibleTypeOfObj = profileNamespace getVariable ["RPG_avalaibleTypeOfObj", []]; //Default disable ironman mode
