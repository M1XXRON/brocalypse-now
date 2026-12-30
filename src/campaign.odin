package main

// ============================================================================
// BROCALYPSE NOW — 4-Act x 10-Level Campaign Roster (40 Solo + 3 Co-op Raids)
// Level 5 of every Act = Mini-Boss Showdown
// Level 10 of every Act = Act Final Boss Showdown
// ============================================================================

ACTS := [ACT_COUNT]Act_Def{
	{
		id           = 0,
		name         = "VIETNAM JUNGLE",
		op_name      = "OP: JUNGLE THUNDER",
		tagline      = "TROPICAL CAMPS, BAMBOO VILLAGES & GUNSHIP SKIES",
		biome        = .Jungle,
		mini_boss    = "IRON BOAR GUNTRUCK",
		final_boss   = "VIPER HUEY WAR-CHOPPER",
		accent_color = {96, 226, 112, 255},
	},
	{
		id           = 1,
		name         = "IRON PEAK",
		op_name      = "OP: FROSTBYTE ASSAULT",
		tagline      = "SNOWY ALPINE BUNKERS & GLACIER DRILL-MECH",
		biome        = .Mountain,
		mini_boss    = "IRONCLAD TANK MK-IV",
		final_boss   = "GLACIER DRILL-MECH AVALANCHE",
		accent_color = {115, 212, 255, 255},
	},
	{
		id           = 2,
		name         = "MIDNIGHT REFINERY",
		op_name      = "OP: BLACK GOLD",
		tagline      = "BURNING OIL RIGS, HARBOR DOCKS & NAPALM",
		biome        = .Refinery,
		mini_boss    = "FLAME-BARGE DESTROYER",
		final_boss   = "APOCALYPSE GUNSHIP MK-II",
		accent_color = {255, 172, 68, 255},
	},
	{
		id           = 3,
		name         = "GENERAL'S CITADEL",
		op_name      = "OP: BROCALYPSE",
		tagline      = "VOLCANIC FORTRESS & FINAL DREADNOUGHT",
		biome        = .Citadel,
		mini_boss    = "SIEGE RAIL-CANNON GOLIATH",
		final_boss   = "OMEGA-MECH DREADNOUGHT",
		accent_color = {255, 86, 74, 255},
	},
}

MISSIONS := [TOTAL_MISSIONS]Mission_Def{
	// ========================================================================
	// ACT 1: VIETNAM JUNGLE (Levels 1..10 -> indices 0..9)
	// ========================================================================
	{
		id = 0, mode = .Solo_Campaign, act = 0, level_in_act = 1, archetype = .Infiltration,
		code_name = "1-1: JUNGLE THUNDER", subtitle = "INFILTRATE LZ & DESTROY RADAR CORE",
		biome = .Jungle, boss = .None, width_tiles = 136, difficulty = 0.95, par_time = 95, default_seed = 198501,
	},
	{
		id = 1, mode = .Solo_Campaign, act = 0, level_in_act = 2, archetype = .Outpost_Blitz,
		code_name = "1-2: CHECKPOINT CHARLIE", subtitle = "SMASH GUARD BOOTHS, PILLBOXES & TENTS",
		biome = .Jungle, boss = .None, width_tiles = 142, difficulty = 1.00, par_time = 100, default_seed = 198502,
	},
	{
		id = 2, mode = .Solo_Campaign, act = 0, level_in_act = 3, archetype = .POW_Rescue,
		code_name = "1-3: BAMBOO POW CAMP", subtitle = "LIBERATE CAPTIVE BROS FROM STILT VILLAGE",
		biome = .Jungle, boss = .None, width_tiles = 144, difficulty = 1.05, par_time = 105, default_seed = 198503,
	},
	{
		id = 3, mode = .Solo_Campaign, act = 0, level_in_act = 4, archetype = .Radar_Sabotage,
		code_name = "1-4: SAIGON SIGNAL", subtitle = "BREACH COMMAND HQS & BLOW COMMS CORE",
		biome = .Jungle, boss = .None, width_tiles = 148, difficulty = 1.10, par_time = 108, default_seed = 198504,
	},
	{
		id = 4, mode = .Solo_Campaign, act = 0, level_in_act = 5, archetype = .Mini_Boss,
		code_name = "1-5: IRON BOAR AMBUSH", subtitle = "MINI-BOSS: JUNGLE GUNTRUCK ARMORED APC",
		biome = .Jungle, boss = .Jungle_Guntruck, width_tiles = 134, difficulty = 1.15, par_time = 115, default_seed = 198505,
	},
	{
		id = 5, mode = .Solo_Campaign, act = 0, level_in_act = 6, archetype = .Tower_Assault,
		code_name = "1-6: WATCHTOWER RIDGE", subtitle = "SCALE 2-STORY TOWERS & RAVINE BRIDGES",
		biome = .Jungle, boss = .None, width_tiles = 152, difficulty = 1.18, par_time = 112, default_seed = 198506,
	},
	{
		id = 6, mode = .Solo_Campaign, act = 0, level_in_act = 7, archetype = .Night_Ambush,
		code_name = "1-7: NIGHT SEARCHLIGHT", subtitle = "TWILIGHT SNIPERS, DOGS & SPOTLIGHT PATROL",
		biome = .Jungle, boss = .None, width_tiles = 150, difficulty = 1.22, par_time = 115, night_tint = true, default_seed = 198507,
	},
	{
		id = 7, mode = .Solo_Campaign, act = 0, level_in_act = 8, archetype = .Fuel_Depot,
		code_name = "1-8: NAPALM VALLEY", subtitle = "CHAIN-REACT SMUGGLER AMMO & FUEL DEPOTS",
		biome = .Jungle, boss = .None, width_tiles = 154, difficulty = 1.26, par_time = 110, default_seed = 198508,
	},
	{
		id = 8, mode = .Solo_Campaign, act = 0, level_in_act = 9, archetype = .Fortress_Gauntlet,
		code_name = "1-9: RIVER STRONGHOLD", subtitle = "DUAL-DECK BARRACKS & HEAVY GARRISON",
		biome = .Jungle, boss = .None, width_tiles = 160, difficulty = 1.32, par_time = 122, default_seed = 198509,
	},
	{
		id = 9, mode = .Solo_Campaign, act = 0, level_in_act = 10, archetype = .Act_Boss,
		code_name = "1-10: VIPER SKY ASSAULT", subtitle = "ACT 1 BOSS: VIPER HUEY WAR-CHOPPER",
		biome = .Jungle, boss = .Viper_Chopper, width_tiles = 144, difficulty = 1.38, par_time = 135, default_seed = 198510,
	},

	// ========================================================================
	// ACT 2: IRON PEAK (Levels 1..10 -> indices 10..19)
	// ========================================================================
	{
		id = 10, mode = .Solo_Campaign, act = 1, level_in_act = 1, archetype = .Infiltration,
		code_name = "2-1: SNOWLINE DROP", subtitle = "INFILTRATE ALPINE PERIMETER",
		biome = .Mountain, boss = .None, width_tiles = 140, difficulty = 1.20, par_time = 105, default_seed = 298501,
	},
	{
		id = 11, mode = .Solo_Campaign, act = 1, level_in_act = 2, archetype = .Outpost_Blitz,
		code_name = "2-2: FROST PILLBOXES", subtitle = "DEMOLISH MOUNTAIN GUN EMPLACEMENTS",
		biome = .Mountain, boss = .None, width_tiles = 146, difficulty = 1.24, par_time = 108, default_seed = 298502,
	},
	{
		id = 12, mode = .Solo_Campaign, act = 1, level_in_act = 3, archetype = .POW_Rescue,
		code_name = "2-3: GULAG BREAKOUT", subtitle = "FREE CAPTIVE BROS IN ICE VAULTS",
		biome = .Mountain, boss = .None, width_tiles = 148, difficulty = 1.28, par_time = 112, default_seed = 298503,
	},
	{
		id = 13, mode = .Solo_Campaign, act = 1, level_in_act = 4, archetype = .Radar_Sabotage,
		code_name = "2-4: SUMMIT RADAR", subtitle = "DESTROY HIGH-ALTITUDE JAMMER CORE",
		biome = .Mountain, boss = .None, width_tiles = 152, difficulty = 1.32, par_time = 115, default_seed = 298504,
	},
	{
		id = 14, mode = .Solo_Campaign, act = 1, level_in_act = 5, archetype = .Mini_Boss,
		code_name = "2-5: IRONCLAD PASS", subtitle = "MINI-BOSS: IRONCLAD TANK MK-IV",
		biome = .Mountain, boss = .Ironclad_Tank, width_tiles = 142, difficulty = 1.36, par_time = 125, default_seed = 298505,
	},
	{
		id = 15, mode = .Solo_Campaign, act = 1, level_in_act = 6, archetype = .Tower_Assault,
		code_name = "2-6: GLACIER SPIRES", subtitle = "CLIMB CLIFFSIDE SNIPER TOWERS",
		biome = .Mountain, boss = .None, width_tiles = 156, difficulty = 1.40, par_time = 118, default_seed = 298506,
	},
	{
		id = 16, mode = .Solo_Campaign, act = 1, level_in_act = 7, archetype = .Night_Ambush,
		code_name = "2-7: BLIZZARD BLACKOUT", subtitle = "MIDNIGHT ALPINE AMBUSH & SEARCHLIGHTS",
		biome = .Mountain, boss = .None, width_tiles = 154, difficulty = 1.44, par_time = 120, night_tint = true, default_seed = 298507,
	},
	{
		id = 17, mode = .Solo_Campaign, act = 1, level_in_act = 8, archetype = .Fuel_Depot,
		code_name = "2-8: AVALANCHE DEPOT", subtitle = "IGNITE MOUNTAIN MUNITIONS CACHE",
		biome = .Mountain, boss = .None, width_tiles = 156, difficulty = 1.48, par_time = 118, default_seed = 298508,
	},
	{
		id = 18, mode = .Solo_Campaign, act = 1, level_in_act = 9, archetype = .Fortress_Gauntlet,
		code_name = "2-9: IRON WALL BREACH", subtitle = "SMASH REINFORCED ALPINE GARRISON",
		biome = .Mountain, boss = .None, width_tiles = 164, difficulty = 1.52, par_time = 128, default_seed = 298509,
	},
	{
		id = 19, mode = .Solo_Campaign, act = 1, level_in_act = 10, archetype = .Act_Boss,
		code_name = "2-10: AVALANCHE PEAK", subtitle = "ACT 2 BOSS: GLACIER DRILL-MECH AVALANCHE",
		biome = .Mountain, boss = .Avalanche_Mech, width_tiles = 150, difficulty = 1.58, par_time = 140, default_seed = 298510,
	},

	// ========================================================================
	// ACT 3: MIDNIGHT REFINERY (Levels 1..10 -> indices 20..29)
	// ========================================================================
	{
		id = 20, mode = .Solo_Campaign, act = 2, level_in_act = 1, archetype = .Infiltration,
		code_name = "3-1: HARBOR LANDING", subtitle = "BREACH THE MIDNIGHT OIL DOCKS",
		biome = .Refinery, boss = .None, width_tiles = 146, difficulty = 1.42, par_time = 110, default_seed = 398501,
	},
	{
		id = 21, mode = .Solo_Campaign, act = 2, level_in_act = 2, archetype = .Outpost_Blitz,
		code_name = "3-2: PIPELINE BLITZ", subtitle = "CLEAR REFINERY CHECKPOINTS & TURRETS",
		biome = .Refinery, boss = .None, width_tiles = 150, difficulty = 1.46, par_time = 114, default_seed = 398502,
	},
	{
		id = 22, mode = .Solo_Campaign, act = 2, level_in_act = 3, archetype = .POW_Rescue,
		code_name = "3-3: DRYDOCK PRISON", subtitle = "RESCUE SQUAD FROM HARBOR CAGES",
		biome = .Refinery, boss = .None, width_tiles = 152, difficulty = 1.50, par_time = 118, default_seed = 398503,
	},
	{
		id = 23, mode = .Solo_Campaign, act = 2, level_in_act = 4, archetype = .Radar_Sabotage,
		code_name = "3-4: REACTOR CONTROL", subtitle = "DESTROY REFINERY REACTOR CORE",
		biome = .Refinery, boss = .None, width_tiles = 156, difficulty = 1.54, par_time = 120, default_seed = 398504,
	},
	{
		id = 24, mode = .Solo_Campaign, act = 2, level_in_act = 5, archetype = .Mini_Boss,
		code_name = "3-5: HARBOR INFERNO", subtitle = "MINI-BOSS: FLAME-BARGE DESTROYER",
		biome = .Refinery, boss = .Flame_Barge, width_tiles = 146, difficulty = 1.58, par_time = 128, default_seed = 398505,
	},
	{
		id = 25, mode = .Solo_Campaign, act = 2, level_in_act = 6, archetype = .Tower_Assault,
		code_name = "3-6: DERRICK TOWERS", subtitle = "ASSAULT MULTI-DECK OIL DERRICKS",
		biome = .Refinery, boss = .None, width_tiles = 158, difficulty = 1.62, par_time = 122, default_seed = 398506,
	},
	{
		id = 26, mode = .Solo_Campaign, act = 2, level_in_act = 7, archetype = .Night_Ambush,
		code_name = "3-7: BLACKOUT RIG", subtitle = "DEEP NIGHT SNIPER & SPOTLIGHT GAUNTLET",
		biome = .Refinery, boss = .None, width_tiles = 158, difficulty = 1.66, par_time = 125, night_tint = true, default_seed = 398507,
	},
	{
		id = 27, mode = .Solo_Campaign, act = 2, level_in_act = 8, archetype = .Fuel_Depot,
		code_name = "3-8: CRUDE INFERNO", subtitle = "CHAIN-DETONATE NAPALM STORAGE YARD",
		biome = .Refinery, boss = .None, width_tiles = 160, difficulty = 1.70, par_time = 120, default_seed = 398508,
	},
	{
		id = 28, mode = .Solo_Campaign, act = 2, level_in_act = 9, archetype = .Fortress_Gauntlet,
		code_name = "3-9: STEEL BREAKWATER", subtitle = "HEAVY GARRISON BEFORE THE SKY DECK",
		biome = .Refinery, boss = .None, width_tiles = 166, difficulty = 1.75, par_time = 132, default_seed = 398509,
	},
	{
		id = 29, mode = .Solo_Campaign, act = 2, level_in_act = 10, archetype = .Act_Boss,
		code_name = "3-10: MIDNIGHT GUNSHIP", subtitle = "ACT 3 BOSS: APOCALYPSE GUNSHIP MK-II",
		biome = .Refinery, boss = .Apocalypse_Gunship, width_tiles = 156, difficulty = 1.80, par_time = 145, default_seed = 398510,
	},

	// ========================================================================
	// ACT 4: GENERAL'S CITADEL (Levels 1..10 -> indices 30..39)
	// ========================================================================
	{
		id = 30, mode = .Solo_Campaign, act = 3, level_in_act = 1, archetype = .Infiltration,
		code_name = "4-1: VOLCANIC GATES", subtitle = "BREACH THE CITADEL OUTER WALL",
		biome = .Citadel, boss = .None, width_tiles = 150, difficulty = 1.65, par_time = 115, default_seed = 498501,
	},
	{
		id = 31, mode = .Solo_Campaign, act = 3, level_in_act = 2, archetype = .Outpost_Blitz,
		code_name = "4-2: CRIMSON BASTION", subtitle = "SHATTER ELITE BUNKERS & TURRETS",
		biome = .Citadel, boss = .None, width_tiles = 156, difficulty = 1.70, par_time = 120, default_seed = 498502,
	},
	{
		id = 32, mode = .Solo_Campaign, act = 3, level_in_act = 3, archetype = .POW_Rescue,
		code_name = "4-3: DUNGEON OF FREEDOM", subtitle = "LIBERATE EVERY CAPTIVE BRO",
		biome = .Citadel, boss = .None, width_tiles = 156, difficulty = 1.74, par_time = 122, default_seed = 498503,
	},
	{
		id = 33, mode = .Solo_Campaign, act = 3, level_in_act = 4, archetype = .Radar_Sabotage,
		code_name = "4-4: WAR ROOM CORE", subtitle = "BLOW THE GENERAL'S COMMAND MAINFRAME",
		biome = .Citadel, boss = .None, width_tiles = 160, difficulty = 1.78, par_time = 125, default_seed = 498504,
	},
	{
		id = 34, mode = .Solo_Campaign, act = 3, level_in_act = 5, archetype = .Mini_Boss,
		code_name = "4-5: GOLIATH SIEGE", subtitle = "MINI-BOSS: SIEGE RAIL-CANNON GOLIATH",
		biome = .Citadel, boss = .Goliath_Railcannon, width_tiles = 152, difficulty = 1.82, par_time = 132, default_seed = 498505,
	},
	{
		id = 35, mode = .Solo_Campaign, act = 3, level_in_act = 6, archetype = .Tower_Assault,
		code_name = "4-6: OBSIDIAN SPIRES", subtitle = "VERTICAL FORTRESS TOWER CLIMB",
		biome = .Citadel, boss = .None, width_tiles = 162, difficulty = 1.86, par_time = 128, default_seed = 498506,
	},
	{
		id = 36, mode = .Solo_Campaign, act = 3, level_in_act = 7, archetype = .Night_Ambush,
		code_name = "4-7: BLOOD ECLIPSE", subtitle = "DARK CITADEL SNIPERS & SEARCHLIGHTS",
		biome = .Citadel, boss = .None, width_tiles = 162, difficulty = 1.90, par_time = 130, night_tint = true, default_seed = 498507,
	},
	{
		id = 37, mode = .Solo_Campaign, act = 3, level_in_act = 8, archetype = .Fuel_Depot,
		code_name = "4-8: DOOMSDAY ARMORY", subtitle = "DETONATE THE GENERAL'S WARHEAD VAULT",
		biome = .Citadel, boss = .None, width_tiles = 164, difficulty = 1.95, par_time = 126, default_seed = 498508,
	},
	{
		id = 38, mode = .Solo_Campaign, act = 3, level_in_act = 9, archetype = .Fortress_Gauntlet,
		code_name = "4-9: THE LAST STAND", subtitle = "SURVIVE THE GENERAL'S ROYAL GUARD",
		biome = .Citadel, boss = .None, width_tiles = 172, difficulty = 2.02, par_time = 140, default_seed = 498509,
	},
	{
		id = 39, mode = .Solo_Campaign, act = 3, level_in_act = 10, archetype = .Act_Boss,
		code_name = "4-10: BROCALYPSE NOW!", subtitle = "FINAL BOSS: OMEGA-MECH DREADNOUGHT",
		biome = .Citadel, boss = .Omega_Mech, width_tiles = 168, difficulty = 2.15, par_time = 165, default_seed = 498510,
	},

	// ========================================================================
	// ONLINE CO-OP RAIDS (indices 40..42 -> COOP_MISSION_OFFSET + 0..2)
	// ========================================================================
	{
		id = 40, mode = .Coop_Mission, act = -1, level_in_act = 1, archetype = .Fortress_Gauntlet,
		code_name = "CO-OP: TWIN CANYON", subtitle = "2-3P CO-OP - DUAL-ROUTE JUNGLE GUNTRUCK RAID",
		biome = .Jungle, boss = .Jungle_Guntruck, width_tiles = 160, difficulty = 1.60, par_time = 135, default_seed = 777001,
	},
	{
		id = 41, mode = .Coop_Mission, act = -1, level_in_act = 2, archetype = .Fuel_Depot,
		code_name = "CO-OP: BRIDGE OF NO RETURN", subtitle = "2-3P CO-OP - EXPLOSIVE VIPER GUNSHIP RAID",
		biome = .Refinery, boss = .Apocalypse_Gunship, width_tiles = 168, difficulty = 1.90, par_time = 145, default_seed = 777002,
	},
	{
		id = 42, mode = .Coop_Mission, act = -1, level_in_act = 3, archetype = .Act_Boss,
		code_name = "CO-OP: OMEGA-MECH RAID", subtitle = "2-3P CO-OP - MULTI-PHASE RAID BOSS",
		biome = .Citadel, boss = .Omega_Mech, width_tiles = 176, difficulty = 2.20, par_time = 165, default_seed = 777003,
	},
}

archetype_label :: proc(a: Mission_Archetype) -> string {
	switch a {
	case .Infiltration:      return "INFILTRATION"
	case .Outpost_Blitz:     return "OUTPOST BLITZ"
	case .POW_Rescue:        return "POW RESCUE"
	case .Radar_Sabotage:    return "RADAR SABOTAGE"
	case .Mini_Boss:         return "MINI-BOSS"
	case .Tower_Assault:     return "TOWER ASSAULT"
	case .Night_Ambush:      return "NIGHT AMBUSH"
	case .Fuel_Depot:        return "FUEL DEPOT"
	case .Fortress_Gauntlet: return "FORTRESS GAUNTLET"
	case .Act_Boss:          return "ACT FINAL BOSS"
	}
	return "ASSAULT"
}
