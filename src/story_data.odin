package main

// ============================================================================
// BROCALYPSE NOW — "OP: BRO-CLONE RECKONING" (40-Level + Epilogue Story Script)
// 13 Full 10-Second 3-Panel 2K Hi-Bit Comic Cutscenes (Major Campaign Milestones)
// + 28 Dynamic 7-Second Tactical Comic Intercom Mini-Cuts (All Other Levels)
// Pure 80s Action-Arcade English & Action-Movie Dark Humor!
// ============================================================================

STORY_COMIC_COUNT     :: 13
STORY_PORTRAIT_COUNT  :: 8
STORY_VO_COUNT        :: 23 // legacy enum count
STORY_BEATS_PER_SCENE :: 3
STORY_SCENE_COUNT     :: SOLO_LEVEL_COUNT + 1 // 0..39 = pre-level scenes, 40 = Final Victory Epilogue!
STORY_LINE_VO_COUNT   :: STORY_SCENE_COUNT * STORY_BEATS_PER_SCENE // 123 exact per-beat spoken dialogue WAVs!

Story_Portrait_Id :: enum u8 {
	General   = 0, // GENERAL IRONCLAW (Cyborg Dictator Villain)
	Commander = 1, // HQ COMMANDER
	Rambro    = 2, // RAMBRO
	Commando  = 3, // COMMANDO BRO
	Brode     = 4, // THE BRODE
	MacBrover = 5, // MACBROVER
	Ash       = 6, // ASH BROLLIAMS
	Snibro    = 7, // SNIBRO
}

Story_Vo_Id :: enum u8 {
	None             = 0,
	Act1_Start       = 1,
	Act1_Miniboss    = 2,
	Act1_Boss_Escape = 3,
	Act2_Start       = 4,
	Act2_Miniboss    = 5,
	Act2_Boss_Escape = 6,
	Act3_Start       = 7,
	Act3_Miniboss    = 8,
	Act3_Boss_Escape = 9,
	Act4_Start       = 10,
	Act4_Miniboss    = 11,
	Act4_Final_Boss  = 12,
	Epilogue_Victory = 13,
	Taunt_Gen_01     = 14,
	Taunt_Gen_02     = 15,
	Taunt_Gen_03     = 16,
	Taunt_Gen_04     = 17,
	Taunt_Gen_05     = 18,
	Taunt_Gen_06     = 19,
	Taunt_Ann_01     = 20,
	Taunt_Ann_02     = 21,
	Taunt_Ann_03     = 22,
	Taunt_Ann_04     = 23,
}

STORY_PORTRAIT_NAMES := [Story_Portrait_Id]string{
	.General   = "GENERAL IRONCLAW",
	.Commander = "HQ COMMANDER",
	.Rambro    = "RAMBRO",
	.Commando  = "COMMANDO BRO",
	.Brode     = "THE BRODE",
	.MacBrover = "MACBROVER",
	.Ash       = "ASH BROLLIAMS",
	.Snibro    = "SNIBRO",
}

STORY_PORTRAIT_PATHS := [Story_Portrait_Id]string{
	.General   = "assets/hibit_2k_story/portrait_general.png",
	.Commander = "assets/hibit_2k_story/portrait_commander.png",
	.Rambro    = "assets/hibit_2k_story/portrait_rambro.png",
	.Commando  = "assets/hibit_2k_story/portrait_commando.png",
	.Brode     = "assets/hibit_2k_story/portrait_brode.png",
	.MacBrover = "assets/hibit_2k_story/portrait_macbrover.png",
	.Ash       = "assets/hibit_2k_story/portrait_ash.png",
	.Snibro    = "assets/hibit_2k_story/portrait_snibro.png",
}

STORY_COMIC_PATHS := [STORY_COMIC_COUNT]string{
	0  = "assets/hibit_2k_story/comic_01_act1_start.png",
	1  = "assets/hibit_2k_story/comic_02_act1_miniboss.png",
	2  = "assets/hibit_2k_story/comic_03_act1_boss.png",
	3  = "assets/hibit_2k_story/comic_04_act2_start.png",
	4  = "assets/hibit_2k_story/comic_05_act2_miniboss.png",
	5  = "assets/hibit_2k_story/comic_06_act2_boss.png",
	6  = "assets/hibit_2k_story/comic_07_act3_start.png",
	7  = "assets/hibit_2k_story/comic_08_act3_miniboss.png",
	8  = "assets/hibit_2k_story/comic_09_act3_boss.png",
	9  = "assets/hibit_2k_story/comic_10_act4_start.png",
	10 = "assets/hibit_2k_story/comic_11_act4_miniboss.png",
	11 = "assets/hibit_2k_story/comic_12_act4_final_boss.png",
	12 = "assets/hibit_2k_story/comic_13_epilogue.png",
}

STORY_VO_PATHS := [Story_Vo_Id]string{
	.None             = "",
	.Act1_Start       = "assets/audio/vo/story/story_01_act1_start.wav",
	.Act1_Miniboss    = "assets/audio/vo/story/story_02_act1_miniboss.wav",
	.Act1_Boss_Escape = "assets/audio/vo/story/story_03_act1_boss_escape.wav",
	.Act2_Start       = "assets/audio/vo/story/story_04_act2_start.wav",
	.Act2_Miniboss    = "assets/audio/vo/story/story_05_act2_miniboss.wav",
	.Act2_Boss_Escape = "assets/audio/vo/story/story_06_act2_boss_escape.wav",
	.Act3_Start       = "assets/audio/vo/story/story_07_act3_start.wav",
	.Act3_Miniboss    = "assets/audio/vo/story/story_08_act3_miniboss.wav",
	.Act3_Boss_Escape = "assets/audio/vo/story/story_09_act3_boss_escape.wav",
	.Act4_Start       = "assets/audio/vo/story/story_10_act4_start.wav",
	.Act4_Miniboss    = "assets/audio/vo/story/story_11_act4_miniboss.wav",
	.Act4_Final_Boss  = "assets/audio/vo/story/story_12_act4_final_boss.wav",
	.Epilogue_Victory = "assets/audio/vo/story/story_13_epilogue_victory.wav",
	.Taunt_Gen_01     = "assets/audio/vo/story/story_taunt_gen_01.wav",
	.Taunt_Gen_02     = "assets/audio/vo/story/story_taunt_gen_02.wav",
	.Taunt_Gen_03     = "assets/audio/vo/story/story_taunt_gen_03.wav",
	.Taunt_Gen_04     = "assets/audio/vo/story/story_taunt_gen_04.wav",
	.Taunt_Gen_05     = "assets/audio/vo/story/story_taunt_gen_05.wav",
	.Taunt_Gen_06     = "assets/audio/vo/story/story_taunt_gen_06.wav",
	.Taunt_Ann_01     = "assets/audio/vo/story/story_taunt_ann_01.wav",
	.Taunt_Ann_02     = "assets/audio/vo/story/story_taunt_ann_02.wav",
	.Taunt_Ann_03     = "assets/audio/vo/story/story_taunt_ann_03.wav",
	.Taunt_Ann_04     = "assets/audio/vo/story/story_taunt_ann_04.wav",
}

Story_Beat :: struct {
	speaker:      Story_Portrait_Id,
	right_side:   bool,   // true = villain/right bubble, false = hero/HQ left bubble
	line:         string, // crisp 80s Action-Arcade dialogue with dark humor
	focus_x:      f32,    // normalized 0..1 focal point on 3-panel 2K comic page
	focus_y:      f32,
	zoom:         f32,    // camera zoom into the panel (1.0 = full page, 1.55 = tight panel closeup)
	shake:        f32,    // comic impact shake burst on beat entry
	flash:        bool,   // dramatic white/red comic impact flash
	sfx_boom:     bool,   // trigger punchy explosion/slam SFX on beat entry
}

Story_Scene_Def :: struct {
	phase_tag:    string, // e.g. "ACT 1 // PHASE 1: JUNGLE CAPTURE"
	title:        string,
	comic_idx:    i32,    // 0..12 for major 2K comic page, -1 for dynamic 2K portrait mini-cut
	duration:     f32,    // ~10.0s for major comics, ~7.2s for tactical mini-cuts
	vo:           Story_Vo_Id,
	music:        Music_Track,
	biome:        Biome,
	left_actor:   Story_Portrait_Id,
	right_actor:  Story_Portrait_Id,
	beats:        [3]Story_Beat,
}

// Helper panel focus presets for our 3-panel 16:9 2K Hi-Bit comic layouts:
// Panel 1 (left third):   focus (0.19, 0.50), zoom 1.58
// Panel 2 (center third): focus (0.50, 0.50), zoom 1.58
// Panel 3 (right third):  focus (0.81, 0.50), zoom 1.62

STORY_SCENES := [STORY_SCENE_COUNT]Story_Scene_Def{
	// ========================================================================
	// ACT 1: VIETNAM JUNGLE — PHASE 1: THE ABDUCTION OF FREEDOM
	// ========================================================================
	// 1-1 [MAJOR COMIC #1]
	0 = {
		phase_tag = "ACT 1 // PHASE 1: BRO-CLONE CONSPIRACY",
		title = "THE ABDUCTION OF FREEDOM",
		comic_idx = 0, duration = 10.2, vo = .Act1_Start, music = .Story_Briefing, biome = .Jungle,
		left_actor = .Commander, right_actor = .General,
		beats = {
			{speaker = .Commander, right_side = false, line = "RED ALERT! CYBORG GENERAL IRONCLAW KIDNAPPED HALF THE BRO SQUAD!", focus_x = 0.19, focus_y = 0.50, zoom = 1.58, shake = 8, flash = true},
			{speaker = .General,   right_side = true,  line = "MY EVIL CORP WILL HARVEST THEIR PURE TESTOSTERONE DNA FOR CLONES!", focus_x = 0.50, focus_y = 0.50, zoom = 1.58, shake = 6},
			{speaker = .Rambro,    right_side = false, line = "TIME TO DEPOSIT SOME LEAD INTO HIS CORPORATE RETIREMENT PLAN!", focus_x = 0.81, focus_y = 0.50, zoom = 1.62, shake = 12, flash = true, sfx_boom = true},
		},
	},
	// 1-2 [MINI-CUT]
	1 = {
		phase_tag = "ACT 1 // MISSION 1-2 INTEL",
		title = "CHECKPOINT CHARLIE",
		comic_idx = -1, duration = 7.2, vo = .Taunt_Ann_01, music = .Story_Briefing, biome = .Jungle,
		left_actor = .Commander, right_actor = .Commando,
		beats = {
			{speaker = .Commander, right_side = false, line = "HEAVY GUARD BOOTHS AHEAD. TRY TO BE SUBTLE, SOLDIER.", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 4},
			{speaker = .Commando,  right_side = true,  line = "MY BAZOOKA HAS ONLY TWO SETTINGS: LOUD AND SUBTERRANEAN.", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 8, sfx_boom = true},
			{speaker = .Commander, right_side = false, line = "FAIR ENOUGH. BILL THE PROPERTY DAMAGE TO IRONCLAW.", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 4},
		},
	},
	// 1-3 [MINI-CUT]
	2 = {
		phase_tag = "ACT 1 // MISSION 1-3 INTEL",
		title = "BAMBOO POW CAMP",
		comic_idx = -1, duration = 7.2, vo = .Taunt_Ann_02, music = .Story_Briefing, biome = .Jungle,
		left_actor = .Rambro, right_actor = .General,
		beats = {
			{speaker = .General, right_side = true,  line = "THOSE BAMBOO CAGES ARE CERTIFIED 100% ECO-FRIENDLY PRISONS!", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 4},
			{speaker = .Rambro,  right_side = false, line = "COOL. I AM ABOUT TO RECYCLE YOUR ENTIRE VILLAGE INTO SAWDUST.", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 8, sfx_boom = true},
			{speaker = .General, right_side = true,  line = "MY HR DEPARTMENT WILL HEAR ABOUT THIS!!", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 5},
		},
	},
	// 1-4 [MINI-CUT]
	3 = {
		phase_tag = "ACT 1 // MISSION 1-4 INTEL",
		title = "SAIGON SIGNAL",
		comic_idx = -1, duration = 7.2, vo = .Taunt_Ann_03, music = .Story_Briefing, biome = .Jungle,
		left_actor = .Commander, right_actor = .MacBrover,
		beats = {
			{speaker = .Commander, right_side = false, line = "IRONCLAW IS STREAMING STOLEN BRO DNA OVER THAT RADAR CORE!", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 4},
			{speaker = .MacBrover, right_side = true,  line = "GOOD NEWS: I BUILT A BOMB OUT OF A TURKEY AND THREE PAPERCLIPS.", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 7},
			{speaker = .Commander, right_side = false, line = "THAT VIOLATES FOUR GENEVA CONVENTIONS. PROCEED IMMEDIATELY!", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 6, sfx_boom = true},
		},
	},
	// 1-5 [MAJOR COMIC #2 — ACT 1 MINI-BOSS]
	4 = {
		phase_tag = "ACT 1 // MINI-BOSS SHOWDOWN",
		title = "IRON BOAR AMBUSH",
		comic_idx = 1, duration = 10.0, vo = .Act1_Miniboss, music = .Story_Villain, biome = .Jungle,
		left_actor = .Rambro, right_actor = .General,
		beats = {
			{speaker = .General, right_side = true,  line = "FOOLISH BROS! YOU ACTUALLY THOUGHT YOU COULD CRASH MY CONVOY?", focus_x = 0.19, focus_y = 0.50, zoom = 1.58, shake = 8, flash = true},
			{speaker = .General, right_side = true,  line = "MEET IRON BOAR! EIGHT TONS OF ARMORED TWIN-TURRET ROAD RAGE!", focus_x = 0.50, focus_y = 0.50, zoom = 1.60, shake = 10, sfx_boom = true},
			{speaker = .Rambro,  right_side = false, line = "NICE TRUCK. SHAME ABOUT ITS EXTENDED WARRANTY.", focus_x = 0.81, focus_y = 0.50, zoom = 1.62, shake = 9, flash = true},
		},
	},
	// 1-6 [MINI-CUT]
	5 = {
		phase_tag = "ACT 1 // MISSION 1-6 INTEL",
		title = "WATCHTOWER RIDGE",
		comic_idx = -1, duration = 7.0, vo = .Taunt_Gen_02, music = .Story_Briefing, biome = .Jungle,
		left_actor = .Brode, right_actor = .General,
		beats = {
			{speaker = .General, right_side = true,  line = "STOP BLOWING UP MY EXPENSIVE WATCHTOWERS, YOU MANIACS!", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 6},
			{speaker = .Brode,   right_side = false, line = "I PROMISE NOT TO BLOW THEM UP. I WILL JUST SLICE THEM IN HALF.", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 7},
			{speaker = .General, right_side = true,  line = "THAT IS EVEN WORSE FOR MY QUARTERLY BUDGET!!", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 6, sfx_boom = true},
		},
	},
	// 1-7 [MINI-CUT]
	6 = {
		phase_tag = "ACT 1 // MISSION 1-7 INTEL",
		title = "NIGHT SEARCHLIGHT",
		comic_idx = -1, duration = 7.0, vo = .Taunt_Ann_04, music = .Story_Briefing, biome = .Jungle,
		left_actor = .Snibro, right_actor = .General,
		beats = {
			{speaker = .General, right_side = true,  line = "HA! GOOD LUCK SEEING MY SNIPERS IN PITCH BLACK DARKNESS!", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 4},
			{speaker = .Snibro,  right_side = false, line = "GENIUS IDEA PUTTING GIANT GLOWING RED LASERS ON THEIR RIFLES.", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 6},
			{speaker = .General, right_side = true,  line = "IT LOOKED COOL IN THE CATALOG, OKAY?!", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 5},
		},
	},
	// 1-8 [MINI-CUT]
	7 = {
		phase_tag = "ACT 1 // MISSION 1-8 INTEL",
		title = "NAPALM VALLEY",
		comic_idx = -1, duration = 7.0, vo = .Taunt_Gen_05, music = .Story_Briefing, biome = .Jungle,
		left_actor = .Ash, right_actor = .General,
		beats = {
			{speaker = .Ash,     right_side = false, line = "WHOA! FOUR HUNDRED RED BARRELS STACKED NEXT TO A CAMPFIRE?", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 5},
			{speaker = .General, right_side = true,  line = "PLEASE DO NOT SHOOT THOSE. MY INSURANCE WILL NOT PAY OUT!", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 6},
			{speaker = .Ash,     right_side = false, line = "GROOVY. TIME TO FILE A CLAIM WITH MY BOOMSTICK.", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 9, sfx_boom = true},
		},
	},
	// 1-9 [MINI-CUT]
	8 = {
		phase_tag = "ACT 1 // MISSION 1-9 INTEL",
		title = "RIVER STRONGHOLD",
		comic_idx = -1, duration = 7.0, vo = .Taunt_Gen_01, music = .Story_Villain, biome = .Jungle,
		left_actor = .Commander, right_actor = .General,
		beats = {
			{speaker = .Commander, right_side = false, line = "WE CORNERED IRONCLAW AT THE RIVER HELIPAD! MOVE IN!", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 5},
			{speaker = .General,   right_side = true,  line = "TOO LATE! MY CAPTIVE BROS ARE ALREADY PACKED FOR SKI SEASON!", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 7},
			{speaker = .Commander, right_side = false, line = "HE IS TAKING THEM NORTH! BREACH THAT GARRISON NOW!", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 6, sfx_boom = true},
		},
	},
	// 1-10 [MAJOR COMIC #3 — ACT 1 BOSS & PHASE 1 ESCAPE]
	9 = {
		phase_tag = "ACT 1 FINALE // PHASE 1 ESCAPE",
		title = "VIPER SKY ASSAULT",
		comic_idx = 2, duration = 10.2, vo = .Act1_Boss_Escape, music = .Story_Villain, biome = .Jungle,
		left_actor = .Rambro, right_actor = .General,
		beats = {
			{speaker = .General, right_side = true,  line = "CURSE YOU! THE DNA CARGO IS AIRBORNE — NEXT STOP, IRON PEAK!", focus_x = 0.19, focus_y = 0.50, zoom = 1.58, shake = 8, flash = true},
			{speaker = .General, right_side = true,  line = "VIPER WAR-CHOPPER! SHRED THESE JUNGLE RATS WHILE I ESCAPE!", focus_x = 0.50, focus_y = 0.50, zoom = 1.60, shake = 10, sfx_boom = true},
			{speaker = .Rambro,  right_side = false, line = "PHASE ONE ENDS HERE. BRING DOWN THAT CHOPPER AND PACK A PARKA!", focus_x = 0.81, focus_y = 0.50, zoom = 1.62, shake = 11, flash = true},
		},
	},

	// ========================================================================
	// ACT 2: IRON PEAK — PHASE 2: THE CRYO-CLONE VAULT
	// ========================================================================
	// 2-1 [MAJOR COMIC #4 — ACT 2 START]
	10 = {
		phase_tag = "ACT 2 // PHASE 2: CRYO-CLONE VAULT",
		title = "COLD STORAGE BROS",
		comic_idx = 3, duration = 10.2, vo = .Act2_Start, music = .Story_Arctic, biome = .Mountain,
		left_actor = .Commander, right_actor = .General,
		beats = {
			{speaker = .Commander, right_side = false, line = "WELCOME TO IRON PEAK! ZERO JUNGLE GRUNTS LEFT — ALL ARCTIC ELITES!", focus_x = 0.19, focus_y = 0.50, zoom = 1.58, shake = 7, flash = true},
			{speaker = .General,   right_side = true,  line = "YOUR HEROES ARE FROZEN LIKE POPSICLES! MEET MY CRYO TROOPERS!", focus_x = 0.50, focus_y = 0.50, zoom = 1.58, shake = 8},
			{speaker = .Commando,  right_side = false, line = "ICE TO SEE YOU, IRONCLAW. TIME TO THAW OUT SOME DEMOCRACY!", focus_x = 0.81, focus_y = 0.50, zoom = 1.62, shake = 10, flash = true, sfx_boom = true},
		},
	},
	// 2-2 [MINI-CUT]
	11 = {
		phase_tag = "ACT 2 // MISSION 2-2 INTEL",
		title = "FROST PILLBOXES",
		comic_idx = -1, duration = 7.0, vo = .Taunt_Ann_01, music = .Story_Arctic, biome = .Mountain,
		left_actor = .Commander, right_actor = .Ash,
		beats = {
			{speaker = .Commander, right_side = false, line = "WATCH OUT FOR CRYO JUGGERNAUTS! ONE HIT FREEZES YOUR BOOTS!", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 5},
			{speaker = .Ash,       right_side = true,  line = "I BROUGHT MOLOTOVS AND A CHAINSAW. I AM MY OWN SPACE HEATER.", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 7, sfx_boom = true},
			{speaker = .Commander, right_side = false, line = "MELT THOSE BUNKERS DOWN TO BEDROCK, SOLDIER.", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 4},
		},
	},
	// 2-3 [MINI-CUT]
	12 = {
		phase_tag = "ACT 2 // MISSION 2-3 INTEL",
		title = "GULAG BREAKOUT",
		comic_idx = -1, duration = 7.0, vo = .Taunt_Ann_02, music = .Story_Arctic, biome = .Mountain,
		left_actor = .MacBrover, right_actor = .General,
		beats = {
			{speaker = .General,   right_side = true,  line = "NOBODY ESCAPES MY ALPINE GULAG! ALSO WE HAVE SKI SAPPERS!", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 5},
			{speaker = .MacBrover, right_side = false, line = "SUICIDE BOMBERS ON ROCKET SKIS? WHO PASSED YOUR SAFETY AUDIT?!", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 7},
			{speaker = .General,   right_side = true,  line = "I FIRED THE SAFETY AUDITOR! OUT OF A CANNON!", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 8, sfx_boom = true},
		},
	},
	// 2-4 [MINI-CUT]
	13 = {
		phase_tag = "ACT 2 // MISSION 2-4 INTEL",
		title = "SUMMIT RADAR",
		comic_idx = -1, duration = 7.0, vo = .Taunt_Gen_04, music = .Story_Arctic, biome = .Mountain,
		left_actor = .Snibro, right_actor = .General,
		beats = {
			{speaker = .General, right_side = true,  line = "YOU CALL THAT STEALTH?! YOU BLEW UP HALF THE MOUNTAIN!", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 7, sfx_boom = true},
			{speaker = .Snibro,  right_side = false, line = "NOBODY CAN SPOT YOU IF THERE IS NO MOUNTAIN LEFT TO STAND ON.", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 5},
			{speaker = .General, right_side = true,  line = "RELEASE THE ARCTIC CYBER-WOLVES! BITE THEIR FACES OFF!", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 6},
		},
	},
	// 2-5 [MAJOR COMIC #5 — ACT 2 MINI-BOSS]
	14 = {
		phase_tag = "ACT 2 // MINI-BOSS SHOWDOWN",
		title = "IRONCLAD PASS",
		comic_idx = 4, duration = 10.0, vo = .Act2_Miniboss, music = .Story_Villain, biome = .Mountain,
		left_actor = .Commando, right_actor = .General,
		beats = {
			{speaker = .General,  right_side = true,  line = "ENJOY THE FROSTBITE, MEATHEADS! YOU ARE OUT OF SNOWBALLS!", focus_x = 0.19, focus_y = 0.50, zoom = 1.58, shake = 7, flash = true},
			{speaker = .General,  right_side = true,  line = "IRONCLAD TANK MK-IV! TURN THESE HEROES INTO FROZEN ROADKILL!", focus_x = 0.50, focus_y = 0.50, zoom = 1.60, shake = 11, sfx_boom = true},
			{speaker = .Commando, right_side = false, line = "BIG TANK. BIGGER CRATER. LET US SEE IF IT CAN SWIM IN GRAVEL!", focus_x = 0.81, focus_y = 0.50, zoom = 1.62, shake = 10, flash = true},
		},
	},
	// 2-6 [MINI-CUT]
	15 = {
		phase_tag = "ACT 2 // MISSION 2-6 INTEL",
		title = "GLACIER SPIRES",
		comic_idx = -1, duration = 7.0, vo = .Taunt_Gen_03, music = .Story_Arctic, biome = .Mountain,
		left_actor = .Brode, right_actor = .General,
		beats = {
			{speaker = .General, right_side = true,  line = "ALPINE SNIPERS! SHOOT THEM! AND CANCEL MY DENTAL APPOINTMENT!", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 6},
			{speaker = .Brode,   right_side = false, line = "DON'T WORRY, GENERAL. I WILL DEFLECT YOUR BULLETS BACK FOR FREE.", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 6},
			{speaker = .General, right_side = true,  line = "WHO BRINGS A KATANA TO AN ARCTIC BLIZZARD?!", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 5},
		},
	},
	// 2-7 [MINI-CUT]
	16 = {
		phase_tag = "ACT 2 // MISSION 2-7 INTEL",
		title = "BLIZZARD BLACKOUT",
		comic_idx = -1, duration = 7.0, vo = .Taunt_Ann_04, music = .Story_Arctic, biome = .Mountain,
		left_actor = .Commander, right_actor = .Rambro,
		beats = {
			{speaker = .Commander, right_side = false, line = "MINUS FORTY DEGREES! ARCTIC WOLVES AND SEARCHLIGHTS EVERYWHERE!", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 5},
			{speaker = .Rambro,    right_side = true,  line = "GOOD THING MY SLEEVELESS TANK TOP IS POWERED BY PURE RAGE.", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 7, sfx_boom = true},
			{speaker = .Commander, right_side = false, line = "MEDIC SAYS YOU HAVE HYPOTHERMIA. KEEP SHOOTING ANYWAY.", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 4},
		},
	},
	// 2-8 [MINI-CUT]
	17 = {
		phase_tag = "ACT 2 // MISSION 2-8 INTEL",
		title = "AVALANCHE DEPOT",
		comic_idx = -1, duration = 7.0, vo = .Taunt_Ann_03, music = .Story_Arctic, biome = .Mountain,
		left_actor = .MacBrover, right_actor = .General,
		beats = {
			{speaker = .MacBrover, right_side = false, line = "A MOUNTAIN MUNITIONS CACHE BUILT ON AN UNSTABLE GLACIER!", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 5},
			{speaker = .General,   right_side = true,  line = "DO NOT EVEN SNEEZE NEAR THOSE TNT CRATES, YOU LUNATIC!", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 6},
			{speaker = .MacBrover, right_side = false, line = "ACHOO. OOPS, THAT WAS STICKY DYNAMITE.", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 9, sfx_boom = true},
		},
	},
	// 2-9 [MINI-CUT]
	18 = {
		phase_tag = "ACT 2 // MISSION 2-9 INTEL",
		title = "IRON WALL BREACH",
		comic_idx = -1, duration = 7.0, vo = .Taunt_Gen_02, music = .Story_Villain, biome = .Mountain,
		left_actor = .Commander, right_actor = .General,
		beats = {
			{speaker = .Commander, right_side = false, line = "THE CRYO VAULT CORE IS RIGHT PAST THIS ALPINE FORTRESS!", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 5},
			{speaker = .General,   right_side = true,  line = "HAHA! TOO SLOW! MY CLONES JUST GRADUATED TO LIQUID FUEL!", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 6},
			{speaker = .Commander, right_side = false, line = "SMASH THE IRON WALL AND STOP THAT MADMAN!", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 7, sfx_boom = true},
		},
	},
	// 2-10 [MAJOR COMIC #6 — ACT 2 BOSS & PHASE 2 ESCAPE]
	19 = {
		phase_tag = "ACT 2 FINALE // PHASE 2 ESCAPE",
		title = "AVALANCHE PEAK",
		comic_idx = 5, duration = 10.2, vo = .Act2_Boss_Escape, music = .Story_Villain, biome = .Mountain,
		left_actor = .Commando, right_actor = .General,
		beats = {
			{speaker = .General,  right_side = true,  line = "MY CRYO VAULT! NO MATTER — MY CLONE ARMY HEADS TO THE OIL RIGS!", focus_x = 0.19, focus_y = 0.50, zoom = 1.58, shake = 8, flash = true},
			{speaker = .General,  right_side = true,  line = "UNLEASH GLACIER DRILL-MECH AVALANCHE! DRILL THEM INTO POWDER!", focus_x = 0.50, focus_y = 0.50, zoom = 1.60, shake = 12, sfx_boom = true},
			{speaker = .Commando, right_side = false, line = "PHASE TWO CRUSHED! SCRAP THAT DRILL-MECH — NEXT STOP, THE HARBOR!", focus_x = 0.81, focus_y = 0.50, zoom = 1.62, shake = 10, flash = true},
		},
	},

	// ========================================================================
	// ACT 3: MIDNIGHT REFINERY — PHASE 3: BLACK GOLD & NAPALM
	// ========================================================================
	// 3-1 [MAJOR COMIC #7 — ACT 3 START]
	20 = {
		phase_tag = "ACT 3 // PHASE 3: FUEL FOR THE CLONES",
		title = "BLACK GOLD & NAPALM",
		comic_idx = 6, duration = 10.2, vo = .Act3_Start, music = .Story_Inferno, biome = .Refinery,
		left_actor = .Commander, right_actor = .General,
		beats = {
			{speaker = .Commander, right_side = false, line = "MIDNIGHT REFINERY! IRONCLAW IS PUMPING NAPALM FOR HIS CLONE ARMY!", focus_x = 0.19, focus_y = 0.50, zoom = 1.58, shake = 7, flash = true},
			{speaker = .General,   right_side = true,  line = "NO MORE SNOWMEN! SAY HELLO TO PYRO FLAMERS AND SAWBLADE DRONES!", focus_x = 0.50, focus_y = 0.50, zoom = 1.58, shake = 8},
			{speaker = .Ash,       right_side = false, line = "AN ENTIRE OIL RIG MADE OF FLAMMABLE FUEL? DO NOT MIND IF I DO!", focus_x = 0.81, focus_y = 0.50, zoom = 1.62, shake = 11, flash = true, sfx_boom = true},
		},
	},
	// 3-2 [MINI-CUT]
	21 = {
		phase_tag = "ACT 3 // MISSION 3-2 INTEL",
		title = "PIPELINE BLITZ",
		comic_idx = -1, duration = 7.0, vo = .Taunt_Ann_01, music = .Story_Inferno, biome = .Refinery,
		left_actor = .Commander, right_actor = .Rambro,
		beats = {
			{speaker = .Commander, right_side = false, line = "DOCK BRUISERS PACK SHOTGUNS AND FLYING SAWBLADE DRONES OVERHEAD!", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 5},
			{speaker = .Rambro,    right_side = true,  line = "FLYING CHAINSAWS? SOUNDS LIKE TUESDAY IN THE BRO SQUAD.", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 7},
			{speaker = .Commander, right_side = false, line = "WATCH THE SKY AND LEAVE ZERO PIPELINES INTACT!", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 6, sfx_boom = true},
		},
	},
	// 3-3 [MINI-CUT]
	22 = {
		phase_tag = "ACT 3 // MISSION 3-3 INTEL",
		title = "DRYDOCK PRISON",
		comic_idx = -1, duration = 7.0, vo = .Taunt_Ann_02, music = .Story_Inferno, biome = .Refinery,
		left_actor = .Brode, right_actor = .General,
		beats = {
			{speaker = .General, right_side = true,  line = "YOUR CAPTIVE BROS ARE NOW WORKING UNPAID OVERTIME ON MY DOCKS!", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 5},
			{speaker = .Brode,   right_side = false, line = "UNPAID OVERTIME? NOW THIS IS TRULY PERSONAL.", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 7},
			{speaker = .General, right_side = true,  line = "PYRO FLAMERS! ROAST THE UNION REPRESENTATIVE!", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 8, sfx_boom = true},
		},
	},
	// 3-4 [MINI-CUT]
	23 = {
		phase_tag = "ACT 3 // MISSION 3-4 INTEL",
		title = "REACTOR CONTROL",
		comic_idx = -1, duration = 7.0, vo = .Taunt_Ann_03, music = .Story_Inferno, biome = .Refinery,
		left_actor = .Commander, right_actor = .MacBrover,
		beats = {
			{speaker = .Commander, right_side = false, line = "BLOW THE REFINERY REACTOR CORE TO STARVE IRONCLAW'S FLEET!", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 5},
			{speaker = .MacBrover, right_side = true,  line = "WARNING: BLOWING THAT REACTOR MAY CAUSE MINOR ENVIRONMENTAL FINES.", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 6},
			{speaker = .Commander, right_side = false, line = "WE WILL PAY IT IN FREEDOM. DETONATE EVERYTHING!", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 8, sfx_boom = true},
		},
	},
	// 3-5 [MAJOR COMIC #8 — ACT 3 MINI-BOSS]
	24 = {
		phase_tag = "ACT 3 // MINI-BOSS SHOWDOWN",
		title = "HARBOR BARBECUE",
		comic_idx = 7, duration = 10.0, vo = .Act3_Miniboss, music = .Story_Villain, biome = .Refinery,
		left_actor = .Ash, right_actor = .General,
		beats = {
			{speaker = .General, right_side = true,  line = "WELCOME TO MY HARBOR BARBECUE! HOPE YOU LIKE EXTRA CRISPY!", focus_x = 0.19, focus_y = 0.50, zoom = 1.58, shake = 8, flash = true},
			{speaker = .General, right_side = true,  line = "FLAME-BARGE DESTROYER! TORCH EVERY LAST SQUARE INCH OF THIS PIER!", focus_x = 0.50, focus_y = 0.50, zoom = 1.60, shake = 11, sfx_boom = true},
			{speaker = .Ash,     right_side = false, line = "FIGHT FIRE WITH SHOTGUNS AND CHAINSAWS. LET US COOK!", focus_x = 0.81, focus_y = 0.50, zoom = 1.62, shake = 10, flash = true},
		},
	},
	// 3-6 [MINI-CUT]
	25 = {
		phase_tag = "ACT 3 // MISSION 3-6 INTEL",
		title = "DERRICK TOWERS",
		comic_idx = -1, duration = 7.0, vo = .Taunt_Gen_05, music = .Story_Inferno, biome = .Refinery,
		left_actor = .Snibro, right_actor = .General,
		beats = {
			{speaker = .General, right_side = true,  line = "MY OIL DERRICKS ARE FORTY FEET HIGH AND GUARDED BY THERMAL SNIPERS!", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 5},
			{speaker = .Snibro,  right_side = false, line = "TALLER TOWERS JUST MEAN FUNNIER FALLS WHEN I SHOOT THE SUPPORTS.", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 7, sfx_boom = true},
			{speaker = .General, right_side = true,  line = "SOMEONE GET MY LAWYER ON THE RADIO!!", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 6},
		},
	},
	// 3-7 [MINI-CUT]
	26 = {
		phase_tag = "ACT 3 // MISSION 3-7 INTEL",
		title = "BLACKOUT RIG",
		comic_idx = -1, duration = 7.0, vo = .Taunt_Ann_04, music = .Story_Inferno, biome = .Refinery,
		left_actor = .Commander, right_actor = .Commando,
		beats = {
			{speaker = .Commander, right_side = false, line = "POWER GRID IS DOWN! ONLY MUZZLE FLASHES AND NAPALM LIGHT THE WAY!", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 5},
			{speaker = .Commando,  right_side = true,  line = "EXCELLENT. MY HOMING ROCKETS DO NOT NEED NIGHT VISION.", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 8, sfx_boom = true},
			{speaker = .Commander, right_side = false, line = "LIGHT UP THE HARBOR LIKE THE FOURTH OF JULY!", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 5},
		},
	},
	// 3-8 [MINI-CUT]
	27 = {
		phase_tag = "ACT 3 // MISSION 3-8 INTEL",
		title = "CRUDE INFERNO",
		comic_idx = -1, duration = 7.0, vo = .Taunt_Gen_02, music = .Story_Inferno, biome = .Refinery,
		left_actor = .Rambro, right_actor = .General,
		beats = {
			{speaker = .General, right_side = true,  line = "THAT STORAGE YARD HOLDS TEN MILLION DOLLARS OF PURE NAPALM!", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 6},
			{speaker = .Rambro,  right_side = false, line = "SOUNDS LIKE A TEN MILLION DOLLAR FIREWORK SHOW TO ME.", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 9, sfx_boom = true},
			{speaker = .General, right_side = true,  line = "MY SHAREHOLDERS ARE GOING TO SKIN ME ALIVE!!", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 6},
		},
	},
	// 3-9 [MINI-CUT]
	28 = {
		phase_tag = "ACT 3 // MISSION 3-9 INTEL",
		title = "STEEL BREAKWATER",
		comic_idx = -1, duration = 7.0, vo = .Taunt_Gen_06, music = .Story_Villain, biome = .Refinery,
		left_actor = .Commander, right_actor = .General,
		beats = {
			{speaker = .Commander, right_side = false, line = "THE HARBOR IS IN FLAMES! IRONCLAW IS LAUNCHING HIS FLAGSHIP!", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 6},
			{speaker = .General,   right_side = true,  line = "MORE DRONES! MORE NAPALM! NOBODY TOUCHES MY SKY DECK!", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 7, sfx_boom = true},
			{speaker = .Commander, right_side = false, line = "PUNCH THROUGH THE BREAKWATER — HE HAS NOWHERE LEFT TO RUN!", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 5},
		},
	},
	// 3-10 [MAJOR COMIC #9 — ACT 3 BOSS & PHASE 3 ESCAPE]
	29 = {
		phase_tag = "ACT 3 FINALE // PHASE 3 ESCAPE",
		title = "FALL OF THE OIL RIG",
		comic_idx = 8, duration = 10.2, vo = .Act3_Boss_Escape, music = .Story_Villain, biome = .Refinery,
		left_actor = .Ash, right_actor = .General,
		beats = {
			{speaker = .General, right_side = true,  line = "MY GLORIOUS OIL RIG! FINE — I RETREAT TO MY VOLCANIC CITADEL!", focus_x = 0.19, focus_y = 0.50, zoom = 1.58, shake = 8, flash = true},
			{speaker = .General, right_side = true,  line = "APOCALYPSE GUNSHIP MK-II! FLATTEN THESE FLEAS BEFORE I REACH THE LAVA!", focus_x = 0.50, focus_y = 0.50, zoom = 1.60, shake = 12, sfx_boom = true},
			{speaker = .Ash,     right_side = false, line = "PHASE THREE DONE! DROP THAT GUNSHIP — WE ARE GOING VOLCANO HUNTING!", focus_x = 0.81, focus_y = 0.50, zoom = 1.62, shake = 11, flash = true},
		},
	},

	// ========================================================================
	// ACT 4: GENERAL'S CITADEL — PHASE 4: PROJECT OMEGA & FINAL BOSS
	// ========================================================================
	// 4-1 [MAJOR COMIC #10 — ACT 4 START]
	30 = {
		phase_tag = "FINAL ACT // PHASE 4: PROJECT OMEGA",
		title = "GATES OF THE CITADEL",
		comic_idx = 9, duration = 10.2, vo = .Act4_Start, music = .Story_Inferno, biome = .Citadel,
		left_actor = .Commander, right_actor = .General,
		beats = {
			{speaker = .Commander, right_side = false, line = "THE VOLCANIC CITADEL! IRONCLAW'S EVIL CLONE FACTORY IS ONLINE!", focus_x = 0.19, focus_y = 0.50, zoom = 1.58, shake = 8, flash = true},
			{speaker = .General,   right_side = true,  line = "BEHOLD CYBER COMMANDOS, PLASMA TERMINATORS, AND HELLHOUND MECHS!", focus_x = 0.50, focus_y = 0.50, zoom = 1.58, shake = 9},
			{speaker = .Rambro,    right_side = false, line = "CHEAP KNOCKOFF CLONES NEVER BEAT THE ORIGINALS. LOCK AND LOAD!", focus_x = 0.81, focus_y = 0.50, zoom = 1.62, shake = 12, flash = true, sfx_boom = true},
		},
	},
	// 4-2 [MINI-CUT]
	31 = {
		phase_tag = "ACT 4 // MISSION 4-2 INTEL",
		title = "CRIMSON BASTION",
		comic_idx = -1, duration = 7.0, vo = .Taunt_Gen_06, music = .Story_Inferno, biome = .Citadel,
		left_actor = .Commando, right_actor = .General,
		beats = {
			{speaker = .General,  right_side = true,  line = "MY PLASMA TERMINATORS VAPORIZE COVER IN ONE SHOT! SURRENDER!", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 6},
			{speaker = .Commando, right_side = false, line = "COVER IS FOR COWARDS. REAL BROS FACE-TANK WITH ROCKETS.", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 8, sfx_boom = true},
			{speaker = .General,  right_side = true,  line = "HOW ARE YOU STILL ALIVE?!", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 5},
		},
	},
	// 4-3 [MINI-CUT]
	32 = {
		phase_tag = "ACT 4 // MISSION 4-3 INTEL",
		title = "DUNGEON OF FREEDOM",
		comic_idx = -1, duration = 7.0, vo = .Taunt_Ann_02, music = .Story_Inferno, biome = .Citadel,
		left_actor = .Rambro, right_actor = .Commander,
		beats = {
			{speaker = .Commander, right_side = false, line = "LAST BATCH OF CAPTIVE BROS IS HELD DEEP IN THE LAVA DUNGEONS!", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 5},
			{speaker = .Rambro,    right_side = true,  line = "NOBODY LOCKS MY SQUAD IN A VOLCANO WITHOUT A RETURN RECEIPT.", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 7, sfx_boom = true},
			{speaker = .Commander, right_side = false, line = "SMASH EVERY CAGE AND BRING EVERY BRO HOME!", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 5},
		},
	},
	// 4-4 [MINI-CUT]
	33 = {
		phase_tag = "ACT 4 // MISSION 4-4 INTEL",
		title = "WAR ROOM CORE",
		comic_idx = -1, duration = 7.0, vo = .Taunt_Ann_03, music = .Story_Inferno, biome = .Citadel,
		left_actor = .MacBrover, right_actor = .General,
		beats = {
			{speaker = .MacBrover, right_side = false, line = "FOUND IRONCLAW'S CLONING MAINFRAME! PASSWORD WAS 'EVIL123'!", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 5},
			{speaker = .General,   right_side = true,  line = "HEY! IT IS HARD TO REMEMBER PASSWORDS WHEN YOU ARE BUSY CONQUERING!", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 6},
			{speaker = .MacBrover, right_side = false, line = "DELETING YOUR DATABASE WITH TEN POUNDS OF C4 RIGHT NOW.", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 9, sfx_boom = true},
		},
	},
	// 4-5 [MAJOR COMIC #11 — ACT 4 MINI-BOSS]
	34 = {
		phase_tag = "ACT 4 // MINI-BOSS SHOWDOWN",
		title = "GOLIATH VAPORIZER",
		comic_idx = 10, duration = 10.0, vo = .Act4_Miniboss, music = .Story_Villain, biome = .Citadel,
		left_actor = .Snibro, right_actor = .General,
		beats = {
			{speaker = .General, right_side = true,  line = "IMPOSSIBLE! NOBODY BREACHES MY VOLCANO AND LIVES TO BRAG!", focus_x = 0.19, focus_y = 0.50, zoom = 1.58, shake = 9, flash = true},
			{speaker = .General, right_side = true,  line = "SIEGE RAIL-CANNON GOLIATH! VAPORIZE THESE PESTS INTO STARDUST!", focus_x = 0.50, focus_y = 0.50, zoom = 1.60, shake = 12, sfx_boom = true},
			{speaker = .Snibro,  right_side = false, line = "CUTE RAILGUN. CALLING IN AN ORBITAL AIRSTRIKE ON ITS FOREHEAD.", focus_x = 0.81, focus_y = 0.50, zoom = 1.62, shake = 11, flash = true},
		},
	},
	// 4-6 [MINI-CUT]
	35 = {
		phase_tag = "ACT 4 // MISSION 4-6 INTEL",
		title = "OBSIDIAN SPIRES",
		comic_idx = -1, duration = 7.0, vo = .Taunt_Gen_03, music = .Story_Inferno, biome = .Citadel,
		left_actor = .Brode, right_actor = .General,
		beats = {
			{speaker = .General, right_side = true,  line = "MY RAILGUN SNIPERS SHOOT STRAIGHT THROUGH SOLID WALLS! GOOD LUCK!", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 6},
			{speaker = .Brode,   right_side = false, line = "WALLS ONLY SLOW ME DOWN ANYWAY. DASH-SLASH ENGAGED.", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 8, sfx_boom = true},
			{speaker = .General, right_side = true,  line = "STOP MOVING SO FAST, MY CYBORG EYE IS GETTING DIZZY!!", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 5},
		},
	},
	// 4-7 [MINI-CUT]
	36 = {
		phase_tag = "ACT 4 // MISSION 4-7 INTEL",
		title = "BLOOD ECLIPSE",
		comic_idx = -1, duration = 7.0, vo = .Taunt_Ann_04, music = .Story_Inferno, biome = .Citadel,
		left_actor = .Ash, right_actor = .General,
		beats = {
			{speaker = .General, right_side = true,  line = "DARKNESS FALLS! LAVA KAMIKAZE DROIDS AND HELLHOUNDS — ATTACK!", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 6},
			{speaker = .Ash,     right_side = false, line = "ROBOT DOGS AND SUICIDE TOASTERS? MY CHAINSAW IS HUNGRY.", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 8, sfx_boom = true},
			{speaker = .General, right_side = true,  line = "THOSE TOASTERS COST TWO MILLION DOLLARS EACH!!", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 6},
		},
	},
	// 4-8 [MINI-CUT]
	37 = {
		phase_tag = "ACT 4 // MISSION 4-8 INTEL",
		title = "MAGMA ARMORY",
		comic_idx = -1, duration = 7.0, vo = .Taunt_Gen_05, music = .Story_Inferno, biome = .Citadel,
		left_actor = .Commando, right_actor = .General,
		beats = {
			{speaker = .Commando, right_side = false, line = "FOUND YOUR SECRET WARHEAD VAULT, IRONCLAW! NICE DECOR!", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 5},
			{speaker = .General,  right_side = true,  line = "WAIT! IF YOU BLOW THAT ARMORY THE ENTIRE VOLCANO WILL ERUPT!", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 7},
			{speaker = .Commando, right_side = false, line = "PROMISE? BECAUSE THAT WOULD MAKE AN AWESOME FINALE!", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 9, sfx_boom = true},
		},
	},
	// 4-9 [MINI-CUT]
	38 = {
		phase_tag = "ACT 4 // MISSION 4-9 INTEL",
		title = "DREADNOUGHT GATE",
		comic_idx = -1, duration = 7.2, vo = .Taunt_Gen_06, music = .Story_Villain, biome = .Citadel,
		left_actor = .Commander, right_actor = .General,
		beats = {
			{speaker = .Commander, right_side = false, line = "THIS IS IT! ONE LAST GARRISON BEFORE IRONCLAW'S THRONE CRATER!", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 6},
			{speaker = .General,   right_side = true,  line = "NO MORE RUNNING! STEP INTO MY CRATER AND MEET YOUR DOOM!", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 8, sfx_boom = true},
			{speaker = .Commander, right_side = false, line = "GIVE HIM EVERYTHING WE HAVE GOT, BROS! FOR FREEDOM!!", focus_x = 0.5, focus_y = 0.5, zoom = 1.0, shake = 7},
		},
	},
	// 4-10 [MAJOR COMIC #12 — GRAND FINALE MAIN BOSS!]
	39 = {
		phase_tag = "FINAL SHOWDOWN // MAIN BOSS",
		title = "OMEGA-MECH DREADNOUGHT",
		comic_idx = 11, duration = 10.4, vo = .Act4_Final_Boss, music = .Story_Villain, biome = .Citadel,
		left_actor = .Rambro, right_actor = .General,
		beats = {
			{speaker = .General, right_side = true,  line = "ENOUGH GAMES! FOUR ACTS OF PROPERTY DAMAGE END RIGHT HERE!", focus_x = 0.19, focus_y = 0.50, zoom = 1.58, shake = 10, flash = true},
			{speaker = .General, right_side = true,  line = "WITNESS MY OMEGA-MECH DREADNOUGHT! BOW TO GENERAL IRONCLAW!", focus_x = 0.50, focus_y = 0.50, zoom = 1.62, shake = 13, sfx_boom = true},
			{speaker = .Rambro,  right_side = false, line = "WE ONLY BOW TO ONE THING, TIN MAN: MAXIMUM EXPLOSIVE FREEDOM!", focus_x = 0.81, focus_y = 0.50, zoom = 1.64, shake = 12, flash = true},
		},
	},

	// ========================================================================
	// GRAND FINALE EPILOGUE (PLAYED AFTER BEATING 4-10 MAIN BOSS!)
	// ========================================================================
	// EPILOGUE [MAJOR COMIC #13]
	40 = {
		phase_tag = "CAMPAIGN COMPLETE // GRAND EPILOGUE",
		title = "BROCALYPSE ACCOMPLISHED!",
		comic_idx = 12, duration = 11.0, vo = .Epilogue_Victory, music = .Story_Finale, biome = .Citadel,
		left_actor = .Rambro, right_actor = .Commander,
		beats = {
			{speaker = .Commander, right_side = false, line = "OMEGA-MECH DESTROYED! GENERAL IRONCLAW IS PURE SCRAP METAL!", focus_x = 0.19, focus_y = 0.50, zoom = 1.58, shake = 10, flash = true, sfx_boom = true},
			{speaker = .Rambro,    right_side = true,  line = "EVERY BRO IS FREE AND THE EVIL CLONE VOLCANO IS BLOWING SKY HIGH!", focus_x = 0.50, focus_y = 0.50, zoom = 1.58, shake = 9, sfx_boom = true},
			{speaker = .Rambro,    right_side = false, line = "PUT ON YOUR SHADES, SQUAD. COOL GUYS NEVER LOOK AT EXPLOSIONS!", focus_x = 0.81, focus_y = 0.50, zoom = 1.62, shake = 12, flash = true},
		},
	},
}
