package main

import "core:math"
import rl "vendor:raylib"

// ============================================================================
// BROCALYPSE NOW — Live In-Engine 2K Hi-Bit Action Intro Preview
// Single-take 8-second Jungle Outpost assault starring ALL 6 Playable Bros,
// swooping Huey War-Chopper, real destructible craters, exploding barrels,
// 2K Gore Deluxe bursts, panicking chickens, brutal 80s action-metal OST,
// Monster Announcer VO ("DEPLOY THE BROS!" -> "BROCALYPSE NOW!"),
// and elastic 2K Chrome-Fire Title Slam + living "PRESS ANY KEY" screen!
// ============================================================================

INTRO_SLAM_TIME :: f32(6.35)

@(private="file")
intro_place_prop :: proc(g: ^Game_State, kind: Prop_Kind, tx, gy: i32, off_x: f32 = 0) -> ^Prop {
	cx := f32(tx) * TILE_SIZE + TILE_SIZE * 0.5 + off_x
	fy := f32(gy) * TILE_SIZE
	p := spawn_prop(g, kind, {cx, fy - 16.0})
	if p != nil {
		p.pos.y = fy - p.h * 0.5
	}
	return p
}

intro_start :: proc(g: ^Game_State) {
	// Reset world & entity pools cleanly for a deterministic single-take jungle showcase
	g.screen = .Intro_Preview
	g.world = {}
	g.players = {}
	g.props = {}
	g.decors = {}
	g.critters = {}
	g.enemies = {}
	g.boss = {}
	g.projs = {}
	g.particles = {}
	g.gibs = {}
	g.gib_next_slot = 0
	g.lights = {}
	g.explosions = {}
	g.death_anims = {}
	g.vfx_bursts = {}
	g.float_texts = {}
	g.chopper = {}
	g.banner_timer = 0
	g.time_scale = 1.0
	g.slowmo_timer = 0
	g.hitstop_timer = 0
	g.mission_timer = 0
	g.rng_state = 0xB80CA175E1985001

	// Build a lush, compact 72x34 Vietnam Jungle outpost set-piece
	g.world.w = 72
	g.world.h = 34
	g.world.biome = .Jungle
	g.world.night_tint = false

	// Tiered terrain: landing meadow (tx 0..24 @ gy=22), raised checkpoint camp (25..44 @ gy=21),
	// mini-ravine with destructible wood bridge (45..49), command ridge (50..71 @ gy=21)
	for tx in i32(0) ..< g.world.w {
		gy: i32 = 22
		if tx >= 25 && tx <= 44 { gy = 21 }
		if tx >= 50 { gy = 21 }

		if tx >= 45 && tx <= 49 {
			// Mini-ravine with wooden bridge on top & deep floor below
			world_set_tile(&g.world, tx, 21, .Bridge)
			for ty in i32(26) ..< g.world.h {
				world_set_tile(&g.world, tx, ty, .Dirt)
			}
			continue
		}

		for ty in gy ..< g.world.h {
			kind := Tile_Kind.Dirt
			if ty == gy + 4 && tx >= 26 && tx <= 43 {
				kind = .Brick
			} else if ty == g.world.h - 1 {
				kind = .Steel
			}
			world_set_tile(&g.world, tx, ty, kind)
		}
	}

	// Destructible Wooden Watchtower (tx 33..37, upper deck @ ty=17)
	for ty in i32(18) ..= i32(20) {
		world_set_tile(&g.world, 33, ty, .Wood)
		world_set_tile(&g.world, 37, ty, .Wood)
	}
	for tx in i32(32) ..= i32(38) {
		world_set_tile(&g.world, tx, 17, .Wood)
	}
	world_set_tile(&g.world, 32, 18, .Ladder)
	world_set_tile(&g.world, 32, 19, .Ladder)
	world_set_tile(&g.world, 32, 20, .Ladder)

	// Guard bunker steel floor pad at entrance (tx 26..29) for earth-to-steel visual contrast
	for tx in i32(26) ..= i32(29) {
		world_set_tile(&g.world, tx, 21, .Steel)
	}

	// 2K World Dressing: Buildings, Interiors, Flora & Foreground Vines
	spawn_decor(g, .Palm_Tall,        .Back,  {11.5 * TILE_SIZE, 22.0 * TILE_SIZE},  1.0)
	spawn_decor(g, .Palm_Lean,        .Back,  {16.0 * TILE_SIZE, 22.0 * TILE_SIZE}, -1.0)
	spawn_decor(g, .Bamboo_Grove,     .Back,  {20.5 * TILE_SIZE, 22.0 * TILE_SIZE},  1.0)
	spawn_decor(g, .Checkpoint_Booth, .Back,  {27.5 * TILE_SIZE, 21.0 * TILE_SIZE},  1.0)
	spawn_decor(g, .Military_Tent,    .Back,  {31.0 * TILE_SIZE, 21.0 * TILE_SIZE},  1.0)
	spawn_decor(g, .Wall_HQ,          .Back,  {35.5 * TILE_SIZE, 19.5 * TILE_SIZE},  1.0, 124, 96)
	spawn_decor(g, .Radio_Desk,       .Mid,   {34.7 * TILE_SIZE, 21.0 * TILE_SIZE},  1.0)
	spawn_decor(g, .Weapon_Rack,      .Mid,   {36.4 * TILE_SIZE, 21.0 * TILE_SIZE},  1.0)
	spawn_decor(g, .Rooftop_Dish,     .Mid,   {35.5 * TILE_SIZE, 17.0 * TILE_SIZE},  1.0)
	spawn_decor(g, .Stilt_Hut,        .Back,  {41.2 * TILE_SIZE, 21.0 * TILE_SIZE}, -1.0)
	spawn_decor(g, .Sandbag_Pillbox,  .Back,  {53.5 * TILE_SIZE, 21.0 * TILE_SIZE},  1.0)
	spawn_decor(g, .Palm_Tall,        .Back,  {44.0 * TILE_SIZE, 21.0 * TILE_SIZE}, -1.0)
	spawn_decor(g, .Palm_Lean,        .Back,  {57.5 * TILE_SIZE, 21.0 * TILE_SIZE},  1.0)
	spawn_decor(g, .Enemy_Banner,     .Mid,   {29.2 * TILE_SIZE, 21.0 * TILE_SIZE},  1.0)
	spawn_decor(g, .Enemy_Banner,     .Mid,   {38.0 * TILE_SIZE, 17.0 * TILE_SIZE},  1.0)
	spawn_decor(g, .Danger_Sign,      .Mid,   {23.0 * TILE_SIZE, 22.0 * TILE_SIZE},  1.0)
	spawn_decor(g, .Hibiscus_Shrub,   .Front, {18.5 * TILE_SIZE, 22.0 * TILE_SIZE},  1.0)
	spawn_decor(g, .Fern_Bush,        .Front, {38.8 * TILE_SIZE, 21.0 * TILE_SIZE}, -1.0)
	spawn_decor(g, .Front_Foliage,    .Front, {24.5 * TILE_SIZE, 22.0 * TILE_SIZE},  1.0)
	spawn_decor(g, .Hanging_Vines_A,  .Front, {34.2 * TILE_SIZE, 18.0 * TILE_SIZE},  1.0)

	// Explosive Props & Fortifications for massive chain reactions!
	intro_place_prop(g, .Sandbags,        24, 22)
	intro_place_prop(g, .Barbed_Wire,     25, 21)
	intro_place_prop(g, .Barrel_Red,      26, 21)
	intro_place_prop(g, .Propane_Blue,    29, 21)
	intro_place_prop(g, .Ammo_Stack,      32, 21)
	intro_place_prop(g, .Barrel_Red,      35, 21)
	intro_place_prop(g, .Napalm_Can,      35, 17)
	intro_place_prop(g, .Watch_Spotlight, 33, 17)
	intro_place_prop(g, .Barrel_Red,      39, 21)
	intro_place_prop(g, .Propane_Blue,    40, 21)
	intro_place_prop(g, .Ammo_Stack,      42, 21)
	intro_place_prop(g, .Campfire,        38, 21)
	intro_place_prop(g, .Crate,           51, 21)
	intro_place_prop(g, .Barrel_Red,      52, 21)

	// Village Chickens & Pigs ready to panic!
	spawn_critter(g, .Chicken, {22.5 * TILE_SIZE, 22.0 * TILE_SIZE})
	spawn_critter(g, .Chicken, {30.0 * TILE_SIZE, 21.0 * TILE_SIZE})
	spawn_critter(g, .Pig,     {37.8 * TILE_SIZE, 21.0 * TILE_SIZE})
	spawn_critter(g, .Chicken, {41.5 * TILE_SIZE, 21.0 * TILE_SIZE})
	spawn_critter(g, .Pig,     {43.2 * TILE_SIZE, 21.0 * TILE_SIZE})

	// Hostile Outpost Garrison (ready to get obliterated in 2K Gore!)
	enemy_spawns := [11]struct{ kind: Enemy_Kind, tx, gy: i32 }{
		{.Mook,     25, 21},
		{.Dog,      26, 21},
		{.Mook,     28, 21},
		{.Heavy,    31, 21},
		{.Mook,     34, 21},
		{.Sniper,   36, 17},
		{.Heavy,    34, 17},
		{.Kamikaze, 38, 21},
		{.Mook,     40, 21},
		{.Turret,   43, 21},
		{.Mook,     52, 21},
	}
	for es in enemy_spawns {
		e := spawn_enemy(g, es.kind, {f32(es.tx) * TILE_SIZE + 16.0, f32(es.gy) * TILE_SIZE - 18.0})
		if e != nil {
			e.facing = -1
			e.patrol_min_x = e.pos.x - 48
			e.patrol_max_x = e.pos.x + 48
		}
	}

	// Setup Intro State: Swooping Viper Huey Chopper + All 6 Bros staggered drop!
	g.intro = Intro_State{
		timer          = 0,
		chopper_pos    = {6.0 * TILE_SIZE, 11.2 * TILE_SIZE},
		chopper_vel    = {330.0, 20.0},
		chopper_active = true,
	}

	drop_order := [BRO_COUNT]struct{ bro: Bro_Kind, delay: f32, spd: f32 }{
		{.Rambro,    1.05, 196.0},
		{.Commando,  1.16, 182.0},
		{.Brode,     1.26, 230.0},
		{.MacBrover, 1.38, 176.0},
		{.Ash,       1.48, 190.0},
		{.Snibro,    1.58, 168.0},
	}
	for i in 0 ..< BRO_COUNT {
		g.intro.bros[i] = Intro_Bro{
			active       = false,
			bro          = drop_order[i].bro,
			facing       = 1.0,
			drop_delay   = drop_order[i].delay,
			target_speed = drop_order[i].spd,
		}
	}

	// Start camera framing the outpost + incoming left sky
	g.cam.zoom = 1.0
	g.cam.pos = {21.0 * TILE_SIZE, 18.0 * TILE_SIZE}
	g.cam.shake = 0
	g.cam.shake_off = {0, 0}
}

intro_trigger_title_slam :: proc(g: ^Game_State) {
	if g.intro.title_slammed { return }
	g.intro.title_slammed = true
	g.intro.title_slam_t = 0
	g.intro.impact_flash = 1.0
	g.cam.shake = max(g.cam.shake, 22.0)
	g.time_scale = 1.0
	g.slowmo_timer = 0
	g.hitstop_timer = 0

	audio_play(.Exp_Heavy, 1.0)
	if !g.intro.title_vo_played {
		g.intro.title_vo_played = true
		audio_play_vo(.Ann_Intro_Title, .Announcer_Critical, 1.15)
	}
}

@(private="file")
intro_step_bro_physics :: proc(g: ^Game_State, b: ^Intro_Bro, dt: f32) {
	if !b.active { return }
	b.fire_t    = max(0, b.fire_t - dt)
	b.melee_t   = max(0, b.melee_t - dt)
	b.special_t = max(0, b.special_t - dt)
	if b.flip_t > 0 {
		b.flip_t = max(0, b.flip_t - dt)
	}

	// Gravity & solid ground collision (same 0-deg flat ground feel as players)
	b.vel.y = min(b.vel.y + GRAVITY * dt, MAX_FALL_SPEED)

	// Horizontal step with automatic step-up / hop over low steps & craters
	nx := b.pos.x + b.vel.x * dt
	foot_ty := i32((b.pos.y + 13.0) / TILE_SIZE)
	ahead_tx := i32((nx + b.facing * 12.0) / TILE_SIZE)
	if b.on_ground && world_is_solid(&g.world, ahead_tx, foot_ty - 1) && !world_is_solid(&g.world, ahead_tx, foot_ty - 2) {
		b.vel.y = -340.0
		b.on_ground = false
	} else if !world_is_solid(&g.world, ahead_tx, foot_ty - 1) {
		b.pos.x = nx
	} else {
		// Hop over obstacles aggressively!
		if b.on_ground {
			b.vel.y = -420.0
			b.on_ground = false
		}
	}

	// Vertical step
	ny := b.pos.y + b.vel.y * dt
	if b.vel.y >= 0 {
		probe_ty := i32((ny + 14.0) / TILE_SIZE)
		probe_tx := i32(b.pos.x / TILE_SIZE)
		if world_is_solid(&g.world, probe_tx, probe_ty) || world_is_bridge(&g.world, probe_tx, probe_ty) {
			was_air := !b.on_ground
			b.pos.y = f32(probe_ty) * TILE_SIZE - 14.0
			b.vel.y = 0
			b.on_ground = true
			if was_air {
				spawn_vfx_burst(g, .Landing_Dust, {b.pos.x, b.pos.y + 13.0}, 34, 48, 0.20)
			}
		} else {
			b.pos.y = ny
			b.on_ground = false
		}
	} else {
		b.pos.y = ny
		b.on_ground = false
	}

	// Keep Bros safely on screen
	b.pos.x = clamp(b.pos.x, 4.0 * TILE_SIZE, f32(g.world.w - 4) * TILE_SIZE)
	if b.pos.y > f32(g.world.h - 2) * TILE_SIZE {
		b.pos.y = 20.0 * TILE_SIZE
		b.vel.y = -360.0
	}

	if b.on_ground && math.abs(b.vel.x) > 12.0 {
		b.run_t += dt * 13.0
	}
}

intro_update :: proc(g: ^Game_State, real_dt: f32) {
	if g.screen != .Intro_Preview { return }

	// Handle brief exit flash into Main Menu
	if g.intro.exiting {
		g.intro.exit_timer += real_dt
		if g.intro.exit_timer >= 0.20 {
			g.screen = .Main_Menu
			g.menu_cursor = 0
			g.time_scale = 1.0
			g.intro.exiting = false
		}
		return
	}

	if g.intro.impact_flash > 0 {
		g.intro.impact_flash = max(0, g.intro.impact_flash - real_dt * 2.4)
	}

	if g.slowmo_timer > 0 {
		g.slowmo_timer -= real_dt
		if g.slowmo_timer <= 0 { g.time_scale = 1.0 }
	} else {
		g.time_scale += (1.0 - g.time_scale) * min(1.0, real_dt * 5.0)
	}

	dt := real_dt * g.time_scale
	g.intro.timer += real_dt
	g.mission_timer += dt
	t := g.intro.timer

	// 1. Swooping Viper Huey Chopper flight & rotor wash
	if g.intro.chopper_active {
		g.intro.chopper_rotor += real_dt * 36.0
		if t < 1.15 {
			// Swoop in fast from left sky toward drop zone (tx=18.5)
			g.intro.chopper_pos.x += (18.5 * TILE_SIZE - g.intro.chopper_pos.x) * min(1.0, real_dt * 3.8)
			g.intro.chopper_pos.y += (14.4 * TILE_SIZE - g.intro.chopper_pos.y) * min(1.0, real_dt * 3.4)
		} else if t < 2.15 {
			// Hover steady during rapid 6-Bro drop
			g.intro.chopper_pos.x += 55.0 * dt
			g.intro.chopper_pos.y = 14.4 * TILE_SIZE + math.sin(t * 7.0) * 5.0
		} else {
			// Climb & bank right across the sunset sky!
			g.intro.chopper_pos.x += 265.0 * dt
			g.intro.chopper_pos.y -= 78.0 * dt
			if g.intro.chopper_pos.x > f32(g.world.w + 10) * TILE_SIZE {
				g.intro.chopper_active = false
			}
		}

		// Rotor wash dust beneath chopper when low
		if t > 0.5 && t < 2.4 && i32(t * 18) % 2 == 0 {
			spawn_vfx_burst(g, .Chopper_Rotor_Wind, {g.intro.chopper_pos.x + rng_range(&g.rng_state, -48, 48), 21.8 * TILE_SIZE}, 44, 66, 0.22, 1.0, 0, {rng_range(&g.rng_state, -60, 60), -18})
		}
	}

	// 2. Announcer VO #1: "DEPLOY THE BROS!"
	if !g.intro.deploy_vo_played && t >= 0.42 {
		g.intro.deploy_vo_played = true
		audio_play_vo(.Ann_Intro_Deploy, .Announcer_Critical, 1.1)
	}

	// 3. Staggered 6-Bro Drop from Chopper!
	for i in 0 ..< BRO_COUNT {
		b := &g.intro.bros[i]
		if !b.dropped && t >= b.drop_delay {
			b.dropped = true
			b.active = true
			b.pos = g.intro.chopper_pos + {f32(i - 2) * 14.0, 26.0}
			b.vel = {b.target_speed * 0.72, 60.0}
			b.facing = 1.0
			spawn_vfx_burst(g, .Freedom_Rescue_Aura, b.pos, 32, 54, 0.26, 1.0, 0, {0, -10}, true)
		}
	}

	// 4. Choreographed 6-Bro Combat Assault Beats (single-take mayhem!)
	if !g.intro.title_slammed {
		// Beat 1 (t=1.80s): Squad lands & charges — chickens panic, Rambro opens M60 fire!
		if g.intro.wave_stage == 0 && t >= 1.80 {
			g.intro.wave_stage = 1
			critters_panic_in_radius(g, {26.0 * TILE_SIZE, 21.0 * TILE_SIZE}, 750.0)
			spawn_float_text(g, g.intro.bros[0].pos + {0, -34}, "LOCK & LOAD!", {255, 224, 64, 255}, 1.15)
		}

		// Continuous action for all 6 Bros between t=1.85s and t=5.80s
		if t >= 1.85 && t <= 5.80 {
			for i in 0 ..< BRO_COUNT {
				b := &g.intro.bros[i]
				if !b.active { continue }
				// Stop spreading too far past the central fortress
				max_x := (36.0 + f32(i) * 1.6) * TILE_SIZE
				if b.pos.x < max_x {
					b.vel.x = b.target_speed
				} else {
					b.vel.x *= 0.85
				}
			}

			// Rambro M60 rapid bursts
			rambro := &g.intro.bros[0]
			if rambro.active && rambro.fire_t <= 0 && t < 5.4 {
				rambro.fire_t = 0.14
				muzzle := rambro.pos + {22, -2}
				spawn_projectile(g, .Bullet, 0, muzzle, {660.0, rng_range(&g.rng_state, -28, 28)}, 26, 0.9)
				spawn_vfx_burst(g, .M60_Muzzle, muzzle + {6, 0}, 36, 46, 0.10, 1.0, 0, {}, true)
				audio_play(.MG_Shot, 0.65)
			}

			// Commando Bro Bazooka shots tearing up barrels & watchtower!
			commando := &g.intro.bros[1]
			if commando.active && commando.fire_t <= 0 && (t >= 2.25 && t <= 5.2) {
				commando.fire_t = 0.82
				muzzle := commando.pos + {22, -4}
				vy: f32 = -75.0 if t > 3.1 else -15.0
				spawn_projectile(g, .Rocket, 0, muzzle, {450.0, vy}, 75, 1.6)
				spawn_vfx_burst(g, .Bazooka_Backblast, commando.pos + {-20, -4}, 40, 56, 0.18, -1.0, 0, {}, true)
				audio_play(.Bazooka, 0.85)
			}

			// Ash Brolliams Boomstick blasts + Chainsaw sparks
			ash := &g.intro.bros[4]
			if ash.active && ash.fire_t <= 0 && t >= 2.55 && t <= 5.2 {
				ash.fire_t = 0.65
				muzzle := ash.pos + {20, -2}
				for p_idx in 0 ..< 4 {
					spread := (f32(p_idx) - 1.5) * 42.0
					spawn_projectile(g, .Bullet, 0, muzzle, {520.0, spread}, 22, 0.45)
				}
				spawn_vfx_burst(g, .Shotgun_Cone, muzzle + {10, 0}, 44, 58, 0.14, 1.0, 0, {}, true)
				audio_play(.Shotgun, 0.72)
			}
		}

		// Beat 2 (t=2.55s): First explosive barrel chain at Checkpoint Booth!
		if g.intro.wave_stage == 1 && t >= 2.55 {
			g.intro.wave_stage = 2
			create_explosion(g, {26.8 * TILE_SIZE, 20.4 * TILE_SIZE}, 92.0, 120.0, 0, true)
		}

		// Beat 3 (t=3.15s): The Brode blazing Katana Phantom Dash through enemy squad!
		if g.intro.wave_stage == 2 && t >= 3.15 {
			g.intro.wave_stage = 3
			brode := &g.intro.bros[2]
			if brode.active {
				brode.melee_t = 0.36
				brode.vel.x = 460.0
				brode.vel.y = -130.0
				brode.on_ground = false
				spawn_vfx_burst(g, .Phantom_Dash, brode.pos, 64, 92, 0.30, 1.0, 0, {-40, 0}, true)
				spawn_vfx_burst(g, .Katana_Slash, brode.pos + {26, 0}, 62, 86, 0.24, 1.0, 0, {60, 0}, true)
				spawn_float_text(g, brode.pos + {0, -36}, "SLICE & DICE!", {255, 232, 88, 255}, 1.1)
				audio_play(.Katana, 0.9)
			}
		}

		// Beat 4 (t=3.65s): MacBrover dynamite blast + Snibro funny 360-deg mid-air Double-Jump Flip!
		if g.intro.wave_stage == 3 && t >= 3.65 {
			g.intro.wave_stage = 4
			create_explosion(g, {32.2 * TILE_SIZE, 20.2 * TILE_SIZE}, 105.0, 130.0, 0, true)

			// Snibro does our signature funny Double-Jump 360 flip!
			snibro := &g.intro.bros[5]
			if snibro.active {
				snibro.vel.y = -430.0
				snibro.vel.x = 210.0
				snibro.on_ground = false
				snibro.flip_t = 0.46
				snibro.flip_dir = 1.0
				spawn_vfx_burst(g, .Hitstop_Starburst, snibro.pos, 40, 74, 0.24, 1.0, 0, {}, true, {255, 235, 110, 255})
				spawn_float_text(g, snibro.pos + {0, -38}, "FREEDOM FLIP!!", {255, 224, 72, 255}, 1.15)
			}
		}

		// Beat 5 (t=4.35s): Watchtower blasted apart + Molotov & Propane rocket chaos!
		if g.intro.wave_stage == 4 && t >= 4.35 {
			g.intro.wave_stage = 5
			create_explosion(g, {35.2 * TILE_SIZE, 17.2 * TILE_SIZE}, 118.0, 150.0, 0, true)
			spawn_projectile(g, .Molotov, 0, g.intro.bros[4].pos + {16, -12}, {260.0, -240.0}, 45, 2.0)
			audio_play(.Airstrike_Whistle, 0.9)
		}

		// Beat 6 (t=5.10s): Bridge & Stilt Hut chain explosion!
		if g.intro.wave_stage == 5 && t >= 5.10 {
			g.intro.wave_stage = 6
			create_explosion(g, {40.4 * TILE_SIZE, 20.2 * TILE_SIZE}, 125.0, 160.0, 0, true)
			critters_panic_in_radius(g, {40.4 * TILE_SIZE, 20.2 * TILE_SIZE}, 800.0)
		}

		// Beat 7 (t=5.75s): CLIMAX MEGA-AIRSTRIKE + SLOW-MO!
		if g.intro.wave_stage == 6 && t >= 5.75 {
			g.intro.wave_stage = 7
			cx := 35.5 * TILE_SIZE
			cy := 19.6 * TILE_SIZE
			create_explosion(g, {cx - 56, cy}, 135.0, 220.0, 0, true)
			create_explosion(g, {cx + 56, cy - 10}, 140.0, 220.0, 0, true)
			spawn_vfx_burst(g, .Airstrike_Nuke, {cx, cy - 30}, 130, 240, 0.72, 1.0, 0, {0, -18}, true)
			spawn_vfx_burst(g, .Ground_Shockwave, {cx, cy + 16}, 90, 240, 0.48, 1.0, 0, {}, true)
			g.time_scale = 0.36
			g.slowmo_timer = 0.58
			g.cam.shake = 22.0
		}

		// Beat 8 (t=6.35s): TITLE SLAM + "BROCALYPSE NOW!!"
		if t >= INTRO_SLAM_TIME {
			intro_trigger_title_slam(g)
		}
	} else {
		// Living Title Hold: keep embers, smoke & celebratory fireworks alive over the cratered battlefield!
		g.intro.title_slam_t += real_dt
		g.intro.firework_timer -= real_dt
		if g.intro.firework_timer <= 0 {
			g.intro.firework_timer = rng_range(&g.rng_state, 0.55, 1.15)
			fx := g.cam.pos.x + rng_range(&g.rng_state, -290, 290)
			fy := g.cam.pos.y + rng_range(&g.rng_state, -145, -45)
			fw_colors := [3]rl.Color{{245, 52, 52, 255}, {255, 250, 240, 255}, {64, 145, 255, 255}}
			col := fw_colors[rng_next(&g.rng_state) % 3]
			for _ in 0 ..< 16 {
				ang := rng_range(&g.rng_state, 0, math.TAU)
				spd := rng_range(&g.rng_state, 50, 175)
				spawn_particle(g, .Spark, {fx, fy}, {math.cos(ang) * spd, math.sin(ang) * spd}, rng_range(&g.rng_state, 2.5, 4.8), col, rng_range(&g.rng_state, 0.45, 0.85))
			}
		}
		// Subtle rising battlefield smoke plumes
		if i32(g.intro.title_slam_t * 14) % 4 == 0 && rng_range(&g.rng_state, 0, 1) < 0.25 {
			sx := g.cam.pos.x + rng_range(&g.rng_state, -220, 220)
			spawn_vfx_burst(g, .Smoke_Plume, {sx, 20.5 * TILE_SIZE}, 28, 64, 0.85, 1.0, 0, {rng_range(&g.rng_state, -12, 12), -34})
		}
	}

	// 5. Step all 6 Intro Bros + live world simulation (destructible tiles, props, enemies, critters, gore, particles!)
	for i in 0 ..< BRO_COUNT {
		intro_step_bro_physics(g, &g.intro.bros[i], dt)
	}
	world_update(g, dt)
	projectiles_update(g, dt)
	enemies_update(g, dt)
	particles_update(g, dt)

	// 6. Smooth cinematic camera tracking across the 6-Bro assault
	target_x := clamp(21.0 * TILE_SIZE + t * 2.45 * TILE_SIZE, 20.0 * TILE_SIZE, 36.0 * TILE_SIZE)
	target_y: f32 = 18.2 * TILE_SIZE
	if g.intro.title_slammed {
		target_x = 34.5 * TILE_SIZE + math.sin(g.intro.title_slam_t * 0.45) * 32.0
		target_y = 17.6 * TILE_SIZE
	}
	g.cam.pos.x += (target_x - g.cam.pos.x) * min(1.0, real_dt * 4.0)
	g.cam.pos.y += (target_y - g.cam.pos.y) * min(1.0, real_dt * 4.0)

	if g.cam.shake > 0.1 {
		g.cam.shake_off = {
			rng_range(&g.rng_state, -g.cam.shake, g.cam.shake),
			rng_range(&g.rng_state, -g.cam.shake, g.cam.shake),
		}
		g.cam.shake *= math.pow(f32(0.002), real_dt)
	} else {
		g.cam.shake = 0
		g.cam.shake_off = {0, 0}
	}
}

// ============================================================================
// World-Space Rendering for Intro Actors (Swooping Huey + All 6 Animated Bros)
// ============================================================================
render_intro_world_actors :: proc(g: ^Game_State) {
	// 1. All 6 Animated 2K Hi-Bit Bros!
	for i in 0 ..< BRO_COUNT {
		b := &g.intro.bros[i]
		if !b.active { continue }

		feet_y := b.pos.y + 14.0
		if b.on_ground {
			draw_grounding_shadow(g, b.pos.x, feet_y, 32.0)
		}

		tex := g_sprites.bro_anims[b.bro]
		if tex.id != 0 {
			frame: i32 = 0
			if b.flip_t > 0 {
				frame = 10
			} else if b.melee_t > 0 {
				frame = 12
			} else if b.fire_t > 0.06 {
				frame = 11
			} else if !b.on_ground {
				frame = 8 if b.vel.y < 0 else 9
			} else if math.abs(b.vel.x) > 12.0 {
				frame = 2 + (i32(math.floor(b.run_t)) % 6)
			} else if g.intro.title_slammed {
				frame = 15 // Victory Flex!
			} else {
				frame = i32(math.floor(g.mission_timer * 2.4 + f32(i))) % 2
			}

			src := anim_frame_src_rect(frame, b.facing)
			spr_sz: f32 = 64.0
			cx := b.pos.x
			cy := feet_y - spr_sz * HIBIT_160_BOT_RATIO + spr_sz * 0.5 + 3.0

			if b.flip_t > 0 {
				prog := 1.0 - clamp(b.flip_t / 0.46, 0.0, 1.0)
				rot := prog * 360.0 * b.flip_dir
				// Golden comedy-flip afterimages!
				for g_idx in 1 ..= 2 {
					a_rot := max(0.0, prog - f32(g_idx) * 0.09) * 360.0 * b.flip_dir
					rl.DrawTexturePro(tex, src, {cx - b.vel.x * f32(g_idx) * 0.025, cy, spr_sz, spr_sz}, {spr_sz * 0.5, spr_sz * 0.5}, a_rot, {255, 226, 95, u8(135 - g_idx * 40)})
				}
				rl.DrawTexturePro(tex, src, {cx, cy, spr_sz, spr_sz}, {spr_sz * 0.5, spr_sz * 0.5}, rot, rl.WHITE)
			} else {
				rl.DrawTexturePro(tex, src, {cx, cy, spr_sz, spr_sz}, {spr_sz * 0.5, spr_sz * 0.5}, 0, rl.WHITE)
			}
		}

		if b.on_ground {
			draw_turf_overlap(g, b.pos.x, feet_y, 32.0)
		}
	}

	// 2. Swooping Viper Huey War-Chopper
	if g.intro.chopper_active {
		tex := g_sprites.act1_viper_chopper_2k if g_sprites.act1_viper_chopper_2k.id != 0 else g_sprites.chopper_2k
		if tex.id != 0 {
			cw: f32 = 210.0
			ch: f32 = 210.0 * (f32(tex.height) / f32(max(tex.width, 1)))
			tilt: f32 = 9.0 if g.intro.timer < 1.2 else (2.0 if g.intro.timer < 2.15 else -8.0)
			// Flip horizontally so chopper faces RIGHT (flying left -> right)
			src := rl.Rectangle{0, 0, -f32(tex.width), f32(tex.height)}
			rl.DrawTexturePro(tex, src, {g.intro.chopper_pos.x, g.intro.chopper_pos.y, cw, ch}, {cw * 0.5, ch * 0.5}, tilt, rl.WHITE)

			// Animated spinning top rotor blur streak
			r_len := 68.0 + math.sin(g.intro.chopper_rotor) * 28.0
			rx := g.intro.chopper_pos.x
			ry := g.intro.chopper_pos.y - ch * 0.34
			rl.DrawRectanglePro({rx, ry, r_len * 2.0, 4.5}, {r_len, 2.25}, tilt, {225, 232, 240, 175})
		}
	}
}

// ============================================================================
// Screen-Space Cinematic Overlay: Letterbox Bars, 2K Logo Slam & PRESS ANY KEY
// ============================================================================
@(private="file")
intro_any_input_pressed :: proc() -> bool {
	// Ignore fullscreen / quit meta shortcuts
	cmd_held := rl.IsKeyDown(.LEFT_SUPER) || rl.IsKeyDown(.RIGHT_SUPER)
	if cmd_held { return false }

	k := rl.GetKeyPressed()
	if k != .KEY_NULL && k != .F11 && k != .LEFT_ALT && k != .RIGHT_ALT && k != .LEFT_SUPER && k != .RIGHT_SUPER {
		return true
	}
	if rl.IsMouseButtonPressed(.LEFT) || rl.IsMouseButtonPressed(.RIGHT) {
		return true
	}
	if rl.IsGamepadAvailable(0) {
		if rl.IsGamepadButtonPressed(0, .RIGHT_FACE_DOWN) || rl.IsGamepadButtonPressed(0, .MIDDLE_RIGHT) {
			return true
		}
	}
	return false
}

ui_intro_overlay :: proc(g: ^Game_State, sw, sh: f32, allow_input: bool) {
	s := max(0.75, sh / 900.0)
	t_now := f32(rl.GetTime())

	// 1. Cinematic Widescreen Letterbox Bars (present during assault, smoothly retract after Title Slam!)
	bar_frac: f32 = 1.0
	if g.intro.title_slammed {
		bar_frac = clamp(1.0 - g.intro.title_slam_t / 0.45, 0.0, 1.0)
	}
	bar_h := sh * 0.115 * bar_frac
	if bar_h > 1.0 {
		rl.DrawRectangle(0, 0, i32(sw), i32(bar_h), {6, 8, 14, 248})
		rl.DrawRectangle(0, i32(sh - bar_h), i32(sw), i32(bar_h) + 2, {6, 8, 14, 248})
		rl.DrawRectangle(0, i32(bar_h) - 2, i32(sw), 2, {212, 42, 34, 180})
		rl.DrawRectangle(0, i32(sh - bar_h), i32(sw), 2, {255, 206, 64, 180})
	}

	// Subtle top-left live operation stamp + bottom-right [ANY KEY TO SKIP] during assault
	if !g.intro.title_slammed {
		if g.intro.timer > 0.20 {
			rec_blink := i32(g.intro.timer * 3.0) % 2 == 0
			if rec_blink {
				rl.DrawCircle(i32(34 * s), i32(bar_h * 0.5), 6.0 * s, {235, 42, 38, 255})
			}
			op_lbl := cstring("OPERATION FREEDOM // LIVE COMBAT FEED")
			draw_shadow_text(op_lbl, i32(50 * s), i32(bar_h * 0.5 - 9 * s), i32(18 * s), {235, 226, 200, 235})
		}

		skip_lbl := cstring("[ANY KEY / CLICK TO SKIP]")
		sf := i32(15 * s)
		stw := ui_measure_text(skip_lbl, sf, .Pixel)
		alpha := u8(165 + int(math.sin(t_now * 4.5) * 60.0))
		ui_draw_text(skip_lbl, i32(sw) - stw - i32(28 * s), i32(sh - bar_h * 0.5 - 9 * s), sf, {255, 226, 120, alpha}, .Pixel)
	}

	// 2. Title Slam & Living "PRESS ANY KEY TO LIBERATE" Overlay!
	if g.intro.title_slammed {
		st := g.intro.title_slam_t

		// Cinematic dark vignette over smoking battlefield so the Chrome-Fire logo POPS!
		vig_a := u8(clamp(st * 3.0, 0.0, 1.0) * 145.0)
		rl.DrawRectangleGradientV(0, 0, i32(sw), i32(sh), {8, 10, 18, vig_a}, {14, 8, 14, u8(f32(vig_a) * 0.88)})

		// Elastic Slam Scale (2.35x -> 0.94x -> 1.00x in 0.28s)
		slam_scale: f32 = 1.0
		if st < 0.22 {
			p := st / 0.22
			slam_scale = 2.35 - (2.35 - 0.93) * (1.0 - (1.0 - p) * (1.0 - p))
		} else if st < 0.36 {
			p := (st - 0.22) / 0.14
			slam_scale = 0.93 + 0.07 * p
		}

		// Screaming USA Eagle + Twin Waving USA Flags bursting behind the logo!
		eagle_in := clamp((st - 0.06) / 0.30, 0.0, 1.0)
		if eagle_in > 0.01 {
			ebob := math.sin(t_now * 2.6) * 5.0 * s
			ea := u8(eagle_in * 245.0)
			draw_usa_emblem(0, sw * 0.5, sh * 0.22 + ebob, 265.0 * s * (0.75 + 0.25 * eagle_in), 1.0, 0, {255, 255, 255, ea})
			flag_off := (405.0 + (1.0 - eagle_in) * 90.0) * s
			draw_usa_emblem(1, sw * 0.5 - flag_off, sh * 0.36, 175.0 * s, -1.0, -7.0 + math.sin(t_now * 3.4) * 3.0, {255, 255, 255, ea})
			draw_usa_emblem(1, sw * 0.5 + flag_off, sh * 0.36, 175.0 * s,  1.0,  7.0 - math.sin(t_now * 3.4) * 3.0, {255, 255, 255, ea})
		}

		// Bespoke 2K Hi-Bit Chrome-and-Fire "BROCALYPSE NOW" Logo!
		logo_cy := sh * 0.42
		if g_sprites.title_logo_2k.id != 0 {
			logo := g_sprites.title_logo_2k
			base_w := 740.0 * s
			lw := base_w * slam_scale
			lh := lw * (f32(logo.height) / f32(max(logo.width, 1)))
			bob := math.sin(t_now * 2.2) * 3.5 * s
			rl.DrawTexturePro(logo, {0, 0, f32(logo.width), f32(logo.height)},
				{sw * 0.5 - lw * 0.5, logo_cy - lh * 0.5 + bob, lw, lh}, {0, 0}, 0, rl.WHITE)
		} else {
			tf := i32(96 * s * slam_scale)
			title := cstring("BROCALYPSE NOW")
			ui_draw_text_centered(title, i32(sw * 0.5), i32(logo_cy - f32(tf) * 0.5), tf, {255, 224, 64, 255}, .Display)
		}

		// Patriotic Stars & Stripes Ribbon + 80s Action Tagline
		if st >= 0.25 {
			fade := clamp((st - 0.25) / 0.30, 0.0, 1.0)
			a := u8(fade * 255.0)
			rib_y := sh * 0.655
			draw_usa_stripe_bar(sw * 0.5 - 350.0 * s * fade, rib_y, 700.0 * s * fade, 9.0 * s)

			tag := cstring("80s DESTRUCTIBLE ACTION  //  TOTAL FREEDOM")
			tag_f := i32(22 * s)
			ui_draw_text_centered(tag, i32(sw * 0.5), i32(rib_y + 20.0 * s), tag_f, {255, 232, 150, a}, .Display)
		}

		// Pulsing "PRESS ANY KEY TO LIBERATE" Arcade Prompt
		if st >= 0.55 {
			pulse := 0.5 + 0.5 * math.sin(t_now * 5.2)
			pw := 500.0 * s
			ph := 58.0 * s
			px := (sw - pw) * 0.5
			py := sh * 0.77
			border := rl.Color{255, u8(195 + int(pulse * 55)), u8(52 + int(pulse * 48)), 255}
			bg := rl.Color{u8(148 + int(pulse * 42)), 26, 24, 232}
			draw_hibit_panel(px, py, pw, ph, s, border, bg, true)
			draw_usa_emblem(2, px + 34 * s, py + ph * 0.5 + 2 * s, 34 * s)
			draw_usa_emblem(2, px + pw - 34 * s, py + ph * 0.5 + 2 * s, 34 * s)

			prompt := cstring("PRESS ANY KEY TO LIBERATE")
			pf := i32(22 * s)
			ui_draw_text_centered(prompt, i32(sw * 0.5), i32(py + 19 * s), pf, rl.WHITE, .Display)
		}
	}

	// 3. Impact Flash (on Title Slam or Exit into Main Menu)
	if g.intro.impact_flash > 0.01 {
		rl.DrawRectangle(0, 0, i32(sw), i32(sh), {255, 238, 190, u8(g.intro.impact_flash * 190.0)})
	}
	if g.intro.exiting {
		ef := clamp(g.intro.exit_timer / 0.20, 0.0, 1.0)
		rl.DrawRectangle(0, 0, i32(sw), i32(sh), {14, 16, 26, u8(ef * 255.0)})
	}

	// 4. Input Handling: Skip assault -> Title Slam; Any key on Title Slam -> Main Menu!
	if allow_input && !g.intro.exiting && intro_any_input_pressed() {
		if !g.intro.title_slammed {
			if rl.IsKeyPressed(.ESCAPE) {
				// Esc skips straight into Main Menu immediately
				audio_play(.Menu_Select, 1.0)
				g.intro.exiting = true
				g.intro.exit_timer = 0
			} else if g.intro.timer >= 0.30 {
				intro_trigger_title_slam(g)
			}
		} else if g.intro.title_slam_t >= 0.30 {
			audio_play(.Menu_Select, 1.0)
			audio_play(.Exp_Small, 0.75)
			g.intro.exiting = true
			g.intro.exit_timer = 0
		}
	}
}
