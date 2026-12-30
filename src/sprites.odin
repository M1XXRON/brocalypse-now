package main

import "core:fmt"
import "core:os"
import rl "vendor:raylib"

// ============================================================================
// BROCALYPSE NOW — 2K Modern Hi-Bit Pixel Art Sprite Bank
// Crisp .POINT textures rendered natively at 2K (2560x1440+) Fullscreen!
// Includes full Location 1 (Jungle Thunder) 2K Hi-Bit pack:
// - 22 individual 2K Hi-Bit models (6 Bros, 6 Enemies, 7 Props, Tank, Radar, Chopper)
// - Seamless 3x2 Jungle Earth tileset + Earth-to-Steel transition + 3-Layer Parallax
// - 50-Sprite 2K Hi-Bit VFX Atlas (1600x800, 10x5 grid @ 160x160)
// ============================================================================

BRO_FRAME_SZ    :: f32(144.0)
BRO_ANIM_FRAMES :: 22
ENEMY_FRAME_SZ  :: f32(144.0)
ENEMY_ANIM_CNT  :: 12
TILE_TEX_SZ     :: f32(64.0)
PROP_TEX_SZ     :: f32(96.0)
EXPL_TEX_SZ     :: f32(160.0)
EXPL_FRAMES     :: 10
VFX_CELL_SZ     :: f32(160.0)
VFX_ATLAS_COLS  :: 10

// Ground-line ratios measured from actual transparent PNG bounding boxes
HIBIT_144_BOT_RATIO :: f32(0.972)
HIBIT_160_BOT_RATIO :: f32(0.975)
HIBIT_256_BOT_RATIO :: f32(0.984)
ANIM_CELL_SZ        :: f32(160.0)

// Milestone 2 — Full Frame-by-Frame 2K Hi-Bit Animation Atlases
// Bros: 4x4 grid (16 frames @ 160x160 = 640x640):
//   0-1 Idle, 2-7 Run (6f), 8 JumpRise, 9 JumpFall, 10 FunnyDoubleJump,
//   11 Fire/Recoil, 12 Melee, 13 Special/Throw, 14 Crouch, 15 VictoryFlex/Taunt
// Enemies: 4x2 grid (8 frames @ 160x160 = 640x320):
//   Humanoids/Dog: 0 Idle, 1-4 Run/Gallop, 5 Attack/Aim, 6 FirePanic, 7 HitRecoil
//   Turret: 0 Idle, 1 AimUp, 2 AimDown, 3-4 FireRecoil, 5 AlertLock, 6 Overheat, 7 HitStagger
BRO_ANIM_PATHS := [Bro_Kind]string{
	.Rambro    = "assets/hibit_2k_anims/01_rambro_anim_640x640.png",
	.Commando  = "assets/hibit_2k_anims/02_commando_anim_640x640.png",
	.Brode     = "assets/hibit_2k_anims/03_brode_anim_640x640.png",
	.MacBrover = "assets/hibit_2k_anims/04_macbrover_anim_640x640.png",
	.Ash       = "assets/hibit_2k_anims/05_ash_anim_640x640.png",
	.Snibro    = "assets/hibit_2k_anims/06_snibro_anim_640x640.png",
}

ENEMY_ANIM_PATHS := [Enemy_Kind]string{
	.Mook     = "assets/hibit_2k_anims/07_mook_anim_640x320.png",
	.Heavy    = "assets/hibit_2k_anims/08_heavy_anim_640x320.png",
	.Kamikaze = "assets/hibit_2k_anims/09_kamikaze_anim_640x320.png",
	.Sniper   = "assets/hibit_2k_anims/10_sniper_anim_640x320.png",
	.Dog      = "assets/hibit_2k_anims/11_dog_anim_640x320.png",
	.Turret   = "assets/hibit_2k_anims/12_turret_anim_640x320.png",
}

// Per-Act Themed Enemy 2K Hi-Bit 8-Frame Animation Atlases (24 unique enemy sheets across 4 Acts!)
BIOME_ENEMY_ANIM_PATHS := [Biome][Enemy_Kind]string{
	.Jungle = {
		.Mook     = "assets/hibit_2k_anims/07_mook_anim_640x320.png",
		.Heavy    = "assets/hibit_2k_anims/08_heavy_anim_640x320.png",
		.Kamikaze = "assets/hibit_2k_anims/09_kamikaze_anim_640x320.png",
		.Sniper   = "assets/hibit_2k_anims/10_sniper_anim_640x320.png",
		.Dog      = "assets/hibit_2k_anims/11_dog_anim_640x320.png",
		.Turret   = "assets/hibit_2k_anims/12_turret_anim_640x320.png",
	},
	.Mountain = {
		.Mook     = "assets/hibit_2k_enemies/act2_mook_anim_640x320.png",
		.Heavy    = "assets/hibit_2k_enemies/act2_heavy_anim_640x320.png",
		.Kamikaze = "assets/hibit_2k_enemies/act2_kamikaze_anim_640x320.png",
		.Sniper   = "assets/hibit_2k_enemies/act2_sniper_anim_640x320.png",
		.Dog      = "assets/hibit_2k_enemies/act2_dog_anim_640x320.png",
		.Turret   = "assets/hibit_2k_enemies/act2_turret_anim_640x320.png",
	},
	.Refinery = {
		.Mook     = "assets/hibit_2k_enemies/act3_mook_anim_640x320.png",
		.Heavy    = "assets/hibit_2k_enemies/act3_heavy_anim_640x320.png",
		.Kamikaze = "assets/hibit_2k_enemies/act3_kamikaze_anim_640x320.png",
		.Sniper   = "assets/hibit_2k_enemies/act3_sniper_anim_640x320.png",
		.Dog      = "assets/hibit_2k_enemies/act3_dog_anim_640x320.png",
		.Turret   = "assets/hibit_2k_enemies/act3_turret_anim_640x320.png",
	},
	.Citadel = {
		.Mook     = "assets/hibit_2k_enemies/act4_mook_anim_640x320.png",
		.Heavy    = "assets/hibit_2k_enemies/act4_heavy_anim_640x320.png",
		.Kamikaze = "assets/hibit_2k_enemies/act4_kamikaze_anim_640x320.png",
		.Sniper   = "assets/hibit_2k_enemies/act4_sniper_anim_640x320.png",
		.Dog      = "assets/hibit_2k_enemies/act4_dog_anim_640x320.png",
		.Turret   = "assets/hibit_2k_enemies/act4_turret_anim_640x320.png",
	},
}

BRO_MODEL_PATHS := [Bro_Kind]string{
	.Rambro    = "assets/hibit_2k_models/01_rambro_144.png",
	.Commando  = "assets/hibit_2k_models/02_commando_bro_144.png",
	.Brode     = "assets/hibit_2k_models/03_the_brode_144.png",
	.MacBrover = "assets/hibit_2k_models/04_macbrover_144.png",
	.Ash       = "assets/hibit_2k_models/05_ash_brolliams_144.png",
	.Snibro    = "assets/hibit_2k_models/06_snibro_144.png",
}

ENEMY_MODEL_PATHS := [Enemy_Kind]string{
	.Mook     = "assets/hibit_2k_models/07_mook_soldier_144.png",
	.Heavy    = "assets/hibit_2k_models/08_heavy_gunner_144.png",
	.Kamikaze = "assets/hibit_2k_models/11_kamikaze_144.png",
	.Sniper   = "assets/hibit_2k_models/12_laser_sniper_144.png",
	.Dog      = "assets/hibit_2k_models/13_attack_dog_144.png",
	.Turret   = "assets/hibit_2k_models/14_turret_144.png",
}

PROP_MODEL_PATHS := [Prop_Kind]string{
	.Barrel_Red      = "assets/hibit_2k_models/15_barrel_red_144.png",
	.Propane_Blue    = "assets/hibit_2k_models/16_propane_blue_144.png",
	.Boulder         = "assets/hibit_2k_models/17_boulder_144.png",
	.Cage            = "assets/hibit_2k_models/09_pow_cage_144.png",
	.Checkpoint      = "assets/hibit_2k_models/18_checkpoint_flag_144.png",
	.Crate           = "assets/hibit_2k_models/19_ammo_crate_144.png",
	.Oil_Drum        = "assets/hibit_2k_models/20_oil_drum_144.png",
	.Sandbags        = "",
	.Barbed_Wire     = "",
	.Landmine        = "",
	.Ammo_Stack      = "",
	.Napalm_Can      = "",
	.Watch_Spotlight = "",
	.Campfire        = "",
}

// Milestone 2.5 — World Dressing, Buildings, Interiors, Flora & Broforce Critters (40 sprites)
WORLD_BUILDINGS_ATLAS_PATH :: "assets/hibit_2k_world/jungle_buildings_atlas.png"
WORLD_TACTICAL_ATLAS_PATH  :: "assets/hibit_2k_world/jungle_tactical_props_atlas.png"
WORLD_INTERIOR_ATLAS_PATH  :: "assets/hibit_2k_world/jungle_interior_atlas.png"
WORLD_FLORA_ATLAS_PATH     :: "assets/hibit_2k_world/jungle_flora_atlas.png"
WORLD_CRITTERS_ATLAS_PATH  :: "assets/hibit_2k_world/jungle_critters_atlas.png"

// Milestone 3 & 4 — All 4 Acts Unique 2K Hi-Bit Bosses (256x256)
ACT1_GUNTRUCK_2K_PATH      :: "assets/hibit_2k_bosses/act1_jungle_guntruck_256.png"
ACT1_VIPER_CHOPPER_2K_PATH :: "assets/hibit_2k_bosses/act1_viper_chopper_256.png"
ACT2_AVALANCHE_2K_PATH     :: "assets/hibit_2k_bosses/act2_avalanche_mech_256.png"
ACT3_FLAME_BARGE_2K_PATH   :: "assets/hibit_2k_bosses/act3_flame_barge_256.png"
ACT3_GUNSHIP_2K_PATH       :: "assets/hibit_2k_bosses/act3_apocalypse_gunship_256.png"
ACT4_GOLIATH_2K_PATH       :: "assets/hibit_2k_bosses/act4_goliath_railcannon_256.png"
ACT4_OMEGA_MECH_2K_PATH    :: "assets/hibit_2k_bosses/act4_omega_mech_256.png"

// Milestone 4 — Per-Biome 2K Art Packs (Parallax, Seamless Tilesets, Buildings & Flora)
Biome_Art_Paths :: struct {
	bg_sky:      string,
	bg_mid:      string,
	bg_near:     string,
	earth_3x2:   string,
	tiles_row:   string,
	steel_trans: string,
	buildings:   string,
	flora:       string,
}

BIOME_ART_PATHS := [Biome]Biome_Art_Paths{
	.Jungle = {
		bg_sky      = "assets/hibit_2k_jungle/bg_jungle_layer1_sky.png",
		bg_mid      = "assets/hibit_2k_jungle/bg_jungle_layer2_mid.png",
		bg_near     = "assets/hibit_2k_jungle/bg_jungle_layer3_near.png",
		earth_3x2   = "assets/hibit_2k_jungle/jungle_earth_3x2_192x128.png",
		tiles_row   = "assets/hibit_2k_jungle/jungle_tileset_row_1024x64.png",
		steel_trans = "assets/hibit_2k_jungle/tile_08_steel_transition_64.png",
		buildings   = "assets/hibit_2k_world/jungle_buildings_atlas.png",
		flora       = "assets/hibit_2k_world/jungle_flora_atlas.png",
	},
	.Mountain = {
		bg_sky      = "assets/hibit_2k_mountain/bg_mountain_layer1_sky.png",
		bg_mid      = "assets/hibit_2k_mountain/bg_mountain_layer2_mid.png",
		bg_near     = "assets/hibit_2k_mountain/bg_mountain_layer3_near.png",
		earth_3x2   = "assets/hibit_2k_mountain/mountain_earth_3x2_192x128.png",
		tiles_row   = "assets/hibit_2k_mountain/mountain_tileset_row_1024x64.png",
		steel_trans = "assets/hibit_2k_mountain/tile_08_steel_transition_64.png",
		buildings   = "assets/hibit_2k_mountain/mountain_buildings_atlas.png",
		flora       = "assets/hibit_2k_mountain/mountain_flora_atlas.png",
	},
	.Refinery = {
		bg_sky      = "assets/hibit_2k_refinery/bg_refinery_layer1_sky.png",
		bg_mid      = "assets/hibit_2k_refinery/bg_refinery_layer2_mid.png",
		bg_near     = "assets/hibit_2k_refinery/bg_refinery_layer3_near.png",
		earth_3x2   = "assets/hibit_2k_refinery/refinery_earth_3x2_192x128.png",
		tiles_row   = "assets/hibit_2k_refinery/refinery_tileset_row_1024x64.png",
		steel_trans = "assets/hibit_2k_refinery/tile_08_steel_transition_64.png",
		buildings   = "assets/hibit_2k_refinery/refinery_buildings_atlas.png",
		flora       = "assets/hibit_2k_refinery/refinery_flora_atlas.png",
	},
	.Citadel = {
		bg_sky      = "assets/hibit_2k_citadel/bg_citadel_layer1_sky.png",
		bg_mid      = "assets/hibit_2k_citadel/bg_citadel_layer2_mid.png",
		bg_near     = "assets/hibit_2k_citadel/bg_citadel_layer3_near.png",
		earth_3x2   = "assets/hibit_2k_citadel/citadel_earth_3x2_192x128.png",
		tiles_row   = "assets/hibit_2k_citadel/citadel_tileset_row_1024x64.png",
		steel_trans = "assets/hibit_2k_citadel/tile_08_steel_transition_64.png",
		buildings   = "assets/hibit_2k_citadel/citadel_buildings_atlas.png",
		flora       = "assets/hibit_2k_citadel/citadel_flora_atlas.png",
	},
}

Biome_Art_Textures :: struct {
	bg_sky:      rl.Texture2D,
	bg_mid:      rl.Texture2D,
	bg_near:     rl.Texture2D,
	earth_3x2:   rl.Texture2D,
	tiles_row:   rl.Texture2D,
	steel_trans: rl.Texture2D,
	buildings:   rl.Texture2D,
	flora:       rl.Texture2D,
}

JUNGLE_BG_SKY_PATH        :: "assets/hibit_2k_jungle/bg_jungle_layer1_sky.png"
JUNGLE_BG_MID_PATH        :: "assets/hibit_2k_jungle/bg_jungle_layer2_mid.png"
JUNGLE_BG_NEAR_PATH       :: "assets/hibit_2k_jungle/bg_jungle_layer3_near.png"
JUNGLE_EARTH_3X2_PATH     :: "assets/hibit_2k_jungle/jungle_earth_3x2_192x128.png"
JUNGLE_TILES_ROW_PATH     :: "assets/hibit_2k_jungle/jungle_tileset_row_1024x64.png"
JUNGLE_STEEL_TRANS_PATH   :: "assets/hibit_2k_jungle/tile_08_steel_transition_64.png"
VFX_50_ATLAS_PATH         :: "assets/hibit_2k_vfx/vfx_50_atlas_1600x800.png"
RADAR_CORE_2K_PATH        :: "assets/hibit_2k_models/21_jungle_radar_core_256.png"
EVAC_CHOPPER_2K_PATH      :: "assets/hibit_2k_models/22_evac_chopper_256.png"
IRONCLAD_TANK_2K_PATH     :: "assets/hibit_2k_models/10_ironclad_tank_256.png"
RAMBRO_HERO_1024_PATH     :: "assets/hibit_2k_models/01_rambro_1024.png"

// Milestone 1 — Gore Deluxe, Organic Decals, 2K Projectiles & Main Menu Key Art
GORE_DEATH_ATLAS_PATH     :: "assets/hibit_2k_gore/gore_death_atlas_640x320.png"
GORE_GIBS_ATLAS_PATH      :: "assets/hibit_2k_gore/gore_gibs_atlas_384x192.png"
TERRAIN_DECALS_ATLAS_PATH :: "assets/hibit_2k_gore/terrain_decals_atlas_384x192.png"
PROJECTILES_ATLAS_PATH    :: "assets/hibit_2k_gore/projectiles_atlas_384x192.png"
MENU_BG_2K_PATH           :: "assets/hibit_2k_gore/menu_bg_2k.png"
USA_CAMPAIGN_BG_2K_PATH   :: "assets/hibit_2k_ui/usa_campaign_bg_2k.png"
USA_EMBLEMS_ATLAS_PATH    :: "assets/hibit_2k_ui/usa_emblems_atlas_512x512.png"
TITLE_LOGO_2K_PATH        :: "assets/hibit_2k_ui/title_logo_2k.png"

// 50-VFX Atlas indices (0..49 -> col = idx % 10, row = idx / 10)
Vfx_Id :: enum i32 {
	C4_Blast_Core       = 0,
	Barrel_Fireball     = 1,
	Grenade_Shrapnel    = 2,
	Napalm_Pillar       = 3,
	Propane_Blast       = 4,
	Airstrike_Nuke      = 5,
	Ground_Shockwave    = 6,
	Smoke_Plume         = 7,
	Burning_Embers      = 8,
	M60_Muzzle          = 9,
	Shotgun_Cone        = 10,
	Sniper_Flash        = 11,
	Bazooka_Backblast   = 12,
	Minigun_Flash       = 13,
	Tracer_Bolt         = 14,
	Homing_Rocket       = 15,
	Tank_Shell          = 16,
	Ricochet_Spark      = 17,
	Katana_Slash        = 18,
	Phantom_Dash        = 19,
	Bullet_Deflect      = 20,
	Chainsaw_Sparks     = 21,
	Knife_Swipe         = 22,
	Molotov_Splash      = 23,
	Dynamite_Spark      = 24,
	Airstrike_Flare     = 25,
	Orbital_Laser       = 26,
	Timber_Flame        = 27,
	Oil_Inferno         = 28,
	Fire_Panic_Ring     = 29,
	Electric_Zap        = 30,
	Emp_Shock_Ring      = 31,
	Plasma_Core_Burst   = 32,
	Sniper_Laser_Lock   = 33,
	Toxic_Acid_Splash   = 34,
	Steam_Vent_Jet      = 35,
	Blood_Spray         = 36,
	Blood_Drip_Decal    = 37,
	Dirt_Clod_Burst     = 38,
	Wood_Splinters      = 39,
	Brick_Rubble        = 40,
	Steel_Scrap         = 41,
	Landing_Dust        = 42,
	Water_Splash        = 43,
	Cage_Padlock_Break  = 44,
	Alert_Exclaim       = 45,
	Suspicion_Question  = 46,
	Freedom_Rescue_Aura = 47,
	Hitstop_Starburst   = 48,
	Chopper_Rotor_Wind  = 49,
}

Sprite_Bank :: struct {
	loaded:             bool,
	// Legacy multi-biome fallback sheets (used for Mountain/Refinery/Citadel & Gunship/Omega-Mech)
	bros:               rl.Texture2D,
	enemies:            rl.Texture2D,
	tilesets:           rl.Texture2D,
	props:              rl.Texture2D,
	explosions:         rl.Texture2D,
	bosses:             rl.Texture2D,
	rambro_ref:         rl.Texture2D,

	// Location 1 — 2K Modern Hi-Bit Models (22 assets) + Milestone 2 Animation Atlases (12 assets)
	bro_models:         [Bro_Kind]rl.Texture2D,
	bro_anims:          [Bro_Kind]rl.Texture2D,
	enemy_models:       [Enemy_Kind]rl.Texture2D,
	enemy_anims:        [Enemy_Kind]rl.Texture2D,
	biome_enemy_anims:  [Biome][Enemy_Kind]rl.Texture2D,
	prop_models:        [Prop_Kind]rl.Texture2D,
	radar_core_2k:      rl.Texture2D,
	chopper_2k:         rl.Texture2D,
	tank_2k:            rl.Texture2D,
	rambro_hero_1024:   rl.Texture2D,

	// Location 1 — Seamless Jungle Tileset, Transitions & 3-Layer Parallax
	jungle_earth_3x2:   rl.Texture2D,
	jungle_tiles_row:   rl.Texture2D,
	jungle_steel_trans: rl.Texture2D,
	jungle_bg_sky:      rl.Texture2D,
	jungle_bg_mid:      rl.Texture2D,
	jungle_bg_near:     rl.Texture2D,

	// 50-Sprite 2K Hi-Bit VFX Atlas
	vfx_atlas:            rl.Texture2D,

	// Milestone 1: Gore Deluxe, Organic Blood/Cracks/Turf, 2K Projectiles & Menu BG
	gore_death_atlas:     rl.Texture2D,
	gore_gibs_atlas:      rl.Texture2D,
	terrain_decals_atlas: rl.Texture2D,
	projectiles_atlas:    rl.Texture2D,
	menu_bg_2k:           rl.Texture2D,
	usa_campaign_bg_2k:   rl.Texture2D,
	usa_emblems_atlas:    rl.Texture2D,
	title_logo_2k:        rl.Texture2D,

	// Milestone 2.5: Destructible Buildings, Interiors, Fortifications, Flora & Critters
	world_buildings:      rl.Texture2D,
	world_tactical:       rl.Texture2D,
	world_interior:       rl.Texture2D,
	world_flora:          rl.Texture2D,
	world_critters:       rl.Texture2D,

	// Milestone 3 & 4: All 4 Acts 2K Hi-Bit Biomes & Unique Bosses
	biomes:                 [Biome]Biome_Art_Textures,
	act1_guntruck_2k:       rl.Texture2D,
	act1_viper_chopper_2k:  rl.Texture2D,
	act2_avalanche_2k:      rl.Texture2D,
	act3_flame_barge_2k:    rl.Texture2D,
	act3_gunship_2k:        rl.Texture2D,
	act4_goliath_2k:        rl.Texture2D,
	act4_omega_mech_2k:     rl.Texture2D,

	// Story Cutscenes: 13 Major 3-Panel 2K Comic Pages + 8 2K Character Portraits
	story_comics:           [STORY_COMIC_COUNT]rl.Texture2D,
	story_portraits:        [Story_Portrait_Id]rl.Texture2D,
}

g_sprites: Sprite_Bank

@(private="file")
load_pixel_tex :: proc(path: string, wrap: rl.TextureWrap = .CLAMP) -> rl.Texture2D {
	if !os.exists(path) { return {} }
	tex := rl.LoadTexture(fmt.ctprintf("%s", path))
	if tex.id != 0 {
		rl.SetTextureFilter(tex, .POINT)
		rl.SetTextureWrap(tex, wrap)
	}
	return tex
}

@(private="file")
unload_tex :: proc(tex: ^rl.Texture2D) {
	if tex.id != 0 {
		rl.UnloadTexture(tex^)
		tex^ = {}
	}
}

vfx_src_rect :: proc(id: Vfx_Id) -> rl.Rectangle {
	idx := i32(id)
	col := idx % VFX_ATLAS_COLS
	row := idx / VFX_ATLAS_COLS
	return {f32(col) * VFX_CELL_SZ, f32(row) * VFX_CELL_SZ, VFX_CELL_SZ, VFX_CELL_SZ}
}

grid4x2_src_rect :: proc(idx: i32, cell_sz: f32) -> rl.Rectangle {
	col := idx % 4
	row := idx / 4
	return {f32(col) * cell_sz, f32(row) * cell_sz, cell_sz, cell_sz}
}

anim_frame_src_rect :: proc(frame_idx: i32, facing: f32) -> rl.Rectangle {
	col := frame_idx % 4
	row := frame_idx / 4
	return {f32(col) * ANIM_CELL_SZ, f32(row) * ANIM_CELL_SZ, ANIM_CELL_SZ * facing, ANIM_CELL_SZ}
}

sprites_init :: proc() {
	// 1. Legacy fallback sheets (for biomes 2-4 & Gunship/Omega-Mech)
	g_sprites.bros       = load_pixel_tex("assets/sprites/bros_2k.png")
	g_sprites.enemies    = load_pixel_tex("assets/sprites/enemies_2k.png")
	g_sprites.tilesets   = load_pixel_tex("assets/sprites/tilesets_2k.png")
	g_sprites.props      = load_pixel_tex("assets/sprites/props_2k.png")
	g_sprites.explosions = load_pixel_tex("assets/sprites/explosions_2k.png")
	g_sprites.bosses     = load_pixel_tex("assets/sprites/bosses_2k.png")
	g_sprites.rambro_ref = load_pixel_tex("assets/sprites/rambro_ref.png")

	// 2. 22 Location 1 2K Hi-Bit Models + 12 Milestone 2 Multi-Frame Animation Atlases
	for b in Bro_Kind {
		g_sprites.bro_models[b] = load_pixel_tex(BRO_MODEL_PATHS[b])
		g_sprites.bro_anims[b]  = load_pixel_tex(BRO_ANIM_PATHS[b])
	}
	for e in Enemy_Kind {
		g_sprites.enemy_models[e] = load_pixel_tex(ENEMY_MODEL_PATHS[e])
		g_sprites.enemy_anims[e]  = load_pixel_tex(ENEMY_ANIM_PATHS[e])
		g_sprites.biome_enemy_anims[.Jungle][e] = g_sprites.enemy_anims[e]
	}
	for b in Biome {
		if b == .Jungle { continue }
		for e in Enemy_Kind {
			g_sprites.biome_enemy_anims[b][e] = load_pixel_tex(BIOME_ENEMY_ANIM_PATHS[b][e])
		}
	}
	for p in Prop_Kind {
		if len(PROP_MODEL_PATHS[p]) > 0 {
			g_sprites.prop_models[p] = load_pixel_tex(PROP_MODEL_PATHS[p])
		}
	}
	g_sprites.radar_core_2k    = load_pixel_tex(RADAR_CORE_2K_PATH)
	g_sprites.chopper_2k       = load_pixel_tex(EVAC_CHOPPER_2K_PATH)
	g_sprites.tank_2k          = load_pixel_tex(IRONCLAD_TANK_2K_PATH)
	g_sprites.rambro_hero_1024 = load_pixel_tex(RAMBRO_HERO_1024_PATH)

	// 3. Seamless Jungle Tileset, Transitions & 3-Layer Parallax
	g_sprites.jungle_earth_3x2   = load_pixel_tex(JUNGLE_EARTH_3X2_PATH)
	g_sprites.jungle_tiles_row   = load_pixel_tex(JUNGLE_TILES_ROW_PATH)
	g_sprites.jungle_steel_trans = load_pixel_tex(JUNGLE_STEEL_TRANS_PATH)
	g_sprites.jungle_bg_sky      = load_pixel_tex(JUNGLE_BG_SKY_PATH, .REPEAT)
	g_sprites.jungle_bg_mid      = load_pixel_tex(JUNGLE_BG_MID_PATH, .REPEAT)
	g_sprites.jungle_bg_near     = load_pixel_tex(JUNGLE_BG_NEAR_PATH, .REPEAT)

	// 4. 50-Sprite 2K Hi-Bit VFX Atlas & Milestone 1 Gore/Decals/Projectiles/Menu Art
	g_sprites.vfx_atlas            = load_pixel_tex(VFX_50_ATLAS_PATH)
	g_sprites.gore_death_atlas     = load_pixel_tex(GORE_DEATH_ATLAS_PATH)
	g_sprites.gore_gibs_atlas      = load_pixel_tex(GORE_GIBS_ATLAS_PATH)
	g_sprites.terrain_decals_atlas = load_pixel_tex(TERRAIN_DECALS_ATLAS_PATH)
	g_sprites.projectiles_atlas    = load_pixel_tex(PROJECTILES_ATLAS_PATH)
	g_sprites.menu_bg_2k           = load_pixel_tex(MENU_BG_2K_PATH)
	g_sprites.usa_campaign_bg_2k   = load_pixel_tex(USA_CAMPAIGN_BG_2K_PATH)
	g_sprites.usa_emblems_atlas    = load_pixel_tex(USA_EMBLEMS_ATLAS_PATH)
	g_sprites.title_logo_2k        = load_pixel_tex(TITLE_LOGO_2K_PATH)

	// 5. Milestone 2.5 World Dressing Atlases (40 Jungle Buildings, Props, Flora & Critters)
	g_sprites.world_buildings      = load_pixel_tex(WORLD_BUILDINGS_ATLAS_PATH)
	g_sprites.world_tactical       = load_pixel_tex(WORLD_TACTICAL_ATLAS_PATH)
	g_sprites.world_interior       = load_pixel_tex(WORLD_INTERIOR_ATLAS_PATH)
	g_sprites.world_flora          = load_pixel_tex(WORLD_FLORA_ATLAS_PATH)
	g_sprites.world_critters       = load_pixel_tex(WORLD_CRITTERS_ATLAS_PATH)

	// 6. Milestone 3 & 4: All 4 Acts 2K Biomes & Unique Bosses (256x256 2K Hi-Bit)
	for b in Biome {
		bp := BIOME_ART_PATHS[b]
		if b == .Jungle {
			g_sprites.biomes[b] = Biome_Art_Textures{
				bg_sky      = g_sprites.jungle_bg_sky,
				bg_mid      = g_sprites.jungle_bg_mid,
				bg_near     = g_sprites.jungle_bg_near,
				earth_3x2   = g_sprites.jungle_earth_3x2,
				tiles_row   = g_sprites.jungle_tiles_row,
				steel_trans = g_sprites.jungle_steel_trans,
				buildings   = g_sprites.world_buildings,
				flora       = g_sprites.world_flora,
			}
		} else {
			g_sprites.biomes[b] = Biome_Art_Textures{
				bg_sky      = load_pixel_tex(bp.bg_sky, .REPEAT),
				bg_mid      = load_pixel_tex(bp.bg_mid, .REPEAT),
				bg_near     = load_pixel_tex(bp.bg_near, .REPEAT),
				earth_3x2   = load_pixel_tex(bp.earth_3x2),
				tiles_row   = load_pixel_tex(bp.tiles_row),
				steel_trans = load_pixel_tex(bp.steel_trans),
				buildings   = load_pixel_tex(bp.buildings),
				flora       = load_pixel_tex(bp.flora),
			}
		}
	}
	g_sprites.act1_guntruck_2k      = load_pixel_tex(ACT1_GUNTRUCK_2K_PATH)
	g_sprites.act1_viper_chopper_2k = load_pixel_tex(ACT1_VIPER_CHOPPER_2K_PATH)
	g_sprites.act2_avalanche_2k     = load_pixel_tex(ACT2_AVALANCHE_2K_PATH)
	g_sprites.act3_flame_barge_2k   = load_pixel_tex(ACT3_FLAME_BARGE_2K_PATH)
	g_sprites.act3_gunship_2k       = load_pixel_tex(ACT3_GUNSHIP_2K_PATH)
	g_sprites.act4_goliath_2k       = load_pixel_tex(ACT4_GOLIATH_2K_PATH)
	g_sprites.act4_omega_mech_2k    = load_pixel_tex(ACT4_OMEGA_MECH_2K_PATH)

	// 7. Story Cutscenes: 13 Major 2K Comic Pages & 8 Character Dialogue Portraits
	for ci in 0 ..< STORY_COMIC_COUNT {
		g_sprites.story_comics[ci] = load_pixel_tex(STORY_COMIC_PATHS[ci])
	}
	for pid in Story_Portrait_Id {
		g_sprites.story_portraits[pid] = load_pixel_tex(STORY_PORTRAIT_PATHS[pid])
	}

	g_sprites.loaded = (g_sprites.bros.id != 0 || g_sprites.bro_models[.Rambro].id != 0)
}

sprites_set_texture_filter :: proc(mode: Texture_Filter_Mode) {
	if !rl.IsWindowReady() { return }
	flt := rl.TextureFilter.POINT if mode == .Crisp_Pixel else rl.TextureFilter.BILINEAR
	apply :: proc(tex: rl.Texture2D, flt: rl.TextureFilter) {
		if tex.id != 0 { rl.SetTextureFilter(tex, flt) }
	}
	apply(g_sprites.bros, flt)
	apply(g_sprites.enemies, flt)
	apply(g_sprites.tilesets, flt)
	apply(g_sprites.props, flt)
	apply(g_sprites.explosions, flt)
	apply(g_sprites.bosses, flt)
	apply(g_sprites.rambro_ref, flt)
	for b in Bro_Kind   { apply(g_sprites.bro_models[b], flt); apply(g_sprites.bro_anims[b], flt) }
	for e in Enemy_Kind { apply(g_sprites.enemy_models[e], flt); apply(g_sprites.enemy_anims[e], flt) }
	for b in Biome {
		for e in Enemy_Kind { apply(g_sprites.biome_enemy_anims[b][e], flt) }
		apply(g_sprites.biomes[b].bg_sky, flt)
		apply(g_sprites.biomes[b].bg_mid, flt)
		apply(g_sprites.biomes[b].bg_near, flt)
		apply(g_sprites.biomes[b].earth_3x2, flt)
		apply(g_sprites.biomes[b].tiles_row, flt)
		apply(g_sprites.biomes[b].steel_trans, flt)
		apply(g_sprites.biomes[b].buildings, flt)
		apply(g_sprites.biomes[b].flora, flt)
	}
	for p in Prop_Kind { apply(g_sprites.prop_models[p], flt) }
	apply(g_sprites.radar_core_2k, flt)
	apply(g_sprites.chopper_2k, flt)
	apply(g_sprites.tank_2k, flt)
	apply(g_sprites.rambro_hero_1024, flt)
	apply(g_sprites.vfx_atlas, flt)
	apply(g_sprites.gore_death_atlas, flt)
	apply(g_sprites.gore_gibs_atlas, flt)
	apply(g_sprites.terrain_decals_atlas, flt)
	apply(g_sprites.projectiles_atlas, flt)
	apply(g_sprites.menu_bg_2k, flt)
	apply(g_sprites.usa_campaign_bg_2k, flt)
	apply(g_sprites.usa_emblems_atlas, flt)
	apply(g_sprites.title_logo_2k, flt)
	apply(g_sprites.world_buildings, flt)
	apply(g_sprites.world_tactical, flt)
	apply(g_sprites.world_interior, flt)
	apply(g_sprites.world_flora, flt)
	apply(g_sprites.world_critters, flt)
	apply(g_sprites.act1_guntruck_2k, flt)
	apply(g_sprites.act1_viper_chopper_2k, flt)
	apply(g_sprites.act2_avalanche_2k, flt)
	apply(g_sprites.act3_flame_barge_2k, flt)
	apply(g_sprites.act3_gunship_2k, flt)
	apply(g_sprites.act4_goliath_2k, flt)
	apply(g_sprites.act4_omega_mech_2k, flt)
	for ci in 0 ..< STORY_COMIC_COUNT { apply(g_sprites.story_comics[ci], flt) }
	for pid in Story_Portrait_Id      { apply(g_sprites.story_portraits[pid], flt) }
}

sprites_shutdown :: proc() {
	unload_tex(&g_sprites.bros)
	unload_tex(&g_sprites.enemies)
	unload_tex(&g_sprites.tilesets)
	unload_tex(&g_sprites.props)
	unload_tex(&g_sprites.explosions)
	unload_tex(&g_sprites.bosses)
	unload_tex(&g_sprites.rambro_ref)

	for b in Bro_Kind   { unload_tex(&g_sprites.bro_models[b]); unload_tex(&g_sprites.bro_anims[b]) }
	for e in Enemy_Kind { unload_tex(&g_sprites.enemy_models[e]); unload_tex(&g_sprites.enemy_anims[e]) }
	for b in Biome {
		if b == .Jungle { continue }
		for e in Enemy_Kind {
			unload_tex(&g_sprites.biome_enemy_anims[b][e])
		}
	}
	for p in Prop_Kind  { unload_tex(&g_sprites.prop_models[p]) }
	unload_tex(&g_sprites.radar_core_2k)
	unload_tex(&g_sprites.chopper_2k)
	unload_tex(&g_sprites.tank_2k)
	unload_tex(&g_sprites.rambro_hero_1024)

	unload_tex(&g_sprites.jungle_earth_3x2)
	unload_tex(&g_sprites.jungle_tiles_row)
	unload_tex(&g_sprites.jungle_steel_trans)
	unload_tex(&g_sprites.jungle_bg_sky)
	unload_tex(&g_sprites.jungle_bg_mid)
	unload_tex(&g_sprites.jungle_bg_near)
	unload_tex(&g_sprites.vfx_atlas)
	unload_tex(&g_sprites.gore_death_atlas)
	unload_tex(&g_sprites.gore_gibs_atlas)
	unload_tex(&g_sprites.terrain_decals_atlas)
	unload_tex(&g_sprites.projectiles_atlas)
	unload_tex(&g_sprites.menu_bg_2k)
	unload_tex(&g_sprites.usa_campaign_bg_2k)
	unload_tex(&g_sprites.usa_emblems_atlas)
	unload_tex(&g_sprites.title_logo_2k)
	unload_tex(&g_sprites.world_buildings)
	unload_tex(&g_sprites.world_tactical)
	unload_tex(&g_sprites.world_interior)
	unload_tex(&g_sprites.world_flora)
	unload_tex(&g_sprites.world_critters)
	for b in Biome {
		if b == .Jungle { continue } // aliases jungle_* and world_* already unloaded above
		unload_tex(&g_sprites.biomes[b].bg_sky)
		unload_tex(&g_sprites.biomes[b].bg_mid)
		unload_tex(&g_sprites.biomes[b].bg_near)
		unload_tex(&g_sprites.biomes[b].earth_3x2)
		unload_tex(&g_sprites.biomes[b].tiles_row)
		unload_tex(&g_sprites.biomes[b].steel_trans)
		unload_tex(&g_sprites.biomes[b].buildings)
		unload_tex(&g_sprites.biomes[b].flora)
	}
	unload_tex(&g_sprites.act1_guntruck_2k)
	unload_tex(&g_sprites.act1_viper_chopper_2k)
	unload_tex(&g_sprites.act2_avalanche_2k)
	unload_tex(&g_sprites.act3_flame_barge_2k)
	unload_tex(&g_sprites.act3_gunship_2k)
	unload_tex(&g_sprites.act4_goliath_2k)
	unload_tex(&g_sprites.act4_omega_mech_2k)
	for ci in 0 ..< STORY_COMIC_COUNT { unload_tex(&g_sprites.story_comics[ci]) }
	for pid in Story_Portrait_Id      { unload_tex(&g_sprites.story_portraits[pid]) }

	g_sprites = {}
}
