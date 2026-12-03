#include "..\classConstant.sqf"

//Add specific DSF factions
factionID = factionID+1;

// if (isClass (configFile >> "CfgWeapons" >> "FP_MPC_Car")) then 
// {
	factionInfos pushBack ["_2035_PataCompany", factionID,"[MOD] PataCompany", true, false, false];
// };


////////////////////////f
//Vehicle management////
////////////////////////
//USA
bluforUnarmedVehicle_2035_PataCompany = [
	"Atlas_B_L_Quadbike_01_F",
	"Atlas_B_L_LSV_01_unarmed_F",
	"Atlas_B_L_Truck_01_covered_F",
	"Aegis_C_Offroad_01_covered_F_Tanoa",
	"Aegis_C_Offroad_01_F_Tanoa",
	"Atlas_B_L_Truck_01_transport_F",
	"Atlas_B_L_Truck_01_ammo_F",
	"Atlas_B_L_Truck_01_Repair_F",
	"B_A_LSV_01_light_F",
	"Atlas_B_L_MRAP_03_F"
];

bluforArmedVehicle_2035_PataCompany = [
	"B_A_LSV_01_armed_F",
	"B_G_Offroad_01_armed_F"
];


bluforStaticWeapon_2035_PataCompany = 
[

];

//Armored vehicle avalaible for blufor : Ex light tank
bluforArmoredVehicle_2035_PataCompany = [
	selectRandom ["Atlas_B_L_AFV_Wheeled_01_cannon_F", "B_APC_Wheeled_01_cannon_v2_F"],
	//selectRandom ["B_W_MBT_01_TUSK_F", "B_A_APC_tracked_03_cannon_v2_wdl_F"],
	selectRandom ["Atlas_B_H_APC_Wheeled_02_hmg_lxWS", "Atlas_B_H_APC_Wheeled_02_unarmed_lxWS"]
];

bluforUnarmedVehicleChopper_2035_PataCompany = [
	selectRandom ["B_A_Heli_light_03_unarmed_F", "B_Heli_Light_01_F", "B_ION_Heli_Light_02_unarmed_lxWS"],
	selectRandom ["Aegis_B_A_Heli_Transport_02_F", "B_Heli_Transport_03_unarmed_F"]
];

bluforArmedChopper_2035_PataCompany = [
	selectRandom ["B_W_Heli_Light_01_dynamicLoadout_F", "Atlas_B_M_Heli_Light_02_dynamicLoadout_F", "B_CTRG_Heli_Transport_01_tropic_F", "B_Heli_Attack_01_dynamicLoadout_F"]
];

//Hatchet H-60 pack - Stable Version mod enable
if (isClass (configFile >> "CfgVehicles" >> "vtx_S70M")) then 
{
	bluforUnarmedVehicleChopper_2035_PataCompany = bluforUnarmedVehicleChopper_2035_PataCompany + [selectRandom [
		"vtx_S70M",
		"vtx_UH60M_MEDEVAC"
	]];

	bluforArmedChopper_2035_PataCompany = bluforArmedChopper_2035_PataCompany + [selectRandom [
		"vtx_UH60M_SLICK",
		"vtx_MH60M",
		"vtx_MH60M_DAP_MLASS",
		"vtx_HH60"
	]];
};


bluforDrone_2035_PataCompany = [
	"Atlas_B_L_UAV_01_F",
	"Atlas_B_L_UAV_07_F"
]; 

bluforBoat_2035_PataCompany = [
	"C_Boat_Civil_01_F",
	"B_A_Boat_Transport_01_F",
	"B_A_SDV_01_F"
];

//FixedWing vehicle avalaible for blufor
bluforFixedWing_2035_PataCompany = [
	"Atlas_B_A_Plane_Transport_01_infantry_F",
	"Atlas_B_A_Plane_Transport_01_vehicle_F",
	selectRandom 
	[
		"Aegis_B_E_Plane_Fighter_04_F",
		"B_T_Plane_CAS_01_dynamicLoadout_F",
		"I_Plane_Fighter_03_dynamicLoadout_F",
		"B_ION_Heli_Light_02_unarmed_lxWS",
		"B_W_VTOL_01_armed_F"
	]
];

//Vehicule able to do HQ features (Loadout management and more)
bluforHQVehicle_2035_PataCompany = [
	"Atlas_B_A_Truck_01_covered_F"
];	


////////////////////////
//Loadout management////
////////////////////////

//USA
loadout_2035_PataCompany = [		
	[c_leader, [["atlas_arifle_famasF1_F","","","",["Atlas_25Rnd_556x45_Famas_red",25],["1Rnd_40mm_HE_lxWS",1],""],[],["hgun_G17_F","","","",["17Rnd_9x21_Mag",17],[],""],["Atlas_U_B_CombatUniform_ffl_vest",[["FirstAidKit",1],["ACE_elasticBandage",10],["ACE_painkillers",1,10],["Atlas_25Rnd_556x45_Famas_Tracer_Green",2,25]]],["V_TacVest_oli",[["17Rnd_9x21_Mag",1,17],["HandGrenade",2,1],["B_IR_Grenade",2,1],["SmokeShell",1,1],["SmokeShellGreen",1,1],["SmokeShellBlue",1,1],["SmokeShellOrange",1,1],["Atlas_25Rnd_556x45_Famas_Tracer_Green",5,25]]],[],"H_HelmetSpecB_green","G_Tactical_Yellow",["Binocular","","","",[],[],""],["ItemMap","ItemGPS","ItemRadio","ItemCompass","ItemWatch",""]],[]],
	[c_rifleman, [["atlas_arifle_famasF1_F","","","",["Atlas_25Rnd_556x45_Famas_red",25],["1Rnd_40mm_HE_lxWS",1],""],[],["hgun_G17_F","","","",["17Rnd_9x21_Mag",17],[],""],["Atlas_U_B_CombatUniform_ffl_vest",[["FirstAidKit",1],["ACE_elasticBandage",10],["ACE_painkillers",1,10],["Atlas_25Rnd_556x45_Famas_Tracer_Green",2,25]]],["V_TacVest_oli",[["17Rnd_9x21_Mag",1,17],["HandGrenade",2,1],["B_IR_Grenade",2,1],["SmokeShell",1,1],["SmokeShellGreen",1,1],["SmokeShellBlue",1,1],["SmokeShellOrange",1,1],["Atlas_25Rnd_556x45_Famas_Tracer_Green",5,25]]],[],"H_HelmetSpecB_green","G_Tactical_Yellow",["Binocular","","","",[],[],""],["ItemMap","ItemGPS","ItemRadio","ItemCompass","ItemWatch",""]],[]],//Default stuff
	//[c_drone, [[["atlas_arifle_famasF1_F","","","",["Atlas_25Rnd_556x45_Famas_red",25],["1Rnd_40mm_HE_lxWS",1],""],[],["hgun_G17_F","","","",["17Rnd_9x21_Mag",17],[],""],["Atlas_U_B_CombatUniform_ffl_vest",[["FirstAidKit",1],["ACE_elasticBandage",10],["ACE_painkillers",1,10],["Atlas_25Rnd_556x45_Famas_Tracer_Green",2,25]]],["V_TacVest_oli",[["17Rnd_9x21_Mag",1,17],["HandGrenade",2,1],["B_IR_Grenade",2,1],["SmokeShell",1,1],["SmokeShellGreen",1,1],["SmokeShellBlue",1,1],["SmokeShellOrange",1,1],["Atlas_25Rnd_556x45_Famas_Tracer_Green",5,25]]],[],"H_HelmetSpecB_green","G_Tactical_Yellow",["Binocular","","","",[],[],""],["ItemMap","ItemGPS","ItemRadio","ItemCompass","ItemWatch",""]],[]]],//Default stuff	
	[c_engineer, [["atlas_arifle_famasF1_F","","","",["Atlas_25Rnd_556x45_Famas_red",25],["1Rnd_40mm_HE_lxWS",1],""],[],["hgun_G17_F","","","",["17Rnd_9x21_Mag",17],[],""],["Atlas_U_B_CombatUniform_ffl_vest",[["FirstAidKit",1],["ACE_elasticBandage",10],["ACE_painkillers",1,10],["Atlas_25Rnd_556x45_Famas_Tracer_Green",2,25]]],["V_TacVest_oli",[["17Rnd_9x21_Mag",1,17],["HandGrenade",2,1],["B_IR_Grenade",2,1],["SmokeShell",1,1],["SmokeShellGreen",1,1],["SmokeShellBlue",1,1],["SmokeShellOrange",1,1],["Atlas_25Rnd_556x45_Famas_Tracer_Green",5,25]]],["B_AssaultPack_khk",[["ACE_DefusalKit",1],["ACE_EntrenchingTool",1],["ACE_Fortify",1],["ACE_wirecutter",1],["ToolKit",1]]],"H_HelmetSpecB_green","G_Tactical_Yellow",["Binocular","","","",[],[],""],["ItemMap","ItemGPS","ItemRadio","ItemCompass","ItemWatch",""]],[]],
	[c_autorifleman, [["LMG_03_khk_F","","","",["200Rnd_556x45_Box_F",200],[],""],[],["hgun_G17_F","","","",["17Rnd_9x21_Mag",17],[],""],["Atlas_U_B_CombatUniform_ffl_vest",[["FirstAidKit",1],["ACE_elasticBandage",10],["ACE_painkillers",1,10]]],["V_TacVest_oli",[["17Rnd_9x21_Mag",1,17],["HandGrenade",2,1],["B_IR_Grenade",2,1],["SmokeShell",1,1],["SmokeShellGreen",1,1],["SmokeShellBlue",1,1],["SmokeShellOrange",1,1],["200Rnd_556x45_Box_Tracer_Red_F",1,200]]],["B_AssaultPack_khk",[["200Rnd_556x45_Box_Tracer_Red_F",4,200]]],"H_HelmetSpecB_green","G_Tactical_Yellow",["Binocular","","","",[],[],""],["ItemMap","ItemGPS","ItemRadio","ItemCompass","ItemWatch",""]],[]],
	[c_medic, [["atlas_arifle_famasF1_F","","","",["Atlas_25Rnd_556x45_Famas_red",25],["1Rnd_40mm_HE_lxWS",1],""],[],["hgun_G17_F","","","",["17Rnd_9x21_Mag",17],[],""],["Atlas_U_B_CombatUniform_ffl_vest",[["FirstAidKit",1],["ACE_elasticBandage",10],["ACE_painkillers",1,10],["Atlas_25Rnd_556x45_Famas_Tracer_Green",2,25]]],["V_TacVest_oli",[["17Rnd_9x21_Mag",1,17],["HandGrenade",2,1],["B_IR_Grenade",2,1],["SmokeShell",1,1],["SmokeShellGreen",1,1],["SmokeShellBlue",1,1],["SmokeShellOrange",1,1],["Atlas_25Rnd_556x45_Famas_Tracer_Green",5,25]]],["B_AssaultPack_khk",[["ACE_bloodIV",5],["ACE_bloodIV_500",5],["ACE_tourniquet",5],["ACE_elasticBandage",40],["ACE_morphine",2],["ACE_epinephrine",5],["ACE_suture",40],["ACE_surgicalKit",1],["ACE_painkillers",1,10]]],"H_HelmetSpecB_green","G_Tactical_Yellow",["Binocular","","","",[],[],""],["ItemMap","ItemGPS","ItemRadio","ItemCompass","ItemWatch",""]],[]], //Taken from Navy (No medic in USMC)
	[c_pilot,"B_Fighter_Pilot_F"],
	[c_at, [["atlas_arifle_famasF1_F","","","",["Atlas_25Rnd_556x45_Famas_red",25],["1Rnd_40mm_HE_lxWS",1],""],["ACE_launch_NLAW_ready_F","","","",["NLAW_F",1],[],""],["hgun_G17_F","","","",["17Rnd_9x21_Mag",17],[],""],["Atlas_U_B_CombatUniform_ffl_vest",[["FirstAidKit",1],["ACE_elasticBandage",10],["ACE_painkillers",1,10],["Atlas_25Rnd_556x45_Famas_Tracer_Green",2,25]]],["V_TacVest_oli",[["17Rnd_9x21_Mag",1,17],["HandGrenade",2,1],["B_IR_Grenade",2,1],["SmokeShell",1,1],["SmokeShellGreen",1,1],["SmokeShellBlue",1,1],["SmokeShellOrange",1,1],["Atlas_25Rnd_556x45_Famas_Tracer_Green",5,25]]],[],"H_HelmetSpecB_green","G_Tactical_Yellow",["Binocular","","","",[],[],""],["ItemMap","ItemGPS","ItemRadio","ItemCompass","ItemWatch",""]],[]],
	[c_marksman, [["Aegis_arifle_SR25_khk_F","","","optic_LRPS",["Aegis_20Rnd_762x51_SMAG",20],[],""],[],["hgun_G17_F","","","",["17Rnd_9x21_Mag",17],[],""],["Atlas_U_B_CombatUniform_ffl_vest",[["FirstAidKit",1],["ACE_elasticBandage",10],["ACE_painkillers",1,10],["Aegis_20Rnd_762x51_Tracer_Yellow_Sand_SMAG",3,20]]],["V_TacVest_oli",[["17Rnd_9x21_Mag",1,17],["HandGrenade",2,1],["B_IR_Grenade",2,1],["SmokeShell",1,1],["SmokeShellGreen",1,1],["SmokeShellBlue",1,1],["SmokeShellOrange",1,1],["Aegis_20Rnd_762x51_Tracer_Yellow_Sand_SMAG",4,20]]],[],"H_HelmetSpecB_green","G_Tactical_Yellow",["Binocular","","","",[],[],""],["ItemMap","ItemGPS","ItemRadio","ItemCompass","ItemWatch",""]],[]],
	[c_sniper, [["Aegis_arifle_SR25_khk_F","","","optic_LRPS",["Aegis_20Rnd_762x51_SMAG",20],[],""],[],["hgun_G17_F","","","",["17Rnd_9x21_Mag",17],[],""],["Atlas_U_B_CombatUniform_ffl_vest",[["FirstAidKit",1],["ACE_elasticBandage",10],["ACE_painkillers",1,10],["Aegis_20Rnd_762x51_Tracer_Yellow_Sand_SMAG",3,20]]],["V_TacVest_oli",[["17Rnd_9x21_Mag",1,17],["HandGrenade",2,1],["B_IR_Grenade",2,1],["SmokeShell",1,1],["SmokeShellGreen",1,1],["SmokeShellBlue",1,1],["SmokeShellOrange",1,1],["Aegis_20Rnd_762x51_Tracer_Yellow_Sand_SMAG",4,20]]],[],"H_HelmetSpecB_green","G_Tactical_Yellow",["Binocular","","","",[],[],""],["ItemMap","ItemGPS","ItemRadio","ItemCompass","ItemWatch",""]],[]],
	["Diver", [[],[],[],["U_B_Wetsuit",[]],["V_RebreatherB",[]],[],"","G_B_Diving",["Camera_lxWS","","","",[],[],""],["ItemMap","ItemMotionSensor_lxWS","TFAR_rf7800str","ItemCompass","TFAR_microdagr",""]],[]],
	[c_grenadier, [["atlas_arifle_famasF1_F","","","",["Atlas_25Rnd_556x45_Famas_red",25],["1Rnd_40mm_HE_lxWS",1],""],[],["hgun_G17_F","","","",["17Rnd_9x21_Mag",17],[],""],["Atlas_U_B_CombatUniform_ffl_vest",[["FirstAidKit",1],["ACE_elasticBandage",10],["ACE_painkillers",1,10],["Atlas_25Rnd_556x45_Famas_Tracer_Green",2,25]]],["V_TacVest_oli",[["17Rnd_9x21_Mag",1,17],["HandGrenade",2,1],["B_IR_Grenade",2,1],["SmokeShell",1,1],["SmokeShellGreen",1,1],["SmokeShellBlue",1,1],["SmokeShellOrange",1,1],["Atlas_25Rnd_556x45_Famas_Tracer_Green",5,25]]],[],"H_HelmetSpecB_green","G_Tactical_Yellow",["Binocular","","","",[],[],""],["ItemMap","ItemGPS","ItemRadio","ItemCompass","ItemWatch",""]],[]]




];
////////////////////////
///Weapon management////
////////////////////////
//USA
rifleList_2035_PataCompany = [	
	"atlas_arifle_famasF1_F",
	"atlas_arifle_famasF1_Grip_F",
	"atlas_arifle_famasG4_Grip_F",
	"hgun_G17_F"
];	



//Grenade launcher or weapon with grenade launcher option
grenadeLauncherList_2035_PataCompany = [		
	"Atlas_Arifle_famasG4_GL_F"
];



launcherList_2035_PataCompany = [		
	"NLAW_F"
];	



autorifleList_2035_PataCompany = [	
	"LMG_03_khk_F"
];	

marksmanrifleList_2035_PataCompany = [		
	"Aegis_arifle_SR25_khk_F"
];


smgList_2035_PataCompany = [		
];




//////////////////////////
attachmentShortList_2035_PataCompany	= [

];

attachmentLongList_2035_PataCompany	= [
	"optic_LRPS"
];

////////////////////////
////Items management////
////////////////////////
itemList_2035_PataCompany = [
	"Binocular",
	"ACE_Altimeter",
	"JAM_NV_Gloves_Wool_blk",
	"ACE_EntrenchingTool",
	"ACE_RangeTable_82mm",
	"ACE_SpraypaintBlack",
	"ACE_SpraypaintBlue",
	"ACE_SpraypaintGreen",
	"ACE_SpraypaintRed",
	"ACE_IR_Strobe_Item",
	"ACE_RangeCard"
];

itemEngineerList_2035_PataCompany = [
	"DemoCharge_Remote_Mag",
	"Laserdesignator",
	"ATMine_Range_Mag",
	"ClaymoreDirectionalMine_Remote_Mag",
	"APERSBoundingMine_Range_Mag",
	"APERSMine_Range_Mag",
	"ACE_HuntIR_monitor"
];
	
itemMedicList_2035_PataCompany = [

];

//backpack avalaible for all unit
backPackList_2035_PataCompany = [
	"B_Kitbag_cbr",
	"B_AssaultPack_cbr",
	"TFAR_rt1523g",
	"TFAR_rt1523g_green",
	"B_parachute",
	"ace_gunbag_Tan",
	"B_Mortar_01_weapon_F",
	"B_Mortar_01_support_F",
	"B_AssaultPack_khk",
	"B_AssaultPack_blk",
	"B_Carryall_blk",
	"B_AssaultPackSpec_cbr",
	"B_AssaultPackSpec_rgr",
	"B_AssaultPack_mcamo",
	"B_Carryall_mcamo",
	"B_RadioBag_01_mtp_F",
	"B_Kitbag_desert_lxWS",
	"I_shield_backpack_lxWS",
	"B_Bergen_mcamo_F",
	"B_Bergen_tna_F",
	"B_Bergen_eaf_F",
	"B_Bergen_wdl_F"
];


//Uniform, vest, headgear, avalaible for all unit
uniformList_2035_PataCompany = [
	//head
	"H_HelmetSpecB_green",
	"H_EarProtectors_sand_F",
	"H_HelmetSpecB_light_grass",
	"H_HelmetSpecB_light_black",
	"H_HelmetSpecB_light_sand",
	"H_Cap_tan",
	"Aegis_H_Helmet_FASTMT_Cover_tan_F",
	"Aegis_H_Helmet_FASTMT_Headset_blk_F",
	"H_HelmetSpecO_whex_F",
	"H_HelmetSpecB_cover_Multitarn_F",
	"H_Booniehat_mcamo_hs",
	"H_HelmetSpecB_mcamo",
	"Aegis_H_Helmet_Virtus_Scrim_mtp_F",
	"H_Bandanna_mcamo_hs",
	"H_Booniehat_eaf",
	"H_Shemag_olive_hs",
	"H_Booniehat_khk",
	"H_Cap_blk",
	"H_Bandanna_tna_hs_F",
	"Aegis_H_Helmet_FASTMT_Cover_tan_F",
	"Aegis_H_Helmet_FASTMT_Cover_rgr_F",
	"Aegis_H_Helmet_FASTMT_Cover_mtp_F",
	"lxWS_H_turban_03_green_pattern",
	"lxWS_H_turban_03_sand",
	"H_HelmetB_green",
	
	//Glasses 
	"G_Tactical_Yellow",
	"G_Bandanna_khk",
	"G_Bandanna_blk",
	"G_Balaclava_blk",
	"G_Bandanna_shades",
	"G_Shemag_tan",
	"dvk_shemag_w_altcsat",
	"G_Bandanna_tan",
	"G_Balaclava_combat",
	"G_Balaclava_oli",
	"G_Shemag_oli",
	"G_Balaclava_light_mtp_F",
	"G_Lowprofile",
	"G_Combat_Goggles_tna_F",
	"G_shemag_white",
	"G_Shemag_shades",

	//Armbands
	"Aegis_G_Armband_BLU_F",
	"Aegis_G_Armband_IND_F",
	"Aegis_G_Armband_Medic_F",
	"Aegis_G_Armband_OPF_F",
	"Aegis_G_Armband_BLU_alt_F",
	"Aegis_G_Armband_IND_alt_F",
	"Aegis_G_Armband_Medic_alt_F",
	"Aegis_G_Armband_OPF_alt_F",

	//vest
	"V_TacVest_oli",
	"V_Chestrig_blk",
	"V_TacVest_blk",
	"V_TacVest_oli",
	"V_lxWS_TacVestIR_oli",
	"V_HarnessOSpec_blk",
	"V_PlateCarrier2_cbr",
	"V_PlateCarrier2_oli",
	"V_PlateCarrier2_blk",
	"V_PlateCarrier1_cbr",
	"V_CarrierRigKBT_01_light_Black_F",
	"Aegis_V_CarrierRigKBT_01_recon_cbr_F",
	"V_CarrierRigKBT_01_light_CDF_F",
	"V_CarrierRigKBT_01_light_MTP_F",
	"Aegis_V_CarrierRigKBT_01_recon_mtp_F",
	"V_PlateCarrier2_snd",


	//Holster 


	//Costume
	"U_lxWS_ION_Casual3",
	"U_lxWS_ION_Casual6",
	"U_lxWS_ION_Casual2",
	"U_lxWS_ION_Casual4",
	"U_C_ArtTShirt_01_v4_F",
	"U_I_C_Soldier_Bandit_3_F",
	"U_C_Man_casual_7_F",
	"U_B_ION_Uniform_01_poloshirt_blue_F",
	"U_B_ION_Uniform_01_poloshirt_wdl_F",
	"U_B_ION_Uniform_01_tshirt_black_F",
	"U_I_L_Uniform_01_tshirt_skull_F",
	"U_O_R_Gorka_01_black_F",
	"U_B_CombatUniform_mcam_tshirt",
	"Atlas_U_B_CombatUniform_ffl_vest",
	"Atlas_U_CombatUniformNCU_01_mcam_F",
	"Atlas_U_CombatUniformNCU_02_mcam_F",
	"U_BG_Guerilla2_1",
	"U_BG_Guerilla2_2",
	"U_BG_Guerilla2_3",
	"U_I_E_Uniform_01_tanktop_F",
	"Aegis_U_lxWS_ION_Casualtna_F",
	"U_B_UBACS_tshirt_wdl_f",
	"Atlas_U_B_CombatUniform_ffl_tshirt",
	"U_B_CombatUniform_sgg_vest",
	"U_lxWS_B_CombatUniform_desert_tshirt"
];



uniformListSniper_2035_PataCompany = [
	"U_B_GhillieSuit",
	"U_B_FullGhillie_ard",
	"U_O_R_FullGhillie_ard_F",
	"U_O_R_FullGhillie_wdl_F",
	"Laserdesignator", //Add laser designator only for sniper
	"ACE_Tripod"
];

//Magazine avalaible for all unit
magazineList_2035_PataCompany = 	[
	"HandGrenade"
];

