// Generated from worlds/echopoint_nova/data/locations.json.
// Do not hand-edit this file; regenerate it instead.
#pragma once

#include <array>
#include <cstdint>
#include <string_view>

namespace EPN::Catalog
{
    struct LocationRecord
    {
        std::string_view key;
        std::string_view name;
        std::int32_t ap_id;
        std::uint32_t guid_a;
        std::uint32_t guid_b;
        std::uint32_t guid_c;
        std::uint32_t guid_d;
        bool restore_if_unchecked;
        bool suppress_vanilla_reward;
        std::string_view quest_property;
        std::string_view quest_script_id;
        std::string_view next_quest_property;
    };

    inline constexpr std::array<LocationRecord, 149> locations{{
        LocationRecord{"crash_site_revolver", "Crash Site - Chest 1", 1001, 0x46B8BDA8u, 0x4112122Du, 0x38E35A92u, 0xF268E319u, true, true, "PistolQuest", "Pistol", "BootsQuest"},
        LocationRecord{"crash_site_jump_boots", "Crash Site - Chest 2", 1002, 0xB4EABEADu, 0x4AD22B64u, 0x24603AA7u, 0x3CB7784Du, true, true, "BootsQuest", "", "SMGQuest"},
        LocationRecord{"tutorial_pickaxe", "Tutorial - Chest", 1003, 0xCF4A2F07u, 0x42363802u, 0xF38A9E8Eu, 0xFE7FE0E3u, true, true, "SledgeQuest", "Sledge", "BoardQuest"},
        LocationRecord{"hoverboard_area_hoverboard", "Hoverboard Area - Chest", 1004, 0x253F6A89u, 0x4EE265C9u, 0x668DB7B5u, 0xC16F37E1u, true, true, "BoardQuest", "Board", "NadeQuest"},
        LocationRecord{"assault_course_grapple", "Assault Course - Chest 1", 1005, 0xB0AB3321u, 0x408D7A49u, 0x1AB4EDA8u, 0xD0E5E3A6u, true, true, "GrappleQuest", "Grapple", "GoToLabQuest"},
        LocationRecord{"discovered_annulus_bp_modulepickup_c_a07afe6a", "Annulus - Chest 1", 10005, 0xA07AFE6Au, 0x4A65ABDCu, 0x63CC63B0u, 0x89A340A2u, true, true, "", "", ""},
        LocationRecord{"discovered_annulus_bp_weaponpickupbase_c_462e5e4e", "Annulus - Chest 2", 10006, 0x462E5E4Eu, 0x42B78E46u, 0x2F9EE290u, 0x83716765u, true, true, "", "", ""},
        LocationRecord{"discovered_asctravel_bp_hatpickup_c_db431a2b", "Ascension Travel - Chest", 10007, 0xDB431A2Bu, 0x4918E6F2u, 0x9E9092BCu, 0xE42F78E6u, true, true, "", "", ""},
        LocationRecord{"discovered_assault_bp_hatpickup_c_bc460757", "Assault Course - Chest 2", 10008, 0xBC460757u, 0x4FEC4DF4u, 0x9A6A6CBFu, 0xBCF5304Bu, true, true, "", "", ""},
        LocationRecord{"discovered_assault_bp_weaponpickupbase_c_dda6791d", "Assault Course - Chest 3", 10009, 0xDDA6791Du, 0x415AD5A2u, 0xC1F4C59Eu, 0x5A277CFDu, true, true, "ShotgunQuest", "", "GrappleQuest"},
        LocationRecord{"discovered_bhead2_bp_hatpickup_c_ecdde1f4", "Beachhead 2 - Chest", 10010, 0xECDDE1F4u, 0x476B8107u, 0x8EC6018Du, 0x8A3B5894u, true, true, "", "", ""},
        LocationRecord{"discovered_big_island_extension_bp_modulepickup_c_2969ea90", "Big Island Extension - Chest 1", 10011, 0x2969EA90u, 0x4D29DCD2u, 0x7252CCBDu, 0x459F3FFCu, true, true, "", "", ""},
        LocationRecord{"discovered_big_island_extension_bp_modulepickup_c_9032b7c1", "Big Island Extension - Chest 2", 10012, 0x9032B7C1u, 0x44AF6DAFu, 0x8F217AB6u, 0xF77DA0E2u, true, true, "", "", ""},
        LocationRecord{"discovered_big_island_test_bp_modulepickup_c_73523a0c", "Big Island Test - Chest 1", 10013, 0x73523A0Cu, 0x485770A8u, 0x39EC3293u, 0x541142CEu, true, true, "", "", ""},
        LocationRecord{"discovered_big_island_test_bp_modulepickup_c_c1ecb63f", "Big Island Test - Chest 2", 10014, 0xC1ECB63Fu, 0x41945B00u, 0x9418A7A3u, 0x305EFE34u, true, true, "", "", ""},
        LocationRecord{"discovered_bunderground_bp_hatpickup_c_b9768e03", "Underground - Chest", 10015, 0xB9768E03u, 0x432AE5CBu, 0xAD0F1897u, 0xD8BBF7AFu, true, true, "", "", ""},
        LocationRecord{"discovered_charredo_bp_modulepickup_c_ce06a169", "Charred Zone - Chest 1", 10016, 0xCE06A169u, 0x4CF596F9u, 0x593759B8u, 0x166B1060u, true, true, "", "", ""},
        LocationRecord{"discovered_charredo_bp_weaponpickupbase_c_4dfab547", "Charred Zone - Chest 2", 10017, 0x4DFAB547u, 0x42A0101Bu, 0xF50FFE9Au, 0x8CDD6AA7u, true, true, "", "", ""},
        LocationRecord{"discovered_chrisrogue1_bp_modulepickup_c_ae0b89e7", "Rogue Zone 1 - Chest 1", 10018, 0xAE0B89E7u, 0x430996EBu, 0x0B3D11B7u, 0xB235245Cu, true, true, "", "", ""},
        LocationRecord{"discovered_chrisrogue1_bp_weaponpickupbase_c_397d98fa", "Rogue Zone 1 - Chest 2", 10019, 0x397D98FAu, 0x402B3C45u, 0xBE9A4FBDu, 0x71AC83F8u, true, true, "", "", ""},
        LocationRecord{"discovered_chrisrogue3_bp_modulepickup_c_8216f593", "Rogue Zone 3 - Chest 1", 10020, 0x8216F593u, 0x4EC7A380u, 0xB83A5184u, 0x8547691Fu, true, true, "", "", ""},
        LocationRecord{"discovered_chrisrogue3_bp_weaponpickupbase_c_cc90f6e6", "Rogue Zone 3 - Chest 2", 10021, 0xCC90F6E6u, 0x49AB6092u, 0xED70A7B5u, 0xCF7B0592u, true, true, "", "", ""},
        LocationRecord{"discovered_crashsite_bp_weaponpickupbase_c_46b61c46", "Crash Site - Chest 3", 10022, 0x46B61C46u, 0x490F1E12u, 0xACEEC3A8u, 0xBD7A650Fu, true, true, "SMGQuest", "", "TargetPracticeQuest"},
        LocationRecord{"discovered_dahq_bp_hatpickup_c_e4e56639", "DA Headquarters - Chest 1", 10023, 0xE4E56639u, 0x487EE14Au, 0xEA7C4FB0u, 0xDAF64EB6u, true, true, "", "", ""},
        LocationRecord{"discovered_dahq_bp_modulepickup_c_12a9f1ab", "DA Headquarters - Chest 2", 10024, 0x12A9F1ABu, 0x4384B78Fu, 0x597D5B8Du, 0xB770A99Cu, true, true, "", "", ""},
        LocationRecord{"discovered_dahq_bp_weaponpickupbase_c_1fda696b", "DA Headquarters - Chest 3", 10025, 0x1FDA696Bu, 0x454053CDu, 0xE2FEFD91u, 0x45CA7F7Bu, true, true, "", "", ""},
        LocationRecord{"discovered_desert_1_bp_coinage_c_a17f7a2c", "Desert 1 - Chest 1", 10026, 0xA17F7A2Cu, 0x485A8666u, 0x28DDF6A2u, 0x9F9F6E87u, true, true, "", "", ""},
        LocationRecord{"discovered_desert_1_bp_modulepickup_c_ac861daa", "Desert 1 - Chest 2", 10027, 0xAC861DAAu, 0x468C2C3Bu, 0x1383CE82u, 0x3C68EF88u, true, true, "", "", ""},
        LocationRecord{"discovered_desert_1_bp_weaponpickupbase_c_02a3aae9", "Desert 1 - Chest 3", 10028, 0x02A3AAE9u, 0x494F63E5u, 0x4EBFFCA2u, 0xDB2EFED9u, true, true, "", "", ""},
        LocationRecord{"discovered_desert_2_bp_hatpickup_c_76d0dae6", "Desert 2 - Chest 1", 10029, 0x76D0DAE6u, 0x4B1D57A8u, 0xC2805C95u, 0xD46A3C1Fu, true, true, "", "", ""},
        LocationRecord{"discovered_desert_2_bp_modulepickup_c_00af06b8", "Desert 2 - Chest 2", 10030, 0x00AF06B8u, 0x4273331Eu, 0xEF75D2A7u, 0x9D7E8DB3u, true, true, "", "", ""},
        LocationRecord{"discovered_desert_2_bp_modulepickup_c_9f3df738", "Desert 2 - Chest 3", 10031, 0x9F3DF738u, 0x41D94FF4u, 0xEBA7F89Fu, 0x9190372Bu, true, true, "", "", ""},
        LocationRecord{"discovered_desert_3_bp_modulepickup_c_7553bc6e", "Desert 3 - Chest 1", 10032, 0x7553BC6Eu, 0x43BC345Au, 0x357A11B4u, 0xEF3F2317u, true, true, "", "", ""},
        LocationRecord{"discovered_desert_3_bp_modulepickup_c_efc53800", "Desert 3 - Chest 2", 10033, 0xEFC53800u, 0x47E26052u, 0x2B4232B4u, 0xB1FFFDD2u, true, true, "", "", ""},
        LocationRecord{"discovered_desert_bp_coinage_c_d765aaa8", "Desert - Chest 1", 10034, 0xD765AAA8u, 0x48CF09B3u, 0x9A315BBCu, 0x94BDB4E3u, true, true, "", "", ""},
        LocationRecord{"discovered_desert_bp_hatpickup_c_a6d030bd", "Desert - Chest 2", 10035, 0xA6D030BDu, 0x465C75F6u, 0xDB1FF7A7u, 0xE89EEB21u, true, true, "", "", ""},
        LocationRecord{"discovered_desert_bp_modulepickup_c_063b1bd8", "Desert - Chest 3", 10036, 0x063B1BD8u, 0x49A68223u, 0xBF94B286u, 0x8756A724u, true, true, "", "", ""},
        LocationRecord{"discovered_desert_bp_modulepickup_c_ec7ee735", "Desert - Chest 4", 10037, 0xEC7EE735u, 0x4632AAE0u, 0x88D01C8Fu, 0xF37FC323u, true, true, "", "", ""},
        LocationRecord{"discovered_despo2_bp_hatpickup_c_a6dbc5fd", "Despot Zone 2 - Chest", 10038, 0xA6DBC5FDu, 0x41E897C2u, 0xE770B18Bu, 0x67A75959u, true, true, "", "", ""},
        LocationRecord{"discovered_elevator_bp_hatpickup_c_64c3f7bc", "Elevator - Chest", 10039, 0x64C3F7BCu, 0x4608E0D3u, 0x6CECA099u, 0xF7633DC8u, true, true, "", "", ""},
        LocationRecord{"discovered_fallzone_bp_modulepickup_c_0a25e4ad", "Fallzone - Chest 1", 10040, 0x0A25E4ADu, 0x44C64F06u, 0xC8B1CF9Au, 0x0039FD84u, true, true, "", "", ""},
        LocationRecord{"discovered_fallzone_bp_modulepickup_c_3f677504", "Fallzone - Chest 2", 10041, 0x3F677504u, 0x4A2F6088u, 0x84451C9Eu, 0x7F089AA9u, true, true, "", "", ""},
        LocationRecord{"discovered_farmlands_1_bp_hatpickup_c_e53b71b7", "Farmlands 1 - Chest", 10042, 0xE53B71B7u, 0x423A8909u, 0x1A78328Au, 0xEEF69643u, true, true, "", "", ""},
        LocationRecord{"discovered_farmslands_2_bp_modulepickup_c_eef6fa28", "Farmlands 2 - Chest 1", 10043, 0xEEF6FA28u, 0x4B86A23Du, 0x3734F5BCu, 0x1F5ADF80u, true, true, "", "", ""},
        LocationRecord{"discovered_farmslands_2_bp_weaponpickupbase_c_eee3bfcd", "Farmlands 2 - Chest 2", 10044, 0xEEE3BFCDu, 0x484DADD7u, 0x21A4A5A2u, 0x9CE9B1D6u, true, true, "", "", ""},
        LocationRecord{"discovered_forest1_bp_modulepickup_c_700571bf", "Forest 1 - Chest 1", 10045, 0x700571BFu, 0x442AA9ECu, 0xB8A75091u, 0x937D242Du, true, true, "", "", ""},
        LocationRecord{"discovered_forest1_bp_weaponpickupbase_c_aaaa9eb9", "Forest 1 - Chest 2", 10046, 0xAAAA9EB9u, 0x441E5456u, 0x6C424D8Au, 0x83A82928u, true, true, "", "", ""},
        LocationRecord{"discovered_forest2_bp_modulepickup_c_c5f984c0", "Forest 2 - Chest 1", 10047, 0xC5F984C0u, 0x426DF8E3u, 0x6DA5B498u, 0x184BF5CDu, true, true, "", "", ""},
        LocationRecord{"discovered_forest2_bp_weaponpickupbase_c_9d92865b", "Forest 2 - Chest 2", 10048, 0x9D92865Bu, 0x493BF09Au, 0x058FF0ACu, 0x414C3061u, true, true, "", "", ""},
        LocationRecord{"discovered_grasslands_1_bp_hatpickup_c_211e887e", "Grasslands 1 - Chest 1", 10049, 0x211E887Eu, 0x4699128Cu, 0x676C9EA2u, 0x5E9DB311u, true, true, "", "", ""},
        LocationRecord{"discovered_grasslands_1_bp_modulepickup_c_6f0645b1", "Grasslands 1 - Chest 2", 10050, 0x6F0645B1u, 0x4D8B9497u, 0x8C030E95u, 0xB1769A0Du, true, true, "", "", ""},
        LocationRecord{"discovered_grasslands_1_bp_modulepickup_c_baf03830", "Grasslands 1 - Chest 3", 10051, 0xBAF03830u, 0x49EFBAB9u, 0xAA2A8683u, 0xEF81AD6Du, true, true, "", "", ""},
        LocationRecord{"discovered_grasslands_2_bp_hatpickup_c_5808484d", "Grasslands 2 - Chest", 10052, 0x5808484Du, 0x4ACBF0C9u, 0x70C5009Eu, 0x53A178B7u, true, true, "", "", ""},
        LocationRecord{"discovered_grasslands_3_bp_hatpickup_c_e5569008", "Grasslands 3 - Chest", 10053, 0xE5569008u, 0x47D413FCu, 0x8F5A74B2u, 0x3672CA3Du, true, true, "", "", ""},
        LocationRecord{"discovered_grasslands_4_bp_modulepickup_c_5cbb4ac3", "Grasslands 4 - Chest 1", 10054, 0x5CBB4AC3u, 0x4A1FC110u, 0xF67CD29Au, 0x7076B291u, true, true, "", "", ""},
        LocationRecord{"discovered_grasslands_4_bp_modulepickup_c_e7d5dd79", "Grasslands 4 - Chest 2", 10055, 0xE7D5DD79u, 0x4BDEF142u, 0xA0637484u, 0xD0B2FA7Au, true, true, "", "", ""},
        LocationRecord{"discovered_ice_1_bp_modulepickup_c_06b64627", "Ice 1 - Chest 1", 10056, 0x06B64627u, 0x43C29684u, 0xF4364AB9u, 0x12E0E793u, true, true, "", "", ""},
        LocationRecord{"discovered_ice_1_bp_modulepickup_c_57ae8872", "Ice 1 - Chest 2", 10057, 0x57AE8872u, 0x40D46202u, 0x23AF6281u, 0x29E2E49Eu, true, true, "", "", ""},
        LocationRecord{"discovered_ice_2_bp_hatpickup_c_0f95d659", "Ice 2 - Chest", 10058, 0x0F95D659u, 0x4233F03Au, 0x67D146AFu, 0x1C77107Fu, true, true, "", "", ""},
        LocationRecord{"discovered_ice_3_bp_modulepickup_c_e634a726", "Ice 3 - Chest 1", 10059, 0xE634A726u, 0x4267B184u, 0xE7139184u, 0xA6D18A85u, true, true, "", "", ""},
        LocationRecord{"discovered_ice_3_bp_weaponpickupbase_c_58ba4d69", "Ice 3 - Chest 2", 10060, 0x58BA4D69u, 0x43EB2563u, 0x0356A08Cu, 0xEB397332u, true, true, "", "", ""},
        LocationRecord{"discovered_icezone01_bp_modulepickup_c_7c235b1a", "Ice Zone 01 - Chest 1", 10061, 0x7C235B1Au, 0x40ACEE42u, 0x7AB112BFu, 0x13DDF5C5u, true, true, "", "", ""},
        LocationRecord{"discovered_icezone01_bp_modulepickup_c_8dd76236", "Ice Zone 01 - Chest 2", 10062, 0x8DD76236u, 0x4D34ADF7u, 0x52DBACB0u, 0x6923B5F8u, true, true, "", "", ""},
        LocationRecord{"discovered_icicles_bp_coinage_c_802b551e", "Icicles - Chest 1", 10063, 0x802B551Eu, 0x435930B0u, 0x3E1F7187u, 0xBB75BF08u, true, true, "", "", ""},
        LocationRecord{"discovered_icicles_bp_modulepickup_c_6219d6d1", "Icicles - Chest 2", 10064, 0x6219D6D1u, 0x4B70D117u, 0x5C96C091u, 0x7936E74Du, true, true, "", "", ""},
        LocationRecord{"discovered_icicles_bp_weaponpickupbase_c_fb05e22c", "Icicles - Chest 3", 10065, 0xFB05E22Cu, 0x44A72CABu, 0x670138AFu, 0x4C96F93Du, true, true, "", "", ""},
        LocationRecord{"discovered_lab_bp_modulepickup_c_32a66a48", "Lab - Chest 1", 10066, 0x32A66A48u, 0x472C0B4Eu, 0xF64C6E95u, 0x98CB9878u, true, true, "AdrenalineQuest", "", "GroundPoundQuest"},
        LocationRecord{"discovered_lab_bp_modulepickup_c_7d17ab88", "Lab - Chest 2", 10067, 0x7D17AB88u, 0x447A67E8u, 0xC65D61AEu, 0x6C11AB4Cu, true, true, "", "", ""},
        LocationRecord{"discovered_last_ice_zone_bp_coinage_c_0c5eb84d", "Last Ice Zone - Chest 1", 10068, 0x0C5EB84Du, 0x4A4672B2u, 0x001FDAA1u, 0xB2DD75B6u, true, true, "", "", ""},
        LocationRecord{"discovered_last_ice_zone_bp_coinage_c_a01f1be0", "Last Ice Zone - Chest 2", 10069, 0xA01F1BE0u, 0x479020B1u, 0x2D7DFA9Du, 0xFB8975A4u, true, true, "", "", ""},
        LocationRecord{"discovered_last_ice_zone_bp_hatpickup_c_bc38a9c5", "Last Ice Zone - Chest 3", 10070, 0xBC38A9C5u, 0x42F107EFu, 0x1D02CE87u, 0x9A35B123u, true, true, "", "", ""},
        LocationRecord{"discovered_lava10_bp_hatpickup_c_84dbdb14", "Lava 10 - Chest", 10071, 0x84DBDB14u, 0x4DA290E2u, 0x2C30EE8Au, 0x0855CF9Cu, true, true, "", "", ""},
        LocationRecord{"discovered_lava11_bp_modulepickup_c_ba5efef6", "Lava 11 - Chest 1", 10072, 0xBA5EFEF6u, 0x4B44D574u, 0xE5D83DA7u, 0x5BCBE295u, true, true, "", "", ""},
        LocationRecord{"discovered_lava11_bp_weaponpickupbase_c_e73d99ce", "Lava 11 - Chest 2", 10073, 0xE73D99CEu, 0x41EE4425u, 0xCB9276B7u, 0x1CADFF52u, true, true, "", "", ""},
        LocationRecord{"discovered_lava12_bp_hatpickup_c_53811ce5", "Lava 12 - Chest", 10074, 0x53811CE5u, 0x4F00B4D0u, 0x50FB27B1u, 0x596A976Bu, true, true, "", "", ""},
        LocationRecord{"discovered_lava13_bp_hatpickup_c_ba6e4e2d", "Lava 13 - Chest", 10075, 0xBA6E4E2Du, 0x4F1BECE6u, 0x919D1F8Du, 0xEEEF929Du, true, true, "", "", ""},
        LocationRecord{"discovered_lava14_bp_hatpickup_c_822f481a", "Lava 14 - Chest", 10076, 0x822F481Au, 0x4EB68A51u, 0xA5F26FAEu, 0x2F152F67u, true, true, "", "", ""},
        LocationRecord{"discovered_lava15_bp_hatpickup_c_2642876d", "Lava 15 - Chest", 10077, 0x2642876Du, 0x469FA951u, 0xDA97DA80u, 0x0B7954CCu, true, true, "", "", ""},
        LocationRecord{"discovered_lava1_bp_hatpickup_c_589089fc", "Lava 1 - Chest", 10078, 0x589089FCu, 0x492BE9CFu, 0x53723DA5u, 0x38589406u, true, true, "", "", ""},
        LocationRecord{"discovered_lava2_bp_hatpickup_c_405d9df6", "Lava 2 - Chest", 10079, 0x405D9DF6u, 0x43400E9Fu, 0x6935BCB8u, 0x85E1FAF4u, true, true, "", "", ""},
        LocationRecord{"discovered_lava3_bp_hatpickup_c_22bf1f91", "Lava 3 - Chest", 10080, 0x22BF1F91u, 0x4ED06152u, 0x01DDFB8Fu, 0xE45A87B6u, true, true, "", "", ""},
        LocationRecord{"discovered_lava4_bp_modulepickup_c_97cea33b", "Lava 4 - Chest 1", 10081, 0x97CEA33Bu, 0x4D8518C1u, 0x3AA5478Eu, 0x3B4F5F9Du, true, true, "", "", ""},
        LocationRecord{"discovered_lava4_bp_weaponpickupbase_c_d6f824f9", "Lava 4 - Chest 2", 10082, 0xD6F824F9u, 0x4C4CC788u, 0x9ABB8381u, 0xC9207145u, true, true, "", "", ""},
        LocationRecord{"discovered_lava5_bp_hatpickup_c_9ce9a2d6", "Lava 5 - Chest", 10083, 0x9CE9A2D6u, 0x4C2D4D0Au, 0xB78B17B6u, 0xA53CF001u, true, true, "", "", ""},
        LocationRecord{"discovered_lava6_bp_modulepickup_c_007cbd9b", "Lava 6 - Chest 1", 10084, 0x007CBD9Bu, 0x48E0A1E3u, 0xE1F7C7B7u, 0xBCFC9704u, true, true, "", "", ""},
        LocationRecord{"discovered_lava6_bp_modulepickup_c_3df26c16", "Lava 6 - Chest 2", 10085, 0x3DF26C16u, 0x451BD5A0u, 0xB020EFA4u, 0x45567F45u, true, true, "", "", ""},
        LocationRecord{"discovered_lava7_bp_modulepickup_c_4ef44207", "Lava 7 - Chest 1", 10086, 0x4EF44207u, 0x4251E749u, 0x79325B98u, 0x46BD53C0u, true, true, "", "", ""},
        LocationRecord{"discovered_lava7_bp_modulepickup_c_b746eae5", "Lava 7 - Chest 2", 10087, 0xB746EAE5u, 0x47176C89u, 0x862F5D95u, 0x2C7CCEF8u, true, true, "", "", ""},
        LocationRecord{"discovered_lava8_bp_modulepickup_c_0afc0c58", "Lava 8 - Chest 1", 10088, 0x0AFC0C58u, 0x477622E1u, 0x38DB709Au, 0x11DC9E81u, true, true, "", "", ""},
        LocationRecord{"discovered_lava8_bp_modulepickup_c_629e9bd5", "Lava 8 - Chest 2", 10089, 0x629E9BD5u, 0x4DA0C3CFu, 0x211B09ABu, 0x48661DB1u, true, true, "", "", ""},
        LocationRecord{"discovered_lavaconnect17_bp_hatpickup_c_d0b88880", "Lavaconnect 17 - Chest", 10090, 0xD0B88880u, 0x45420548u, 0xCFF2FEBCu, 0x0181D631u, true, true, "", "", ""},
        LocationRecord{"discovered_lavaconnect2_bp_hatpickup_c_0a918029", "Lavaconnect 2 - Chest", 10091, 0x0A918029u, 0x4E16F2D5u, 0x205481B3u, 0xA634B0EAu, true, true, "", "", ""},
        LocationRecord{"discovered_lavapath3_bp_hatpickup_c_7982bea0", "Lavapath 3 - Chest", 10092, 0x7982BEA0u, 0x4DEBE7ADu, 0x3A775B85u, 0xC391C6A9u, true, true, "", "", ""},
        LocationRecord{"discovered_mountaintest_bp_modulepickup_c_56db4d3f", "Mountaintest - Chest 1", 10093, 0x56DB4D3Fu, 0x4509DDC9u, 0x58268589u, 0xA68B9AB3u, true, true, "", "", ""},
        LocationRecord{"discovered_mountaintest_bp_modulepickup_c_a4a9209d", "Mountaintest - Chest 2", 10094, 0xA4A9209Du, 0x4CFB876Du, 0x9FEC09B3u, 0x04A9EC19u, true, true, "", "", ""},
        LocationRecord{"discovered_nadezone_bp_weaponpickup_sledge_grenade_c_4ef35908", "Grenade Course - Chest", 10095, 0x4EF35908u, 0x4F3255DAu, 0x65F3698Eu, 0x26C2ACADu, true, true, "", "", ""},
        LocationRecord{"discovered_new_ramp_area_bp_hatpickup_c_592a7c5b", "New Ramp Area - Chest", 10096, 0x592A7C5Bu, 0x4D9FC7A1u, 0x4EFDBBACu, 0x72F89F5Bu, true, true, "", "", ""},
        LocationRecord{"discovered_new_vertical_island_bp_weaponpickupbase_c_6e855129", "New Vertical Island - Chest 1", 10097, 0x6E855129u, 0x4D3DC62Bu, 0x458C459Bu, 0xE1F0D5EEu, true, true, "", "", ""},
        LocationRecord{"discovered_new_vertical_island_bp_weaponpickupbase_c_811b73c8", "New Vertical Island - Chest 2", 10098, 0x811B73C8u, 0x485FE0DAu, 0xA20A6FA3u, 0xB34A0856u, true, true, "", "", ""},
        LocationRecord{"discovered_newpath1_bp_modulepickup_c_1f87f720", "New Path 1 - Chest 1", 10099, 0x1F87F720u, 0x4BB0B414u, 0x62E5A289u, 0xAC2D0534u, true, true, "", "", ""},
        LocationRecord{"discovered_newpath1_bp_modulepickup_c_2fa126c4", "New Path 1 - Chest 2", 10100, 0x2FA126C4u, 0x450CAC8Au, 0xED5FB1B7u, 0x2069BD99u, true, true, "", "", ""},
        LocationRecord{"discovered_newpath2_bp_hatpickup_c_b31127ac", "New Path 2 - Chest", 10101, 0xB31127ACu, 0x46C2DDA8u, 0xD9DA5D8Du, 0x1F3A52A3u, true, true, "", "", ""},
        LocationRecord{"discovered_outpost_bp_hatpickup_c_97820a2a", "Outpost - Chest", 10102, 0x97820A2Au, 0x4E989B04u, 0x7A5410A0u, 0xC2B870FBu, true, true, "", "", ""},
        LocationRecord{"discovered_pyramiddungeon_bp_hatpickup_c_15143ce0", "Pyramid Dungeon - Chest", 10103, 0x15143CE0u, 0x437611E1u, 0x024433A1u, 0x159341AEu, true, true, "", "", ""},
        LocationRecord{"discovered_pyramids_bp_hatpickup_c_d0c8424f", "Pyramids - Chest", 10104, 0xD0C8424Fu, 0x4F2A6DEDu, 0x512DEFB0u, 0xA28B2AF7u, true, true, "", "", ""},
        LocationRecord{"discovered_ramp_bp_hatpickup_c_af4ebade", "Ramp - Chest", 10105, 0xAF4EBADEu, 0x4AEE793Fu, 0xDA2D8A9Du, 0x82B123FDu, true, true, "", "", ""},
        LocationRecord{"discovered_sentry_bp_hatpickup_c_6ed83246", "Sentry - Chest 1", 10106, 0x6ED83246u, 0x42C36B0Bu, 0xEA40C9A0u, 0xD0FF3881u, true, true, "", "", ""},
        LocationRecord{"discovered_sentry_bp_modulepickup_c_10a4bd9d", "Sentry - Chest 2", 10107, 0x10A4BD9Du, 0x4C38ABE4u, 0x50AF7DB5u, 0x6066D8DBu, true, true, "", "", ""},
        LocationRecord{"discovered_sentry_bp_modulepickup_c_f0edbcf8", "Sentry - Chest 3", 10108, 0xF0EDBCF8u, 0x47D193E3u, 0x3F1629BCu, 0xAFB65955u, true, true, "", "", ""},
        LocationRecord{"discovered_split2_bp_modulepickup_c_25c25b21", "Split Island 2 - Chest 1", 10109, 0x25C25B21u, 0x4195AE91u, 0x32B2E89Cu, 0xF6DFAD56u, true, true, "", "", ""},
        LocationRecord{"discovered_split2_bp_weaponpickupbase_c_20246caf", "Split Island 2 - Chest 2", 10110, 0x20246CAFu, 0x48A5A068u, 0x259188A7u, 0xD0A5BE09u, true, true, "", "", ""},
        LocationRecord{"discovered_surfer_enemy_2_bp_modulepickup_c_09a3b29a", "Surfer Enemy 2 - Chest 1", 10111, 0x09A3B29Au, 0x457C4000u, 0x12CCE6ABu, 0xCFD2B448u, true, true, "", "", ""},
        LocationRecord{"discovered_surfer_enemy_2_bp_modulepickup_c_8f28e9d0", "Surfer Enemy 2 - Chest 2", 10112, 0x8F28E9D0u, 0x44D8E819u, 0x5279FC92u, 0x888198BBu, true, true, "", "", ""},
        LocationRecord{"discovered_surfer_enemy_bp_modulepickup_c_4baffbb8", "Surfer Enemy - Chest 1", 10113, 0x4BAFFBB8u, 0x4353134Fu, 0x078A4C92u, 0x74819079u, true, true, "", "", ""},
        LocationRecord{"discovered_surfer_enemy_bp_modulepickup_c_db18dffc", "Surfer Enemy - Chest 2", 10114, 0xDB18DFFCu, 0x406A61FCu, 0x82C3178Au, 0x852C640Fu, true, true, "", "", ""},
        LocationRecord{"discovered_surftestarea_bp_hatpickup_c_e56c7101", "Surf Test Area - Chest", 10115, 0xE56C7101u, 0x485B6556u, 0x3D3C4E8Bu, 0x9AD0D0F9u, true, true, "", "", ""},
        LocationRecord{"discovered_surfzone1_bp_hatpickup_c_9fbc69b7", "Surfzone 1 - Chest 1", 10116, 0x9FBC69B7u, 0x47BDD12Du, 0x2077DD94u, 0xD643544Au, true, true, "", "", ""},
        LocationRecord{"discovered_surfzone1_bp_modulepickup_c_1f13935d", "Surfzone 1 - Chest 2", 10117, 0x1F13935Du, 0x456597CBu, 0x07CB3BACu, 0x76060672u, true, true, "", "", ""},
        LocationRecord{"discovered_surfzonetop_bp_modulepickup_c_13393f49", "Surf Zone Top - Chest 1", 10118, 0x13393F49u, 0x43CE5FFBu, 0x571FC6A1u, 0x8C1FC0E0u, true, true, "GroundPoundQuest", "GroundPound", ""},
        LocationRecord{"discovered_surfzonetop_bp_modulepickup_c_6ebdd787", "Surf Zone Top - Chest 2", 10119, 0x6EBDD787u, 0x45A8FF81u, 0x56D8BF90u, 0x77DB189Bu, true, true, "", "", ""},
        LocationRecord{"discovered_uppert_bp_hatpickup_c_2a89ba33", "Upper Territory - Chest", 10120, 0x2A89BA33u, 0x44C3AFA7u, 0xB1B1EBA2u, 0xF814051Du, true, true, "", "", ""},
        LocationRecord{"discovered_very_big_surf_bp_hatpickup_c_c1497942", "Great Surf - Chest", 10121, 0xC1497942u, 0x476D0E5Bu, 0xCA5EE4A8u, 0x6412990Eu, true, true, "", "", ""},
        LocationRecord{"discovered_village3_bp_hatpickup_c_0bedd954", "Village 3 - Chest", 10122, 0x0BEDD954u, 0x43489641u, 0x53EDA69Bu, 0x657FA1B7u, true, true, "", "", ""},
        LocationRecord{"discovered_volcanotest_bp_hatpickup_c_12b8fe26", "Volcanotest - Chest", 10123, 0x12B8FE26u, 0x49AB70EBu, 0x48380895u, 0x6D8B3C0Bu, true, true, "", "", ""},
        LocationRecord{"discovered_windtemple_bp_hatpickup_c_1ba5a4f7", "Wind Temple - Chest 1", 10124, 0x1BA5A4F7u, 0x44C28FEBu, 0x6085EC89u, 0xB3164E3Eu, true, true, "", "", ""},
        LocationRecord{"discovered_windtemple_bp_modulepickup_c_53871506", "Wind Temple - Chest 2", 10125, 0x53871506u, 0x41E05338u, 0x33BB9688u, 0x414E9CFAu, true, true, "", "", ""},
        LocationRecord{"discovered_windtemple_bp_weaponpickupbase_c_7ed69475", "Wind Temple - Chest 3", 10126, 0x7ED69475u, 0x44F12A2Bu, 0x03035898u, 0x1EE7BE94u, true, true, "ARQuest", "ar", "Orb1Quest"},
        LocationRecord{"discovered_windtemple_bp_weaponpickupbase_c_d2003252", "Wind Temple - Chest 4", 10127, 0xD2003252u, 0x43040C15u, 0x47D31589u, 0x24827076u, true, true, "SniperQuest", "sniper", "ARQuest"},
        LocationRecord{"discovered_zone_10_bp_hatpickup_c_9fd7b3a8", "Zone 10 - Chest", 10128, 0x9FD7B3A8u, 0x4B8BF3CAu, 0x9015E3B0u, 0xDBC98B82u, true, true, "", "", ""},
        LocationRecord{"discovered_zone_20_bp_coinage_c_18b52727", "Zone 20 - Chest 1", 10129, 0x18B52727u, 0x40979118u, 0x57538D87u, 0x6BF1F54Bu, true, true, "", "", ""},
        LocationRecord{"discovered_zone_20_bp_hatpickup_c_8aa95a6e", "Zone 20 - Chest 2", 10130, 0x8AA95A6Eu, 0x4D1AAF8Du, 0xBA5DFD80u, 0xDFAA9E82u, true, true, "", "", ""},
        LocationRecord{"discovered_zone_21_bp_hatpickup_c_3e25efff", "Zone 21 - Chest", 10131, 0x3E25EFFFu, 0x4139E82Du, 0x8C4CF39Au, 0x790E98D8u, true, true, "", "", ""},
        LocationRecord{"discovered_zone_3_bp_modulepickup_c_02ecb727", "Zone 3 - Chest 1", 10132, 0x02ECB727u, 0x45190B9Au, 0x89F4CBBBu, 0x6C3EF7D3u, true, true, "", "", ""},
        LocationRecord{"discovered_zone_3_bp_weaponpickupbase_c_a245d3e1", "Zone 3 - Chest 2", 10133, 0xA245D3E1u, 0x4A6FC1E7u, 0x0EF02EAAu, 0x08BC0D72u, true, true, "", "", ""},
        LocationRecord{"discovered_zone_46_bp_modulepickup_c_05562ce2", "Zone 46 - Chest 1", 10134, 0x05562CE2u, 0x4F4170DBu, 0x439FEF97u, 0xA312E2C7u, true, true, "", "", ""},
        LocationRecord{"discovered_zone_46_bp_weaponpickupbase_c_fbad18d6", "Zone 46 - Chest 2", 10135, 0xFBAD18D6u, 0x43024B24u, 0xBA954D8Cu, 0x63D0BE8Bu, true, true, "", "", ""},
        LocationRecord{"discovered_zone_47_bp_hatpickup_c_a10098eb", "Zone 47 - Chest", 10136, 0xA10098EBu, 0x4B2EFBDFu, 0xE966A3ABu, 0x55F2A0E0u, true, true, "", "", ""},
        LocationRecord{"artifact_0", "Massive Icicle - Artifact", 12000, 0xE0010000u, 0x00000000u, 0x00000000u, 0x00000000u, false, false, "", "", ""},
        LocationRecord{"artifact_1", "Artifact Site 2 - Artifact", 12001, 0xE0010000u, 0x00000001u, 0x00000000u, 0x00000000u, false, false, "", "", ""},
        LocationRecord{"artifact_2", "Artifact Site 3 - Artifact", 12002, 0xE0010000u, 0x00000002u, 0x00000000u, 0x00000000u, false, false, "", "", ""},
        LocationRecord{"artifact_3", "Artifact Site 4 - Artifact", 12003, 0xE0010000u, 0x00000003u, 0x00000000u, 0x00000000u, false, false, "", "", ""},
        LocationRecord{"artifact_4", "Artifact Site 5 - Artifact", 12004, 0xE0010000u, 0x00000004u, 0x00000000u, 0x00000000u, false, false, "", "", ""},
        LocationRecord{"artifact_5", "Artifact Site 6 - Artifact", 12005, 0xE0010000u, 0x00000005u, 0x00000000u, 0x00000000u, false, false, "", "", ""},
        LocationRecord{"artifact_6", "Artifact Site 7 - Artifact", 12006, 0xE0010000u, 0x00000006u, 0x00000000u, 0x00000000u, false, false, "", "", ""},
        LocationRecord{"artifact_7", "Artifact Site 8 - Artifact", 12007, 0xE0010000u, 0x00000007u, 0x00000000u, 0x00000000u, false, false, "", "", ""},
        LocationRecord{"boss_worm", "Sandworm - Boss", 12100, 0xB0550000u, 0x00000001u, 0x00000000u, 0x00000000u, false, false, "", "", ""},
        LocationRecord{"boss_dragonfly", "Dragonfly - Boss", 12101, 0xB0550000u, 0x00000002u, 0x00000000u, 0x00000000u, false, false, "", "", ""},
        LocationRecord{"boss_lizard", "Lizard - Boss", 12102, 0xB0550000u, 0x00000003u, 0x00000000u, 0x00000000u, false, false, "", "", ""},
        LocationRecord{"final_boss", "Final Boss", 12199, 0xF1A10000u, 0x00000001u, 0x00000000u, 0x00000000u, false, false, "FinaleQuest", "", ""}
    }};

    inline constexpr auto find_location(
        std::uint32_t a,
        std::uint32_t b,
        std::uint32_t c,
        std::uint32_t d
    ) -> const LocationRecord*
    {
        for (const auto& location : locations)
        {
            if (
                location.guid_a == a
                && location.guid_b == b
                && location.guid_c == c
                && location.guid_d == d
            )
            {
                return &location;
            }
        }

        return nullptr;
    }
}
