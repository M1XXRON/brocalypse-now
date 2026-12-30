package main

import rl "vendor:raylib"

// ============================================================================
// BROCALYPSE NOW — Core Types & Constants
// ============================================================================

SCREEN_W       :: 2560
SCREEN_H       :: 1440
TILE_SIZE      :: f32(32.0)
FIXED_DT       :: f32(1.0 / 60.0)

WORLD_MAX_W    :: 200
WORLD_MAX_H    :: 46

MAX_PLAYERS    :: 3
MAX_PROPS      :: 512
MAX_DECORS     :: 512
MAX_CRITTERS   :: 32
MAX_ENEMIES    :: 256
MAX_PROJS      :: 512
MAX_PARTICLES   :: 1600
MAX_GIBS        :: 480
MAX_LIGHTS      :: 128
MAX_FLOAT_TEXT  :: 64
MAX_EXPLOSIONS  :: 48
MAX_DEATH_ANIMS :: 48
MAX_VFX_BURSTS  :: 96
MAX_NET_EVENTS :: 256

ACT_COUNT          :: 4
LEVELS_PER_ACT     :: 10
SOLO_LEVEL_COUNT   :: ACT_COUNT * LEVELS_PER_ACT
COOP_MISSION_COUNT :: 3
COOP_MISSION_OFFSET :: SOLO_LEVEL_COUNT
TOTAL_MISSIONS     :: SOLO_LEVEL_COUNT + COOP_MISSION_COUNT

GRAVITY        :: f32(1180.0)
MAX_FALL_SPEED :: f32(680.0)

Vec2 :: rl.Vector2

Screen_State :: enum {
	Intro_Preview,
	Main_Menu,
	Solo_Select,
	Coop_Lobby,
	Story_Cutscene,
	Playing,
	Paused,
	Mission_Complete,
	Mission_Failed,
	Controls_Help,
	Options,
	Codex,
}

Campaign_Difficulty :: enum u8 {
	Recruit     = 0, // 6 lives, -25% enemy/boss HP, calmer enemy fire
	Classic_Bro = 1, // 4 lives, standard 80s arcade balance
	Hardcore    = 2, // 3 lives, +35% enemy/boss HP, faster fire, +30% Freedom Score
}

Shake_Level :: enum u8 {
	Full = 0, // 100%
	Half = 1, // 50%
	Off  = 2, // 0%
}

Gore_Level :: enum u8 {
	Maximum           = 0, // Full 2K Broforce gib & blood mayhem
	Classic           = 1, // Reduced gib & splatter density
	Off_Streamer_Safe = 2, // Sparks & cartoon puffs only (no blood/gibs)
}

Display_Mode :: enum u8 {
	Borderless_Fullscreen = 0,
	Exclusive_Fullscreen  = 1,
	Windowed              = 2,
}

Resolution_Preset :: enum u8 {
	Native        = 0,
	Res_1280x720  = 1,
	Res_1280x800  = 2, // Steam Deck 16:10 native
	Res_1600x900  = 3,
	Res_1920x1080 = 4,
	Res_2560x1440 = 5,
	Res_3840x2160 = 6,
}

Fps_Limit :: enum u8 {
	Fps_30    = 0,
	Fps_60    = 1,
	Fps_120   = 2,
	Fps_144   = 3,
	Fps_240   = 4,
	Unlimited = 5,
}

Texture_Filter_Mode :: enum u8 {
	Crisp_Pixel = 0, // Nearest-neighbor (.POINT)
	Smooth_HD   = 1, // Bilinear (.BILINEAR)
}

Perf_Overlay_Mode :: enum u8 {
	Off            = 0,
	Fps_Only       = 1,
	Full_Telemetry = 2,
}

Graphics_Preset :: enum u8 {
	Low    = 0,
	Medium = 1,
	High   = 2,
	Ultra  = 3,
	Custom = 4,
}

Particle_Density :: enum u8 {
	Low    = 0, // 35%
	Medium = 1, // 65%
	High   = 2, // 100%
	Ultra  = 3, // 150% Overdrive
}

Lighting_Quality :: enum u8 {
	Off      = 0,
	Standard = 1,
	Ultra    = 2,
}

Weather_Quality :: enum u8 {
	Off   = 0,
	Light = 1,
	Full  = 2,
}

Parallax_Quality :: enum u8 {
	Static     = 0,
	Simplified = 1,
	Full       = 2,
}

Shadows_Quality :: enum u8 {
	Off              = 0,
	Shadows_Only     = 1,
	Shadows_And_Turf = 2,
}

Debris_Quality :: enum u8 {
	Low      = 0,
	Standard = 1,
	Heavy    = 2,
}

Crt_Mode :: enum u8 {
	Off            = 0,
	Scanlines      = 1,
	Arcade_Cabinet = 2,
}

Vignette_Mode :: enum u8 {
	Off       = 0,
	Subtle    = 1,
	Cinematic = 2,
}

Flash_Level :: enum u8 {
	Full    = 0,
	Reduced = 1,
	Off     = 2,
}

Camera_Zoom_Mode :: enum u8 {
	Close   = 0, // 115%
	Default = 1, // 100%
	Wide    = 2, // 85% tactical view
}

Hud_Scale_Mode :: enum u8 {
	Compact    = 0, // 85%
	Standard   = 1, // 100%
	Large_Deck = 2, // 115% Steam Deck / TV friendly
}

Callout_Mode :: enum u8 {
	On      = 0,
	Minimal = 1,
	Off     = 2,
}

Health_Bar_Mode :: enum u8 {
	Always       = 0,
	Damaged_Only = 1,
	Boss_Only    = 2,
}

Graphics_Settings :: struct {
	// Display & Performance
	display_mode:     Display_Mode,
	monitor_index:    i32,
	resolution:       Resolution_Preset,
	vsync:            bool,
	fps_limit:        Fps_Limit,
	texture_filter:   Texture_Filter_Mode,
	perf_overlay:     Perf_Overlay_Mode,

	// Graphics Quality & 2D Post-FX
	preset:           Graphics_Preset,
	particle_density: Particle_Density,
	lighting:         Lighting_Quality,
	weather:          Weather_Quality,
	parallax:         Parallax_Quality,
	shadows_turf:     Shadows_Quality,
	debris:           Debris_Quality,
	crt_mode:         Crt_Mode,
	vignette:         Vignette_Mode,
	brightness:       f32, // 0.80 .. 1.20 (1.00 = neutral)
	explosion_flash:  Flash_Level,

	// Camera, HUD & Accessibility
	camera_zoom:      Camera_Zoom_Mode,
	hud_scale:        Hud_Scale_Mode,
	callouts:         Callout_Mode,
	enemy_hp_bars:    Health_Bar_Mode,
}

Display_Pending_State :: struct {
	dirty:           bool,
	display_mode:    Display_Mode,
	monitor_index:   i32,
	resolution:      Resolution_Preset,

	confirm_open:    bool,
	confirm_timer:   f32, // 15s countdown -> auto-revert
	prev_mode:       Display_Mode,
	prev_monitor:    i32,
	prev_resolution: Resolution_Preset,
}

Game_Mode :: enum u8 {
	Solo_Campaign = 0,
	Coop_Mission  = 1,
}

Biome :: enum u8 {
	Jungle   = 0,
	Mountain = 1,
	Refinery = 2,
	Citadel  = 3,
}

Bro_Kind :: enum u8 {
	Rambro    = 0, // M60 + Frag Grenade + Knife
	Commando  = 1, // Bazooka + Homing Mini-Rockets + Bayonet
	Brode     = 2, // Katana (bullet deflect!) + Dash Slash + Throwing Knife
	MacBrover = 3, // Sticky Dynamite + Bomb Turkey Decoy + Barrel Toss/Punch
	Ash       = 4, // Heavy Shotgun + Molotov/Napalm + Chainsaw
	Snibro    = 5, // Armor-Piercing Sniper + Air Strike + Tactical Knife
}

BRO_COUNT :: len(Bro_Kind)

Tile_Kind :: enum u8 {
	Empty   = 0,
	Dirt    = 1,
	Wood    = 2,
	Bridge  = 3, // One-way passable from below, collapses without support
	Brick   = 4,
	Steel   = 5, // Indestructible
	Ladder  = 6, // Climbable, destructible by blasts
	Spikes  = 7,
}

Tile :: struct {
	kind:       Tile_Kind,
	hp:         f32,
	max_hp:     f32,
	fire_timer: f32,  // > 0 means burning
	blood_mask: u8,   // bit0=top, bit1=bottom, bit2=left, bit3=right
	blood_amt:  f32,
	variant:    u8,   // deterministic visual variation
	collapse_t: f32,  // countdown before collapsing bridge falls
}

Prop_Kind :: enum u8 {
	Barrel_Red      = 0,  // Instant/short-fuse explosive barrel
	Propane_Blue    = 1,  // Launches like a spinning rocket when damaged!
	Boulder         = 2,  // Falls when tile below breaks, crushes enemies & bros!
	Cage            = 3,  // Holds a Bro prisoner: break = +1 life + swap + revive ally
	Checkpoint      = 4,  // American/Freedom flag pole
	Crate           = 5,  // Destructible ammo/special refill crate
	Oil_Drum        = 6,  // Spills fire over nearby tiles when broken
	Sandbags        = 7,  // Defensive bullet-stopping cover until destroyed
	Barbed_Wire     = 8,  // Slows & damages units moving through; easily cut/blown up
	Landmine        = 9,  // Blinking red LED mine; explodes on step or shot!
	Ammo_Stack      = 10, // Stacked TNT/ammo crates: huge chain blast + refills special
	Napalm_Can      = 11, // Strapped red fuel jerrycans: spreads wide napalm inferno!
	Watch_Spotlight = 12, // Military searchlight on tripod casting additive beam
	Campfire        = 13, // Crackling camp pot fire: ambient light + ignites on blast
}

Decor_Layer :: enum u8 {
	Back  = 0, // Dimmed interior back-walls, tents, huts & palms behind action
	Mid   = 1, // Full-color destructible furniture, signs, pillboxes, banners & bushes
	Front = 2, // Semi-transparent foreground foliage & hanging vines for depth
}

Decor_Kind :: enum u8 {
	// Buildings & Interior Backwalls (jungle_buildings_atlas 256x256)
	Military_Tent    = 0,
	Stilt_Hut        = 1,
	Checkpoint_Booth = 2,
	Sandbag_Pillbox  = 3,
	Supply_Shed      = 4,
	Wall_HQ          = 5,
	Wall_Barracks    = 6,
	Wall_Bamboo      = 7,
	// Tactical Decor (jungle_tactical_props_atlas 160x160)
	Danger_Sign      = 8,
	Camo_Net         = 9,
	// Base Interior & Camp Life (jungle_interior_atlas 160x160)
	Radio_Desk       = 10,
	Weapon_Rack      = 11,
	Locker_Bunk      = 12,
	Ceiling_Lamp     = 13,
	Supply_Stack     = 14,
	Enemy_Banner     = 15,
	Rooftop_Dish     = 16,
	// Destructible Jungle Flora & Foreground (jungle_flora_atlas 192x192)
	Palm_Tall        = 17,
	Palm_Lean        = 18,
	Bamboo_Grove     = 19,
	Fern_Bush        = 20,
	Hibiscus_Shrub   = 21,
	Hanging_Vines_A  = 22,
	Hanging_Vines_B  = 23,
	Front_Foliage    = 24,
}

Decor_Object :: struct {
	active:        bool,
	kind:          Decor_Kind,
	layer:         Decor_Layer,
	pos:           Vec2,   // bottom-center (top-center if top_anchored; center if Wall_*)
	vel:           Vec2,
	w, h:          f32,
	hp:            f32,
	max_hp:        f32,
	flip_x:        f32,
	sway:          f32,
	sway_vel:      f32,
	hit_flash:     f32,
	fire_timer:    f32,
	destructible:  bool,
	falls_on_void: bool,
	top_anchored:  bool,
}

Critter_Kind :: enum u8 {
	Chicken = 0,
	Pig     = 1,
}

Critter :: struct {
	active:      bool,
	kind:        Critter_Kind,
	pos:         Vec2,
	vel:         Vec2,
	facing:      f32,
	hp:          f32,
	panic_timer: f32,
	wander_t:    f32,
	anim_t:      f32,
	on_ground:   bool,
}

Prop :: struct {
	active:       bool,
	id:           u16,
	kind:         Prop_Kind,
	pos:          Vec2,
	vel:          Vec2,
	w, h:         f32,
	hp:           f32,
	angle:        f32,
	ang_vel:      f32,
	ignited:      bool,
	fuse:         f32,
	rocket_dir:   Vec2,
	falling:      bool,
	activated:    bool, // checkpoint raised / cage broken
	flag_raise:   f32,  // 0..1 animation
	prisoner_bro: Bro_Kind,
}

Input_State :: struct {
	move_x:          i8, // -1, 0, +1
	move_y:          i8, // -1 (up), 0, +1 (down)
	jump_held:       bool,
	jump_pressed:    bool,
	fire_held:       bool,
	fire_pressed:    bool,
	special_pressed: bool,
	melee_pressed:   bool,
	taunt_pressed:   bool,
}

Player :: struct {
	active:            bool,
	slot:              u8,
	name:              [24]u8,
	name_len:          u8,
	bro:               Bro_Kind,
	pos:               Vec2, // center-bottom feet or center? Let's use CENTER of hitbox
	vel:               Vec2,
	w, h:              f32,
	facing:            f32, // -1 or +1
	alive:             bool,
	respawn_timer:     f32,
	invuln_timer:      f32,
	on_ground:         bool,
	on_ladder:         bool,
	on_wall:           i8, // -1 left wall, +1 right wall, 0 none
	coyote_timer:      f32,
	jump_buffer:       f32,
	air_jumps_left:    i32,
	djump_timer:       f32,
	fire_cd:           f32,
	melee_timer:       f32,
	melee_dur:         f32,
	melee_cd:          f32,
	special_anim_t:    f32,
	fire_shot_count:   u8,
	crouching:         bool,
	dash_timer:        f32,
	dash_dir:          Vec2,
	special_ammo:      i32,
	max_special:       i32,
	recoil:            f32,
	anim_t:            f32,
	taunt_timer:       f32,
	on_fire_timer:     f32,
	cryo_slow_timer:   f32,
	boarded_chopper:   bool,
	// Procedural cloth physics for 80s bandana
	bandana:           [8]Vec2,
	// Per-player stats
	kills:             i32,
	ff_kills:          i32,
	deaths:            i32,
	tiles_destroyed:   i32,
	bros_rescued:      i32,
	// Network interpolation helper for remote clients
	net_target_pos:    Vec2,
	input:             Input_State,
}

Enemy_Kind :: enum u8 {
	Mook     = 0,
	Heavy    = 1,
	Kamikaze = 2,
	Sniper   = 3,
	Dog      = 4,
	Turret   = 5,
}

AI_State :: enum u8 {
	Patrol     = 0,
	Suspicious = 1, // '?'
	Alert      = 2, // '!'
	Fire_Panic = 3, // Running around on fire screaming!
}

Enemy :: struct {
	active:          bool,
	id:              u16,
	kind:            Enemy_Kind,
	pos:             Vec2,
	vel:             Vec2,
	w, h:            f32,
	facing:          f32,
	hp:              f32,
	max_hp:          f32,
	ai:              AI_State,
	ai_timer:        f32,
	fire_cd:         f32,
	fire_anim_t:     f32,
	burst_left:      i32,
	on_ground:       bool,
	on_fire_timer:   f32,
	alert_pos:       Vec2,
	aim_angle:       f32,
	sniper_charge:   f32, // 0..1 laser lock-on
	anim_t:          f32,
	hit_flash:       f32,
	patrol_min_x:    f32,
	patrol_max_x:    f32,
	stun_timer:      f32,
}

Boss_Kind :: enum u8 {
	None                = 0,
	Ironclad_Tank       = 1, // Act 2 Lv.5 mini-boss: IRONCLAD TANK MK-IV
	Apocalypse_Gunship  = 2, // Act 3 Lv.10 boss & Co-op Raid 2: APOCALYPSE GUNSHIP MK-II
	Omega_Mech          = 3, // Act 4 Lv.10 boss & Co-op Raid 3: OMEGA-MECH DREADNOUGHT
	Jungle_Guntruck     = 4, // Act 1 Lv.5 Mini-Boss: IRON BOAR ARMORED GUNTRUCK
	Viper_Chopper       = 5, // Act 1 Lv.10 Final Boss: VIPER HUEY WAR-CHOPPER
	Avalanche_Mech      = 6, // Act 2 Lv.10 Final Boss: GLACIER DRILL-MECH "AVALANCHE"
	Flame_Barge         = 7, // Act 3 Lv.5 Mini-Boss: FLAME-BARGE DESTROYER
	Goliath_Railcannon  = 8, // Act 4 Lv.5 Mini-Boss: SIEGE RAIL-CANNON "GOLIATH"
}

Mission_Archetype :: enum u8 {
	Infiltration      = 0, // Lv.1: Classic jungle breakthrough
	Outpost_Blitz     = 1, // Lv.2: Checkpoints, pillboxes & heavy garrisons
	POW_Rescue        = 2, // Lv.3: Heavily guarded POW camp with extra cages
	Radar_Sabotage    = 3, // Lv.4: Command HQ & Radar Core destruction
	Mini_Boss         = 4, // Lv.5: Act Mini-Boss Showdown!
	Tower_Assault     = 5, // Lv.6: Vertical watchtowers, cliffs & ravines
	Night_Ambush      = 6, // Lv.7: Twilight/Night stealth ambush, searchlights & snipers
	Fuel_Depot        = 7, // Lv.8: Explosive chain-reaction munitions depot
	Fortress_Gauntlet = 8, // Lv.9: Elite dual-deck fortress assault
	Act_Boss          = 9, // Lv.10: Act Final Boss Showdown!
}

Boss_Part :: struct {
	alive:      bool,
	offset:     Vec2, // relative to boss.pos
	w, h:       f32,
	hp:         f32,
	max_hp:     f32,
	fire_cd:    f32,
	hit_flash:  f32,
	name:       string,
}

Boss :: struct {
	active:       bool,
	engaged:      bool,
	defeated:     bool,
	kind:         Boss_Kind,
	pos:          Vec2,
	vel:          Vec2,
	home_pos:     Vec2,
	w, h:         f32,
	hp:           f32,
	max_hp:       f32,
	phase:        i32,
	state_timer:  f32,
	attack_cd:    f32,
	move_t:       f32,
	facing:       f32,
	hit_flash:    f32,
	rotor_angle:  f32,
	laser_charge: f32,
	laser_angle:  f32,
	parts:        [3]Boss_Part,
	part_count:   i32,
}

Proj_Kind :: enum u8 {
	Bullet          = 0,
	Heavy_Bullet    = 1,
	Shotgun_Pellet  = 2,
	Sniper_Round    = 3,
	Rocket          = 4,
	Homing_Rocket   = 5,
	Grenade         = 6,
	Sticky_Dynamite = 7,
	Turkey_Bomb     = 8,
	Molotov         = 9,
	Throwing_Knife  = 10,
	Airstrike_Flare = 11,
	Airstrike_Bomb  = 12,
	Enemy_Bullet    = 13,
	Enemy_Shell     = 14,
	Boss_Missile    = 15,
	Cryo_Bolt       = 16, // Act 2 Iron Peak: slows Bros on hit/splash
	Enemy_Flame     = 17, // Act 3 Midnight Refinery: Pyro Flamer fire stream
	Enemy_Laser     = 18, // Act 4 Citadel: Cyber Commando / Laser Mega-Turret bolt
	Enemy_Plasma    = 19, // Act 4 Citadel: Plasma Terminator heavy tile-breaking orb
	Enemy_Railgun   = 20, // Act 4 Citadel: Railgun Sniper wall-piercing slug
}

Projectile :: struct {
	active:        bool,
	kind:          Proj_Kind,
	owner_player:  i8, // 0..2 if player, -1 if enemy/boss
	pos:           Vec2,
	prev_pos:      Vec2,
	vel:           Vec2,
	radius:        f32,
	damage:        f32,
	life:          f32,
	max_life:      f32,
	bounces:       i32,
	pierce:        i32,
	stuck:         bool,
	stuck_enemy:   i32, // -1 if stuck to tile/world, >=0 if stuck to enemy
	stuck_player:  i8,  // >=0 if stuck to a buddy (hilarious friendly fire!)
	stuck_offset:  Vec2,
	deflected:     bool,
	angle:         f32,
}

Particle_Kind :: enum u8 {
	Spark,
	Smoke,
	Fire,
	Blood,
	Debris,
	Shell_Casing,
	Muzzle,
	Shockwave,
	Feather, // for MacBrover's Bomb Turkey!
	Flag_Confetti,
}

Particle :: struct {
	active:   bool,
	kind:     Particle_Kind,
	pos:      Vec2,
	vel:      Vec2,
	size:     f32,
	angle:    f32,
	ang_vel:  f32,
	color:    rl.Color,
	life:     f32,
	max_life: f32,
	gravity:  f32,
}

Death_Kind :: enum u8 {
	Standard = 0, // Bullet / impact burst (4-frame gore explosion)
	Blast    = 1, // Explosive red mist + massive gib scatter
	Blade    = 2, // Katana / chainsaw / knife bisect + crimson arc
	Fire     = 3, // Flaming skeleton -> smoldering ash & ribcage pile
}

Gib_Kind :: enum u8 {
	Helmet        = 0,
	Skull         = 1,
	Ribcage       = 2,
	Boot          = 3,
	Arm           = 4,
	Flesh         = 5,
	Charred_Skull = 6,
	Blood_Puddle  = 7,
}

Gib :: struct {
	active:   bool,
	kind:     Gib_Kind,
	pos:      Vec2,
	vel:      Vec2,
	size:     Vec2,
	angle:    f32,
	ang_vel:  f32,
	color:    rl.Color,
	life:     f32,
	is_head:  bool,
	settled:  bool,
	flip_x:   f32,
}

Death_Anim :: struct {
	active:   bool,
	kind:     Death_Kind,
	pos:      Vec2,
	facing:   f32,
	scale:    f32,
	timer:    f32,
	duration: f32,
	is_bro:   bool,
}

Light_Flash :: struct {
	active:   bool,
	pos:      Vec2,
	radius:   f32,
	color:    rl.Color,
	life:     f32,
	max_life: f32,
}

Explosion_FX :: struct {
	active:   bool,
	pos:      Vec2,
	scale:    f32,
	angle:    f32,
	timer:    f32,
	duration: f32,
	variant:  i32, // 0=fireball, 1=c4 core, 2=shrapnel, 3=propane, 4=nuke
}

Vfx_Burst :: struct {
	active:    bool,
	vfx:       Vfx_Id,
	pos:       Vec2,
	vel:       Vec2,
	size:      f32,
	end_size:  f32,
	angle:     f32,
	flip_x:    f32, // +1 or -1
	life:      f32,
	max_life:  f32,
	additive:  bool,
	tint:      rl.Color,
}

Floating_Text :: struct {
	active:   bool,
	pos:      Vec2,
	vel:      Vec2,
	text:     [48]u8,
	text_len: u8,
	color:    rl.Color,
	scale:    f32,
	life:     f32,
	max_life: f32,
}

Evac_Chopper :: struct {
	active:            bool,
	summoned:          bool,
	arrived:           bool,
	departing:         bool,
	pos:               Vec2,
	target_pos:        Vec2,
	ladder_len:        f32,
	rotor_angle:       f32,
	bridge_start_tx:   i32,
	bridge_end_tx:     i32,
	bridge_y:          i32,
	bridge_explode_t:  f32,
	bridge_explode_tx: i32,
	depart_timer:      f32,
}

Act_Def :: struct {
	id:           i32,
	name:         string,
	op_name:      string,
	tagline:      string,
	biome:        Biome,
	mini_boss:    string,
	final_boss:   string,
	accent_color: rl.Color,
}

Mission_Def :: struct {
	id:           i32,
	mode:         Game_Mode,
	act:          i32, // 0..3 for Solo, -1 for Co-op
	level_in_act: i32, // 1..10 for Solo, 1..3 for Co-op
	archetype:    Mission_Archetype,
	code_name:    string,
	subtitle:     string,
	biome:        Biome,
	boss:         Boss_Kind,
	width_tiles:  i32,
	difficulty:   f32,
	par_time:     f32,
	night_tint:   bool,
	default_seed: u64,
}

Mission_Stats :: struct {
	elapsed_time:    f32,
	enemies_killed:  i32,
	tiles_destroyed: i32,
	bros_rescued:    i32,
	total_deaths:    i32,
	ff_kills:        i32,
}

Save_Mission_Record :: struct {
	completed:      bool,
	best_time:      f32,
	most_destroyed: i32,
	best_seed:      u64,
	stars:          u8, // 0..3 Gold Freedom Stars
	best_rank:      u8, // 0=none, 1=C, 2=B, 3=A, 4=S, 5=S+
}

Save_Data :: struct {
	solo_records:          [SOLO_LEVEL_COUNT]Save_Mission_Record,
	coop_records:          [COOP_MISSION_COUNT]Save_Mission_Record,
	total_kills:           i32,
	total_ff_kills:        i32,
	total_explosions:      i32,
	total_tiles_destroyed: i32,
	total_bros_rescued:    i32,
	sfx_volume:            f32,
	music_volume:          f32,
	vo_volume:             f32,
	difficulty:            Campaign_Difficulty,
	shake_level:           Shake_Level,
	gore_level:            Gore_Level,
	crt_scanlines:         bool,
	mute_in_background:    bool,
	bg_mute_initialized:   bool,
	settings_initialized:  bool,
	graphics_initialized:  bool,
	graphics:              Graphics_Settings,
	achievements_mask:     u32,
}

Debug_State :: struct {
	dev_mode:      bool, // Enabled only in ODIN_DEBUG builds or via --dev CLI flag
	show_overlay:  bool, // F1 (dev_mode only)
	god_mode:      bool, // F3 (dev_mode only)
	crt_scanlines: bool, // F6 (always available)
}

World :: struct {
	w, h:         i32,
	tiles:        [WORLD_MAX_H][WORLD_MAX_W]Tile,
	biome:        Biome,
	seed:         u64,
	spawn_pos:    Vec2,
	checkpoint:   Vec2,
	boss_arena_x: f32,
	evac_x:       f32,
	evac_y:       f32,
	fire_accum:   f32,
	objective_x:  f32,
	objective_y:  f32,
	has_core_obj:    bool,
	core_hp:         f32,
	core_max_hp:     f32,
	core_dead:       bool,
	radar_vo_played: bool,
	night_tint:      bool,
	archetype:       Mission_Archetype,
	// Performance caches (O(1) sky-above lookup & tight active fire/collapse tile bounds)
	sky_top_y:       [WORLD_MAX_W]i32,
	sky_cache_valid: bool,
	active_fx_count: i32,
	active_fx_min_x: i32,
	active_fx_max_x: i32,
	active_fx_min_y: i32,
	active_fx_max_y: i32,
}

Net_World_Event_Kind :: enum u8 {
	Tile_Break = 1,
	Explosion  = 2,
	Tile_Fire  = 3,
	Tile_Blood = 4,
	Sfx_Cue    = 5,
	Banner_Msg = 6,
}

Net_World_Event :: struct {
	kind:   Net_World_Event_Kind,
	a, b:   i16,
	val:    f32,
	extra:  u8,
}

Camera_State :: struct {
	pos:         Vec2,
	shake:       f32,
	shake_off:   Vec2,
	zoom:        f32,
}

Intro_Bro :: struct {
	active:       bool,
	bro:          Bro_Kind,
	pos:          Vec2,
	vel:          Vec2,
	facing:       f32,
	on_ground:    bool,
	run_t:        f32,
	fire_t:       f32,
	melee_t:      f32,
	special_t:    f32,
	flip_t:       f32,
	flip_dir:     f32,
	drop_delay:   f32,
	dropped:      bool,
	target_speed: f32,
}

Intro_State :: struct {
	timer:            f32,
	title_slammed:    bool,
	title_slam_t:     f32,
	deploy_vo_played: bool,
	title_vo_played:  bool,
	chopper_pos:      Vec2,
	chopper_vel:      Vec2,
	chopper_rotor:    f32,
	chopper_active:   bool,
	bros:             [BRO_COUNT]Intro_Bro,
	wave_stage:       i32,
	firework_timer:   f32,
	impact_flash:     f32,
	exiting:          bool,
	exit_timer:       f32,
}

Game_State :: struct {
	screen:            Screen_State,
	mode:              Game_Mode,
	mission_idx:       i32, // 0..6
	current_seed:      u64,
	custom_seed_buf:   [24]u8,
	custom_seed_len:   i32,
	editing_seed:      bool,

	world:             World,
	players:           [MAX_PLAYERS]Player,
	local_slot:        u8,
	lives:             i32,
	props:             [MAX_PROPS]Prop,
	decors:            [MAX_DECORS]Decor_Object,
	critters:          [MAX_CRITTERS]Critter,
	enemies:           [MAX_ENEMIES]Enemy,
	boss:              Boss,
	projs:             [MAX_PROJS]Projectile,
	particles:         [MAX_PARTICLES]Particle,
	gibs:              [MAX_GIBS]Gib,
	gib_next_slot:     i32,
	lights:            [MAX_LIGHTS]Light_Flash,
	explosions:        [MAX_EXPLOSIONS]Explosion_FX,
	death_anims:       [MAX_DEATH_ANIMS]Death_Anim,
	vfx_bursts:        [MAX_VFX_BURSTS]Vfx_Burst,
	float_texts:       [MAX_FLOAT_TEXT]Floating_Text,
	chopper:           Evac_Chopper,

	cam:               Camera_State,
	time_scale:        f32,
	slowmo_timer:      f32,
	hitstop_timer:     f32,
	banner_text:       [64]u8,
	banner_len:        i32,
	banner_timer:      f32,
	banner_color:      rl.Color,
	mission_timer:     f32,
	stats:             Mission_Stats,
	save:              Save_Data,
	debug:             Debug_State,

	// UI selections
	menu_cursor:           i32,
	solo_act:              i32, // 0..3 selected Act tab on Campaign Map
	solo_cursor:           i32, // 0..39 selected Solo mission index
	coop_mission_idx:      i32, // 0..2 -> maps to COOP_MISSION_OFFSET + 0..2
	pause_cursor:          i32,
	options_return_screen: Screen_State,
	options_tab:           i32, // 0=Display, 1=Graphics, 2=Audio, 3=Gameplay
	options_cursor:        i32,
	options_scroll:        i32,
	options_preview_t:     f32,
	display_pending:       Display_Pending_State,
	perf_frame_ms:         f32,
	perf_smooth_fps:       f32,
	perf_culled_objs:      i32,
	perf_drawn_objs:       i32,
	bg_was_unfocused:      bool,
	flash_overlay_alpha:   f32,
	codex_tab:             i32, // 0=Bro Squad, 1=Enemies & Bosses, 2=Story Archive, 3=Achievements
	codex_subtab:          i32, // Enemies: 0..3 Acts, 4=Bosses; Story: 0=All(41), 1=Major Comics(13)
	codex_cursor:          i32,
	codex_scroll:          i32,
	codex_bro_anim_mode:   i32, // 0=Idle, 1=Run, 2=Fire, 3=Melee, 4=Special, 5=Flex
	ip_buf:                [32]u8,
	ip_len:                i32,
	editing_ip:            bool,
	lobby_status:          [96]u8,
	lobby_status_len:      i32,

	// Network outbound world event ring for host -> clients
	net_events:        [MAX_NET_EVENTS]Net_World_Event,
	net_event_count:   i32,
	sim_tick:          u32,
	rng_state:         u64,
	should_quit:       bool,
	intro:             Intro_State,
	story:             Story_Cutscene_State,
	ach_toast:         Achievement_Toast_State,
}

Bro_Spec :: struct {
	name:           string,
	tagline:        string,
	weapon_name:    string,
	special_name:   string,
	melee_name:     string,
	skin_color:     rl.Color,
	outfit_color:   rl.Color,
	bandana_color:  rl.Color,
	accent_color:   rl.Color,
	max_special:    i32,
	fire_rate:      f32,
	move_speed:     f32,
}

BRO_SPECS := [Bro_Kind]Bro_Spec{
	Bro_Kind.Rambro = {
		name          = "RAMBRO",
		tagline       = "FIRST BLOOD, LAST LAUGH",
		weapon_name   = "M60 HEAVY MG",
		special_name  = "FRAG GRENADE",
		melee_name    = "COMBAT KNIFE",
		skin_color    = {235, 185, 145, 255},
		outfit_color  = {62, 82, 54, 255},
		bandana_color = {225, 32, 32, 255},
		accent_color  = {180, 145, 65, 255},
		max_special   = 4,
		fire_rate     = 0.085,
		move_speed    = 255,
	},
	Bro_Kind.Commando = {
		name          = "COMMANDO BRO",
		tagline       = "LET OFF SOME STEAM",
		weapon_name   = "M202 BAZOOKA",
		special_name  = "HOMING BARRAGE",
		melee_name    = "BAYONET THRUST",
		skin_color    = {228, 176, 138, 255},
		outfit_color  = {48, 66, 48, 255},
		bandana_color = {245, 180, 35, 255},
		accent_color  = {90, 105, 80, 255},
		max_special   = 3,
		fire_rate     = 0.48,
		move_speed    = 240,
	},
	Bro_Kind.Brode = {
		name          = "THE BRODE",
		tagline       = "DEFLECT. SLICE. REPEAT.",
		weapon_name   = "DEFLECT KATANA",
		special_name  = "PHANTOM DASH",
		melee_name    = "THROWING KNIFE",
		skin_color    = {240, 198, 165, 255},
		outfit_color  = {235, 195, 25, 255},
		bandana_color = {25, 25, 30, 255},
		accent_color  = {220, 240, 255, 255},
		max_special   = 4,
		fire_rate     = 0.17,
		move_speed    = 295,
	},
	Bro_Kind.MacBrover = {
		name          = "MACBROVER",
		tagline       = "DUCT TAPE & DYNAMITE",
		weapon_name   = "STICKY DYNAMITE",
		special_name  = "BOMB TURKEY",
		melee_name    = "BARREL TOSS",
		skin_color    = {238, 192, 158, 255},
		outfit_color  = {55, 92, 145, 255},
		bandana_color = {235, 130, 40, 255},
		accent_color  = {220, 45, 45, 255},
		max_special   = 3,
		fire_rate     = 0.34,
		move_speed    = 260,
	},
	Bro_Kind.Ash = {
		name          = "ASH BROLLIAMS",
		tagline       = "GROOVY BOOMSTICK",
		weapon_name   = "BOOMSTICK SHOTGUN",
		special_name  = "NAPALM MOLOTOV",
		melee_name    = "CHAINSAW",
		skin_color    = {234, 188, 155, 255},
		outfit_color  = {72, 118, 165, 255},
		bandana_color = {185, 38, 38, 255},
		accent_color  = {235, 85, 30, 255},
		max_special   = 4,
		fire_rate     = 0.38,
		move_speed    = 255,
	},
	Bro_Kind.Snibro = {
		name          = "SNIBRO",
		tagline       = "ONE SHOT, THREE WALLS",
		weapon_name   = "PIERCING SNIPER",
		special_name  = "ORBITAL AIRSTRIKE",
		melee_name    = "TACTICAL KNIFE",
		skin_color    = {222, 175, 142, 255},
		outfit_color  = {42, 54, 64, 255},
		bandana_color = {60, 215, 245, 255},
		accent_color  = {255, 65, 65, 255},
		max_special   = 3,
		fire_rate     = 0.56,
		move_speed    = 265,
	},
}

// Campaign definitions (ACTS & 43 MISSIONS) live in campaign.odin!

// Deterministic fast RNG
rng_next :: proc(state: ^u64) -> u64 {
	x := state^
	if x == 0 {
		x = 0x9E3779B97F4A7C15
	}
	x ~= x >> 12
	x ~= x << 25
	x ~= x >> 27
	state^ = x
	return x * 0x2545F4914F6CDD1D
}

rng_f32 :: proc(state: ^u64) -> f32 {
	return f32(rng_next(state) & 0xFFFFFF) / f32(0x1000000)
}

rng_range :: proc(state: ^u64, lo, hi: f32) -> f32 {
	return lo + (hi - lo) * rng_f32(state)
}

rng_int :: proc(state: ^u64, lo, hi: i32) -> i32 {
	if hi <= lo { return lo }
	span := u64(hi - lo + 1)
	return lo + i32(rng_next(state) % span)
}

set_banner :: proc(g: ^Game_State, msg: string, color: rl.Color, dur: f32 = 2.4) {
	n := min(len(msg), len(g.banner_text) - 1)
	for i in 0 ..< n {
		g.banner_text[i] = msg[i]
	}
	g.banner_text[n] = 0
	g.banner_len = i32(n)
	g.banner_color = color
	g.banner_timer = dur
}

push_net_event :: proc(g: ^Game_State, ev: Net_World_Event) {
	if g.net_event_count < MAX_NET_EVENTS {
		g.net_events[g.net_event_count] = ev
		g.net_event_count += 1
	}
}
