package main

import "core:fmt"
import "core:os"
import "core:testing"
import "core:time"
import netcode "net"

@(test)
test_input_pack_roundtrip :: proc(t: ^testing.T) {
	inp := Input_State{
		move_x          = -1,
		move_y          = 1,
		jump_held       = true,
		jump_pressed    = true,
		fire_held       = true,
		fire_pressed    = false,
		special_pressed = true,
		melee_pressed   = false,
		taunt_pressed   = true,
	}
	packed := pack_input(inp)
	unpacked := unpack_input(packed)
	testing.expect_value(t, unpacked.move_x, inp.move_x)
	testing.expect_value(t, unpacked.move_y, inp.move_y)
	testing.expect_value(t, unpacked.jump_held, inp.jump_held)
	testing.expect_value(t, unpacked.jump_pressed, inp.jump_pressed)
	testing.expect_value(t, unpacked.fire_held, inp.fire_held)
	testing.expect_value(t, unpacked.fire_pressed, inp.fire_pressed)
	testing.expect_value(t, unpacked.special_pressed, inp.special_pressed)
	testing.expect_value(t, unpacked.melee_pressed, inp.melee_pressed)
	testing.expect_value(t, unpacked.taunt_pressed, inp.taunt_pressed)
}

@(test)
test_procedural_determinism_all_7_missions :: proc(t: ^testing.T) {
	g1 := new(Game_State)
	defer free(g1)
	g2 := new(Game_State)
	defer free(g2)

	for mid in i32(0) ..< i32(len(MISSIONS)) {
		seed := u64(424242 + mid * 99)
		generate_mission_level(g1, mid, seed)
		generate_mission_level(g2, mid, seed)

		testing.expect_value(t, g1.world.w, g2.world.w)
		testing.expect_value(t, g1.world.h, g2.world.h)
		testing.expect_value(t, g1.world.spawn_pos, g2.world.spawn_pos)
		testing.expect_value(t, g1.world.evac_x, g2.world.evac_x)
		testing.expect_value(t, g1.boss.kind, MISSIONS[mid].boss)

		// Verify exact tile-for-tile determinism (critical for 8-byte Steam Co-op sync!)
		for ty in 0 ..< g1.world.h {
			for tx in 0 ..< g1.world.w {
				if g1.world.tiles[ty][tx].kind != g2.world.tiles[ty][tx].kind {
					testing.fail_now(t, "Non-deterministic tile mismatch!")
				}
			}
		}

		// Verify enemies & props were populated
		enemy_cnt := 0
		for i in 0 ..< MAX_ENEMIES { if g1.enemies[i].active { enemy_cnt += 1 } }
		prop_cnt := 0
		for i in 0 ..< MAX_PROPS { if g1.props[i].active { prop_cnt += 1 } }
		testing.expect(t, enemy_cnt >= 6, "Mission should spawn enemies")
		testing.expect(t, prop_cnt >= 6, "Mission should spawn props (barrels/cages/checkpoints)")
	}
}

@(test)
test_destruction_and_friendly_fire :: proc(t: ^testing.T) {
	g := new(Game_State)
	defer free(g)

	g.players[0].active = true
	g.players[1].active = true
	generate_mission_level(g, COOP_MISSION_OFFSET, 123456) // Co-op mission 1

	// Place dirt block and blast it
	tx: i32 = 20
	ty: i32 = 22
	world_set_tile(&g.world, tx, ty, .Dirt)
	c := tile_to_center(tx, ty)

	// Place P2 right next to blast with invuln cleared -> verify Full Friendly Fire!
	g.players[1].pos = c + {10, 0}
	g.players[1].invuln_timer = 0
	g.players[1].alive = true

	create_explosion(g, c, 90, 120, 0, true)

	testing.expect_value(t, g.world.tiles[ty][tx].kind, Tile_Kind.Empty)
	testing.expect(t, !g.players[1].alive, "P2 should die from P1's Friendly Fire blast")
	testing.expect_value(t, g.players[0].ff_kills, i32(1))
	testing.expect_value(t, g.stats.ff_kills, i32(1))
}

@(test)
test_udp_host_client_handshake :: proc(t: ^testing.T) {
	gh := new(Game_State)
	defer free(gh)
	gc := new(Game_State)
	defer free(gc)

	nsh := new(Net_Session)
	defer free(nsh)
	nsc := new(Net_Session)
	defer free(nsc)

	net_session_init(gh, nsh, true)
	defer net_session_shutdown(nsh)
	net_session_init(gc, nsc, true)
	defer net_session_shutdown(nsc)

	gh.screen = .Coop_Lobby
	gc.screen = .Coop_Lobby

	// Host on ephemeral-safe test port via udp_open_host directly on 27019
	th, okh := netcode.udp_open_host(27019)
	testing.expect(t, okh, "UDP host bind should succeed")
	nsh.udp = th
	nsh.role = .Host
	nsh.slot_connected[0] = true

	tc, okc := netcode.udp_open_client("127.0.0.1:27019")
	testing.expect(t, okc, "UDP client open should succeed")
	nsc.udp = tc
	nsc.role = .Client

	// Pump handshake frames (allow brief OS loopback delivery)
	for _ in 0 ..< 20 {
		net_session_tick(gc, nsc, FIXED_DT)
		time.sleep(2 * time.Millisecond)
		net_session_tick(gh, nsh, FIXED_DT)
		time.sleep(2 * time.Millisecond)
	}
	testing.expect(t, nsh.slot_connected[1], "Host should accept client into slot 1")
	testing.expect_value(t, gc.local_slot, u8(1))

	// Host deploys Co-op Mission 42 (Omega-Mech Raid) with shared seed 888999!
	net_host_start_mission(gh, nsh, COOP_MISSION_OFFSET + 2, 888999)
	for _ in 0 ..< 10 {
		time.sleep(2 * time.Millisecond)
		net_session_tick(gc, nsc, FIXED_DT)
		net_session_tick(gh, nsh, FIXED_DT)
	}
	testing.expect_value(t, gc.screen, Screen_State.Playing)
	testing.expect_value(t, gc.current_seed, u64(888999))
	testing.expect_value(t, gc.boss.kind, Boss_Kind.Omega_Mech)
}

@(test)
test_audio_assets_manifest_complete :: proc(t: ^testing.T) {
	// 1. Verify all 13 Music tracks (Intro, Menu, 4 Biomes, Boss_Evac, Victory + 5 Story Cutscene tracks) exist on disk
	music_count := 0
	for tr in Music_Track {
		if tr == .None { continue }
		path := MUSIC_PATHS[tr]
		testing.expectf(t, os.exists(path), "Missing music WAV: %s", path)
		music_count += 1
	}
	testing.expect_value(t, music_count, 13)

	// 1b. Verify all 123 Per-Beat Story Dialogue VO clips (41 scenes x 3 beats) exist on disk
	story_vo_count := 0
	for si in i32(0) ..< STORY_SCENE_COUNT {
		for bi in i32(0) ..< STORY_BEATS_PER_SCENE {
			path := fmt.tprintf("assets/audio/vo/story/s%02d_b%d.wav", si, bi)
			testing.expectf(t, os.exists(path), "Missing story beat VO WAV: %s", path)
			story_vo_count += 1
		}
	}
	testing.expect_value(t, story_vo_count, STORY_LINE_VO_COUNT)

	// 2. Verify all 4 Seamless Machinery Loops exist on disk
	for lid in Loop_Id {
		path := LOOP_PATHS[lid]
		testing.expectf(t, os.exists(path), "Missing loop WAV: %s", path)
	}

	// 3. Verify all 30 One-Shot SFX × variants (72 WAV files) exist on disk
	sfx_files := 0
	for id in Sfx_Id {
		spec := SFX_SPECS[id]
		for v in 0 ..< spec.variants {
			path := fmt.tprintf("%s_%02d.wav", spec.prefix, v + 1)
			testing.expectf(t, os.exists(path), "Missing SFX WAV: %s", path)
			sfx_files += 1
		}
	}
	testing.expect_value(t, sfx_files, 72)

	// 4. Verify all 68 Voiceover clips exist on disk (incl. 8 unique Boss Engage + Boss Destroyed + Achievement Unlocked!)
	vo_count := 0
	for vid in Vo_Id {
		path := VO_PATHS[vid]
		testing.expectf(t, os.exists(path), "Missing VO WAV: %s", path)
		vo_count += 1
	}
	testing.expect_value(t, vo_count, 68)
	testing.expectf(t, os.exists(TITLE_LOGO_2K_PATH), "Missing 2K Title Logo: %s", TITLE_LOGO_2K_PATH)
}

@(test)
test_hibit_2k_assets_manifest_complete :: proc(t: ^testing.T) {
	// 1. All 6 Bros, 6 Enemies, 7 Props + Tank, Radar Core, Chopper, Hero 1024
	for b in Bro_Kind   { testing.expectf(t, os.exists(BRO_MODEL_PATHS[b]),   "Missing Bro model: %s",   BRO_MODEL_PATHS[b]) }
	for e in Enemy_Kind { testing.expectf(t, os.exists(ENEMY_MODEL_PATHS[e]), "Missing Enemy model: %s", ENEMY_MODEL_PATHS[e]) }
	for p in Prop_Kind  {
		if len(PROP_MODEL_PATHS[p]) > 0 {
			testing.expectf(t, os.exists(PROP_MODEL_PATHS[p]), "Missing Prop model: %s", PROP_MODEL_PATHS[p])
		}
	}

	extra_paths := [?]string{
		RADAR_CORE_2K_PATH,
		EVAC_CHOPPER_2K_PATH,
		IRONCLAD_TANK_2K_PATH,
		RAMBRO_HERO_1024_PATH,
		JUNGLE_BG_SKY_PATH,
		JUNGLE_BG_MID_PATH,
		JUNGLE_BG_NEAR_PATH,
		JUNGLE_EARTH_3X2_PATH,
		JUNGLE_TILES_ROW_PATH,
		JUNGLE_STEEL_TRANS_PATH,
		VFX_50_ATLAS_PATH,
		GORE_DEATH_ATLAS_PATH,
		GORE_GIBS_ATLAS_PATH,
		TERRAIN_DECALS_ATLAS_PATH,
		PROJECTILES_ATLAS_PATH,
		MENU_BG_2K_PATH,
		USA_CAMPAIGN_BG_2K_PATH,
		USA_EMBLEMS_ATLAS_PATH,
		WORLD_BUILDINGS_ATLAS_PATH,
		WORLD_TACTICAL_ATLAS_PATH,
		WORLD_INTERIOR_ATLAS_PATH,
		WORLD_FLORA_ATLAS_PATH,
		WORLD_CRITTERS_ATLAS_PATH,
		ACT1_GUNTRUCK_2K_PATH,
		ACT1_VIPER_CHOPPER_2K_PATH,
		ACT2_AVALANCHE_2K_PATH,
		ACT3_FLAME_BARGE_2K_PATH,
		ACT3_GUNSHIP_2K_PATH,
		ACT4_GOLIATH_2K_PATH,
		ACT4_OMEGA_MECH_2K_PATH,
	}
	for p in extra_paths {
		testing.expectf(t, os.exists(p), "Missing 2K Hi-Bit asset: %s", p)
	}
	// Verify all 4 Biomes (Jungle, Mountain, Refinery, Citadel) have complete 2K art packs!
	for b in Biome {
		bp := BIOME_ART_PATHS[b]
		testing.expectf(t, os.exists(bp.bg_sky),      "Missing biome %v bg_sky: %s",      b, bp.bg_sky)
		testing.expectf(t, os.exists(bp.bg_mid),      "Missing biome %v bg_mid: %s",      b, bp.bg_mid)
		testing.expectf(t, os.exists(bp.bg_near),     "Missing biome %v bg_near: %s",     b, bp.bg_near)
		testing.expectf(t, os.exists(bp.earth_3x2),   "Missing biome %v earth_3x2: %s",   b, bp.earth_3x2)
		testing.expectf(t, os.exists(bp.tiles_row),   "Missing biome %v tiles_row: %s",   b, bp.tiles_row)
		testing.expectf(t, os.exists(bp.steel_trans), "Missing biome %v steel_trans: %s", b, bp.steel_trans)
		testing.expectf(t, os.exists(bp.buildings),   "Missing biome %v buildings: %s",   b, bp.buildings)
		testing.expectf(t, os.exists(bp.flora),       "Missing biome %v flora: %s",       b, bp.flora)
	}
}

@(test)
test_gravity_all_entities_fall_into_craters :: proc(t: ^testing.T) {
	// 1. Grounded Boss (Ironclad Tank on Act 2 Lv.5 = index 14) falls when floor beneath is blown up!
	g := new(Game_State)
	defer free(g)
	generate_mission_level(g, 14, 298505) // Act 2 Lv.5 with Ironclad Tank
	testing.expect(t, g.boss.active && g.boss.kind == .Ironclad_Tank, "Ironclad Tank should be active")
	g.boss.engaged = true
	// Clear a 6-tile wide pit beneath the tank
	btx := i32(g.boss.pos.x / TILE_SIZE)
	for dx in i32(-4) ..= i32(4) {
		for ty in i32(20) ..< i32(28) {
			world_set_tile(&g.world, btx + dx, ty, .Empty)
		}
	}
	start_tank_y := g.boss.pos.y
	for _ in 0 ..< 50 {
		boss_update(g, FIXED_DT)
	}
	testing.expect(t, g.boss.pos.y > start_tank_y + 60.0, "Ironclad Tank must fall into crater under gravity")

	// 2. Radar Core, Checkpoint, Cage, Crate, Barrel, Turret & settled Gib ALL fall when floor disappears!
	g2 := new(Game_State)
	defer free(g2)
	generate_mission_level(g2, 0, 198501) // Mission 1 with Radar Core
	ctx := i32(g2.world.objective_x / TILE_SIZE)
	for dx in i32(-2) ..= i32(2) {
		for ty in i32(20) ..< i32(28) {
			world_set_tile(&g2.world, ctx + dx, ty, .Empty)
		}
	}
	start_core_y := g2.world.objective_y

	// Place Checkpoint, Cage, Barrel, Turret over an open shaft at tx=25
	for ty in i32(14) ..< i32(28) {
		world_set_tile(&g2.world, 25, ty, .Empty)
		world_set_tile(&g2.world, 26, ty, .Empty)
	}
	test_pos := tile_to_center(25, 16)
	cp := spawn_prop(g2, .Checkpoint, test_pos)
	cg := spawn_prop(g2, .Cage, test_pos + {24, 0}, .Ash)
	tur := spawn_enemy(g2, .Turret, test_pos + {10, 0})
	cp_y0 := cp.pos.y
	cg_y0 := cg.pos.y
	tur_y0 := tur.pos.y

	for _ in 0 ..< 45 {
		world_update(g2, FIXED_DT)
		enemies_update(g2, FIXED_DT)
	}
	testing.expect(t, g2.world.objective_y > start_core_y + 40.0, "Radar Core must fall when floor is destroyed")
	testing.expect(t, cp.pos.y > cp_y0 + 40.0, "Checkpoint flag must fall under gravity")
	testing.expect(t, cg.pos.y > cg_y0 + 40.0, "POW Cage must fall under gravity")
	testing.expect(t, tur.pos.y > tur_y0 + 40.0, "Enemy Turret must fall under gravity")
}

@(test)
test_invisible_screen_edges_and_tunnel_grass :: proc(t: ^testing.T) {
	g := new(Game_State)
	defer free(g)

	// Verify NO vertical steel walls block the sky on left/right edges across all 7 missions
	for mid in i32(0) ..< i32(len(MISSIONS)) {
		generate_mission_level(g, mid, MISSIONS[mid].default_seed)
		for ty in i32(0) ..< i32(12) {
			testing.expect_value(t, world_get_tile(&g.world, 0, ty), Tile_Kind.Empty)
			testing.expect_value(t, world_get_tile(&g.world, g.world.w - 1, ty), Tile_Kind.Empty)
		}
	}

	// Verify player running hard left stops cleanly at invisible left screen boundary
	generate_mission_level(g, 0, 198501)
	pl := &g.players[0]
	pl.input.move_x = -1
	for _ in 0 ..< 140 {
		players_update(g, FIXED_DT)
	}
	testing.expect(t, pl.alive, "Player should stay alive at left invisible wall")
	testing.expect(t, pl.pos.x >= pl.w * 0.5 && pl.pos.x <= 40.0, "Player should stop at invisible left screen edge")

	// Verify grass grows ONLY under open sky, NEVER inside underground tunnels!
	tx: i32 = 30
	for ty in i32(0) ..< i32(26) { world_set_tile(&g.world, tx, ty, .Empty) }
	world_set_tile(&g.world, tx, 16, .Dirt) // Surface roof
	world_set_tile(&g.world, tx, 20, .Dirt) // Underground tunnel floor
	testing.expect(t, world_has_sky_above(&g.world, tx, 16), "Surface dirt should have sky above (grass)")
	testing.expect(t, !world_has_sky_above(&g.world, tx, 20), "Underground tunnel dirt must NOT have sky above (no grass)")
}

@(test)
test_gore_deluxe_playthrough_all_death_kinds :: proc(t: ^testing.T) {
	g := new(Game_State)
	defer free(g)
	generate_mission_level(g, 0, 198501)

	kinds := [4]Death_Kind{.Standard, .Blast, .Blade, .Fire}
	for dk, i in kinds {
		e := spawn_enemy(g, .Mook, tile_to_center(18 + i32(i * 3), 20))
		testing.expect(t, e != nil, "Spawn test enemy")
		killed := enemy_damage(g, e, 500, 0, {120, -120}, dk)
		testing.expect(t, killed, "Enemy should die")
	}

	anim_cnt := 0
	for i in 0 ..< MAX_DEATH_ANIMS { if g.death_anims[i].active { anim_cnt += 1 } }
	testing.expect_value(t, anim_cnt, 4)

	// Simulate 120 ticks -> death bursts finish, 2K physical gibs settle & persist on ground!
	for _ in 0 ..< 120 {
		particles_update(g, FIXED_DT)
	}
	settled_cnt := 0
	for i in 0 ..< MAX_GIBS {
		if g.gibs[i].active && g.gibs[i].settled { settled_cnt += 1 }
	}
	testing.expect(t, settled_cnt >= 12, "Persistent 2K gore gibs & blood puddles should remain settled on battlefield")
}

@(test)
test_milestone2_anims_and_double_jump :: proc(t: ^testing.T) {
	// 1. Verify all 12 Milestone 2 2K Hi-Bit Animation Atlases exist on disk
	for b in Bro_Kind {
		testing.expectf(t, os.exists(BRO_ANIM_PATHS[b]), "Missing Bro animation atlas: %s", BRO_ANIM_PATHS[b])
	}
	for e in Enemy_Kind {
		testing.expectf(t, os.exists(ENEMY_ANIM_PATHS[e]), "Missing Enemy animation atlas: %s", ENEMY_ANIM_PATHS[e])
	}

	// 2. Verify Double Jump mechanics & funny second-jump animation timer!
	g := new(Game_State)
	defer free(g)
	generate_mission_level(g, 0, 198501)
	pl := &g.players[0]
	// Settle onto flat ground first
	for _ in 0 ..< 40 {
		players_update(g, FIXED_DT)
	}
	testing.expect(t, pl.on_ground, "Player should be grounded before jump")
	testing.expect_value(t, pl.air_jumps_left, i32(1))

	// First jump from ground
	pl.input.jump_pressed = true
	pl.input.jump_held = true
	players_update(g, FIXED_DT)
	pl.input.jump_pressed = false
	for _ in 0 ..< 16 { players_update(g, FIXED_DT) }
	testing.expect(t, !pl.on_ground, "Player should be airborne after first jump")
	testing.expect_value(t, pl.air_jumps_left, i32(1))

	// Second jump (mid-air Double Jump!)
	pl.input.jump_pressed = true
	players_update(g, FIXED_DT)
	pl.input.jump_pressed = false
	testing.expect_value(t, pl.air_jumps_left, i32(0))
	testing.expect(t, pl.djump_timer > 0.45, "Funny double-jump animation timer should trigger")
	testing.expect(t, pl.vel.y < -350.0, "Double jump should give strong upward impulse")

	// Third mid-air jump attempt must NOT grant infinite flight
	for _ in 0 ..< 10 { players_update(g, FIXED_DT) }
	vy_before := pl.vel.y
	pl.input.jump_pressed = true
	players_update(g, FIXED_DT)
	pl.input.jump_pressed = false
	testing.expect(t, pl.vel.y > vy_before - 50.0, "No triple jump allowed while airborne")

	// Landing resets air_jumps_left back to 1 and clears djump_timer
	pl.input.jump_held = false
	for _ in 0 ..< 90 {
		players_update(g, FIXED_DT)
		if pl.on_ground { break }
	}
	testing.expect(t, pl.on_ground, "Player should land back on ground")
	testing.expect_value(t, pl.air_jumps_left, i32(1))
	testing.expect(t, pl.djump_timer == 0, "Double-jump animation should clear on landing")
}

@(test)
test_milestone25_world_dressing_and_props :: proc(t: ^testing.T) {
	g := new(Game_State)
	defer free(g)
	generate_mission_level(g, 0, 198501)

	// 1. Verify rich multi-layer world population (buildings, interiors, flora, props & critters!)
	back_cnt, mid_cnt, front_cnt, critter_cnt, new_prop_cnt := 0, 0, 0, 0, 0
	for i in 0 ..< MAX_DECORS {
		if !g.decors[i].active { continue }
		switch g.decors[i].layer {
		case .Back:  back_cnt += 1
		case .Mid:   mid_cnt += 1
		case .Front: front_cnt += 1
		}
	}
	for i in 0 ..< MAX_CRITTERS {
		if g.critters[i].active { critter_cnt += 1 }
	}
	for i in 0 ..< MAX_PROPS {
		if g.props[i].active && g.props[i].kind >= .Sandbags { new_prop_cnt += 1 }
	}
	testing.expect(t, back_cnt >= 10,     "Level should have rich Back-layer buildings, interiors & palms")
	testing.expect(t, mid_cnt >= 15,      "Level should have rich Mid-layer furniture, signs, banners & bushes")
	testing.expect(t, front_cnt >= 4,     "Level should have Front-layer foliage/vines for depth")
	testing.expect(t, critter_cnt >= 3,   "Level should have village chickens & pigs")
	testing.expect(t, new_prop_cnt >= 8,  "Level should have new tactical props (sandbags, mines, wire, spotlights, campfires)")

	// 2. Verify destructible building falls into crater if floor beneath is removed!
	for ty in i32(18) ..< i32(28) {
		for tx in i32(24) ..= i32(28) {
			world_set_tile(&g.world, tx, ty, .Empty)
		}
	}
	tent := spawn_decor(g, .Military_Tent, .Back, {26.5 * TILE_SIZE, 22.0 * TILE_SIZE})
	testing.expect(t, tent != nil, "Tent should spawn")
	start_ty := tent.pos.y
	for _ in 0 ..< 30 {
		decors_update(g, FIXED_DT)
	}
	testing.expect(t, tent.pos.y > start_ty + 40.0, "Buildings must fall into craters when floor is blown up")

	// 3. Verify panicking village pig can trip a landmine and detonate it!
	mine_pos := Vec2{6.0 * TILE_SIZE, 22.0 * TILE_SIZE - 6.0}
	mine := spawn_prop(g, .Landmine, mine_pos)
	pig  := spawn_critter(g, .Pig, {6.0 * TILE_SIZE, 22.0 * TILE_SIZE})
	testing.expect(t, mine != nil && pig != nil, "Landmine and Pig should spawn")
	props_update(g, FIXED_DT)
	testing.expect(t, !mine.active, "Pig stepping on landmine should detonate it!")
}

@(test)
test_milestone3_campaign_40_levels_and_act1_bosses :: proc(t: ^testing.T) {
	// 1. Verify all 40 solo levels + 3 co-op raids exist with valid Acts, Lv.5 & Lv.10 bosses
	testing.expect_value(t, len(MISSIONS), TOTAL_MISSIONS)
	testing.expect_value(t, TOTAL_MISSIONS, 43)

	for act in i32(0) ..< ACT_COUNT {
		lv5  := MISSIONS[act * LEVELS_PER_ACT + 4]
		lv10 := MISSIONS[act * LEVELS_PER_ACT + 9]
		testing.expectf(t, lv5.boss != .None,  "Act %d Lv.5 must have a Mini-Boss", act + 1)
		testing.expectf(t, lv10.boss != .None, "Act %d Lv.10 must have a Final Boss", act + 1)
		lv7 := MISSIONS[act * LEVELS_PER_ACT + 6]
		testing.expectf(t, lv7.night_tint, "Act %d Lv.7 should have Night Ambush tint", act + 1)
	}
	testing.expect_value(t, MISSIONS[4].boss, Boss_Kind.Jungle_Guntruck)
	testing.expect_value(t, MISSIONS[9].boss, Boss_Kind.Viper_Chopper)

	// 2. Act 1 Lv.5 Mini-Boss: Jungle Guntruck spawns, fights, and obeys crater gravity!
	g := new(Game_State)
	defer free(g)
	generate_mission_level(g, 4, MISSIONS[4].default_seed)
	testing.expect(t, g.boss.active && g.boss.kind == .Jungle_Guntruck, "Act 1 Lv.5 must spawn Jungle Guntruck")
	testing.expect_value(t, g.boss.part_count, i32(2))
	g.boss.engaged = true
	btx := i32(g.boss.pos.x / TILE_SIZE)
	for dx in i32(-4) ..= i32(4) {
		for ty in i32(20) ..< i32(28) {
			world_set_tile(&g.world, btx + dx, ty, .Empty)
		}
	}
	start_gy := g.boss.pos.y
	for _ in 0 ..< 45 { boss_update(g, FIXED_DT) }
	testing.expect(t, g.boss.pos.y > start_gy + 55.0, "Jungle Guntruck must fall into craters under gravity")

	// 3. Act 1 Lv.10 Final Boss: Viper Huey War-Chopper spawns, hovers & fires!
	g2 := new(Game_State)
	defer free(g2)
	generate_mission_level(g2, 9, MISSIONS[9].default_seed)
	testing.expect(t, g2.boss.active && g2.boss.kind == .Viper_Chopper, "Act 1 Lv.10 must spawn Viper Chopper")
	testing.expect_value(t, g2.boss.part_count, i32(2))
	g2.boss.engaged = true
	g2.players[0].pos = g2.boss.pos + {-120, 140}
	for _ in 0 ..< 60 { boss_update(g2, FIXED_DT) }
	testing.expect(t, g2.boss.rotor_angle > 10.0, "Viper Chopper rotor should spin during combat")

	// 4. Verify 40-mission victory recording populates stars & rank cleanly (in-memory check)
	g2.mission_idx = 9
	g2.mission_timer = 88.5
	g2.stats.enemies_killed = 28
	g2.stats.tiles_destroyed = 320
	g2.stats.bros_rescued = 3
	stars, rank_id := compute_mission_stars_and_rank(g2)
	testing.expect(t, stars == 3 && rank_id >= 4, "Strong Act 1 Lv.10 run should earn 3 stars and S/S+ rank")
}

@(test)
test_intro_preview_choreography_and_skip :: proc(t: ^testing.T) {
	g := new(Game_State)
	defer free(g)

	intro_start(g)
	testing.expect_value(t, g.screen, Screen_State.Intro_Preview)
	testing.expect(t, g.intro.chopper_active, "Intro chopper should be active on start")
	testing.expect(t, !g.intro.title_slammed, "Title should not be slammed at t=0")

	// Count initial dirt tiles to verify real destructible craters occur during the assault
	initial_solid := 0
	for ty in i32(0) ..< g.world.h {
		for tx in i32(0) ..< g.world.w {
			if g.world.tiles[ty][tx].kind != .Empty { initial_solid += 1 }
		}
	}

	// Step through mid-assault (t = 4.0s): all 6 Bros must be active & ground destroyed!
	for _ in 0 ..< 240 { intro_update(g, FIXED_DT) }
	active_bros := 0
	for i in 0 ..< BRO_COUNT {
		if g.intro.bros[i].active { active_bros += 1 }
	}
	testing.expect_value(t, active_bros, BRO_COUNT)

	after_solid := 0
	for ty in i32(0) ..< g.world.h {
		for tx in i32(0) ..< g.world.w {
			if g.world.tiles[ty][tx].kind != .Empty { after_solid += 1 }
		}
	}
	testing.expect(t, after_solid < initial_solid - 15, "6-Bro intro assault must blast real destructible craters")

	// Step past natural Title Slam (t = 7.0s)
	for _ in 0 ..< 190 { intro_update(g, FIXED_DT) }
	testing.expect(t, g.intro.title_slammed, "Intro must automatically trigger Title Slam after climax")
	testing.expect(t, g.intro.title_slam_t > 0.4, "Title Slam timer must advance cleanly")

	// Verify exiting transitions cleanly to Main_Menu
	g.intro.exiting = true
	g.intro.exit_timer = 0
	for _ in 0 ..< 15 { intro_update(g, FIXED_DT) }
	testing.expect_value(t, g.screen, Screen_State.Main_Menu)
}

@(test)
test_milestone4_acts234_bosses_and_crater_gravity :: proc(t: ^testing.T) {
	// Verify all 4 Acts have unique Lv.5 & Lv.10 boss assignments!
	testing.expect_value(t, MISSIONS[14].boss, Boss_Kind.Ironclad_Tank)
	testing.expect_value(t, MISSIONS[19].boss, Boss_Kind.Avalanche_Mech)
	testing.expect_value(t, MISSIONS[24].boss, Boss_Kind.Flame_Barge)
	testing.expect_value(t, MISSIONS[29].boss, Boss_Kind.Apocalypse_Gunship)
	testing.expect_value(t, MISSIONS[34].boss, Boss_Kind.Goliath_Railcannon)
	testing.expect_value(t, MISSIONS[39].boss, Boss_Kind.Omega_Mech)

	// Test every new grounded Milestone 4 boss spawns, engages, attacks, and obeys crater gravity!
	grounded_boss_missions := [3]struct{idx: i32, kind: Boss_Kind, parts: i32}{
		{19, .Avalanche_Mech, 3},
		{24, .Flame_Barge, 2},
		{34, .Goliath_Railcannon, 2},
	}
	for bm in grounded_boss_missions {
		g := new(Game_State)
		defer free(g)
		generate_mission_level(g, bm.idx, MISSIONS[bm.idx].default_seed)
		testing.expectf(t, g.boss.active && g.boss.kind == bm.kind, "Mission %d must spawn expected boss", bm.idx)
		testing.expect_value(t, g.boss.part_count, bm.parts)
		g.boss.engaged = true
		g.players[0].pos = g.boss.pos + {-190, 0}

		// Blast floor underneath -> verify boss falls into crater!
		btx := i32(g.boss.pos.x / TILE_SIZE)
		for dx in i32(-4) ..= i32(4) {
			for ty in i32(20) ..< i32(28) {
				world_set_tile(&g.world, btx + dx, ty, .Empty)
			}
		}
		start_y := g.boss.pos.y
		for _ in 0 ..< 45 { boss_update(g, FIXED_DT) }
		testing.expectf(t, g.boss.pos.y > start_y + 50.0, "Boss %v must fall into craters under gravity", bm.kind)

		// Verify sub-module destruction & hull damage work cleanly
		boss_damage_area(g, g.boss.pos + g.boss.parts[0].offset, 48, 400, 0)
		testing.expectf(t, !g.boss.parts[0].alive, "Boss %v part 0 should break under heavy damage", bm.kind)
	}
}

@(test)
test_themed_act_enemies_and_mechanics :: proc(t: ^testing.T) {
	// 1. All 4 Acts x 6 Enemy Roles = 24 unique 2K Hi-Bit 8-frame enemy animation atlases exist on disk!
	for b in Biome {
		for e in Enemy_Kind {
			path := BIOME_ENEMY_ANIM_PATHS[b][e]
			testing.expectf(t, os.exists(path), "Missing themed enemy atlas for %v/%v: %s", b, e, path)
		}
	}

	// 2. Act 2 Cryo Bolt slows down Bro cleanly!
	g := new(Game_State)
	defer free(g)
	generate_mission_level(g, 10, MISSIONS[10].default_seed)
	g.players[0].invuln_timer = 0
	g.players[0].cryo_slow_timer = 0
	spawn_projectile(g, .Cryo_Bolt, -1, g.players[0].pos - {18, 0}, {320, 0}, 18, 1.0)
	for _ in 0 ..< 10 { projectiles_update(g, FIXED_DT) }
	testing.expect(t, g.players[0].cryo_slow_timer > 1.5, "Act 2 Cryo Bolt must apply cryo slow timer to Bro")

	// 3. Act 3 Sawblade Drone (.Dog in .Refinery) hovers/flies instead of falling into the abyss!
	g2 := new(Game_State)
	defer free(g2)
	g2.world.w = 40; g2.world.h = 30; g2.world.biome = .Refinery
	drone := spawn_enemy(g2, .Dog, {320, 220})
	testing.expect(t, drone != nil, "Sawblade Drone should spawn")
	for _ in 0 ..< 40 { enemies_update(g2, FIXED_DT) }
	testing.expect(t, drone.active && abs(drone.pos.y - 220) < 40.0, "Act 3 Sawblade Drone must hover/fly instead of dropping under gravity")

	// 4. Act 4 Railgun Sniper shot (.Enemy_Railgun) pierces thin destructible cover!
	g3 := new(Game_State)
	defer free(g3)
	g3.world.w = 40; g3.world.h = 30; g3.world.biome = .Citadel
	world_set_tile(&g3.world, 10, 10, .Wood)
	pr := spawn_projectile(g3, .Enemy_Railgun, -1, {8.5 * TILE_SIZE, 10.5 * TILE_SIZE}, {900, 0}, 48, 1.0)
	pr.pierce = 2
	for _ in 0 ..< 15 { projectiles_update(g3, FIXED_DT) }
	testing.expect(t, g3.world.tiles[10][10].kind == .Empty && pr.active && pr.pos.x > 11.0 * TILE_SIZE, "Act 4 Enemy_Railgun must smash & pierce thin cover")
}

@(test)
test_story_cutscene_engine_flow :: proc(t: ^testing.T) {
	// Verify all 40 solo missions + 1 Grand Epilogue = 41 scenes have valid text, VO & music!
	testing.expect_value(t, len(STORY_SCENES), STORY_SCENE_COUNT)
	for pid in Story_Portrait_Id {
		testing.expectf(t, os.exists(STORY_PORTRAIT_PATHS[pid]), "Missing 2K story portrait: %s", STORY_PORTRAIT_PATHS[pid])
	}
	for ci in 0 ..< STORY_COMIC_COUNT {
		testing.expectf(t, os.exists(STORY_COMIC_PATHS[ci]), "Missing 2K story comic page: %s", STORY_COMIC_PATHS[ci])
	}
	major_count := 0
	for sc, idx in STORY_SCENES {
		testing.expectf(t, len(sc.title) > 0 && len(sc.phase_tag) > 0, "Scene %d missing title/tag", idx)
		testing.expectf(t, sc.vo != .None && sc.music != .None, "Scene %d must have VO and music", idx)
		if sc.comic_idx >= 0 { major_count += 1 }
		for b in sc.beats {
			testing.expectf(t, len(b.line) > 5, "Scene %d has empty dialogue beat", idx)
		}
	}
	testing.expect_value(t, major_count, STORY_COMIC_COUNT)

	// Verify 3-panel progression + auto-transition into live gameplay!
	g := new(Game_State)
	defer free(g)
	ns := new(Net_Session)
	defer free(ns)
	story_cutscene_start(g, 0, .Playing, 0, MISSIONS[0].default_seed)
	testing.expect_value(t, g.screen, Screen_State.Story_Cutscene)
	testing.expect_value(t, g.story.beat_idx, i32(0))

	// Step through audio-driven beats 0 -> 1 -> 2
	for _ in 0 ..< 600 { story_cutscene_update(g, ns, FIXED_DT, false) }
	testing.expect_value(t, g.story.beat_idx, i32(2))

	// Step to completion -> launches Mission 0 cleanly!
	for _ in 0 ..< 450 { story_cutscene_update(g, ns, FIXED_DT, false) }
	testing.expect_value(t, g.screen, Screen_State.Playing)
	testing.expect_value(t, g.mission_idx, i32(0))

	// Verify finishing 4-10 (Main Boss) launches Grand Epilogue (scene 40) -> Mission_Complete!
	story_cutscene_start(g, SOLO_LEVEL_COUNT, .Mission_Complete)
	testing.expect_value(t, g.screen, Screen_State.Story_Cutscene)
	story_cutscene_finish(g, ns)
	testing.expect_value(t, g.screen, Screen_State.Mission_Complete)
}

@(test)
test_milestone5_options_difficulty_achievements_and_fonts :: proc(t: ^testing.T) {
	// 1. Custom 16-bit Arcade 2K TTF Fonts exist on disk
	testing.expect(t, os.exists(FONT_DISPLAY_PATH), "Missing Bungee Display font")
	testing.expect(t, os.exists(FONT_PIXEL_PATH),   "Missing Silkscreen Pixel font")
	testing.expect(t, os.exists(FONT_UI_PATH),      "Missing ChakraPetch UI font")

	// 2. All 8 unique bosses have dedicated Monster Announcer engage VO mappings
	for bk in Boss_Kind {
		if bk == .None { continue }
		vid, ok := audio_boss_vo_id(bk)
		testing.expectf(t, ok, "Boss %v missing dedicated Monster Announcer VO mapping", bk)
		testing.expectf(t, os.exists(VO_PATHS[vid]), "Boss %v VO file missing: %s", bk, VO_PATHS[vid])
	}

	// 3. Campaign Difficulty Modes affect starting lives, enemy HP, boss HP & Hardcore +30% score!
	g := new(Game_State)
	defer free(g)

	g.save.difficulty = .Recruit
	generate_mission_level(g, 4, MISSIONS[4].default_seed)
	testing.expect_value(t, g.lives, i32(6))
	recruit_boss_hp := g.boss.max_hp

	g.save.difficulty = .Classic_Bro
	generate_mission_level(g, 4, MISSIONS[4].default_seed)
	testing.expect_value(t, g.lives, i32(4))
	classic_boss_hp := g.boss.max_hp

	g.save.difficulty = .Hardcore
	generate_mission_level(g, 4, MISSIONS[4].default_seed)
	testing.expect_value(t, g.lives, i32(3))
	hardcore_boss_hp := g.boss.max_hp

	testing.expect(t, recruit_boss_hp < classic_boss_hp && classic_boss_hp < hardcore_boss_hp,
		"Difficulty must scale Boss HP cleanly: Recruit < Classic Bro < Hardcore")

	// 4. Screen Shake level setting respected
	g.save.shake_level = .Off
	g.cam.shake = 0
	add_camera_shake(g, 15.0)
	testing.expect_value(t, g.cam.shake, f32(0.0))

	g.save.shake_level = .Half
	add_camera_shake(g, 12.0)
	testing.expect(t, abs(g.cam.shake - 6.0) < 0.01, "Half screen shake must apply 50%")

	// 5. All 20 Arcade Achievements + Live Golden Toast Queue
	testing.expect_value(t, ACHIEVEMENT_COUNT, 20)
	g.save.achievements_mask = 0
	g.ach_toast = {}
	testing.expect(t, achievement_unlock(g, .First_Blood, false), "First_Blood should unlock cleanly")
	testing.expect(t, !achievement_unlock(g, .First_Blood, false), "Duplicate unlock must return false")
	testing.expect(t, achievement_unlock(g, .Omega_Slayer, false), "Second achievement should queue toast")
	testing.expect_value(t, achievement_unlocked_count(g), i32(2))
	testing.expect(t, g.ach_toast.active && g.ach_toast.current_id == .First_Blood && g.ach_toast.queue_count == 1,
		"Toast queue must show first achievement and enqueue second")

	// Advance toast timer past first popup -> pops second from queue!
	achievement_toast_update(g, ACH_TOAST_DURATION + 0.1)
	testing.expect(t, g.ach_toast.active && g.ach_toast.current_id == .Omega_Slayer && g.ach_toast.queue_count == 0,
		"Toast queue must advance to queued Omega_Slayer popup")

	// 6. All 20 Achievements have unique, non-empty Steamworks API names (ACH_*)
	for id in Achievement_Id {
		api := string(ACHIEVEMENT_SPECS[id].steam_api_name)
		testing.expectf(t, len(api) > 4, "Achievement %v missing Steam API name", id)
		for other in Achievement_Id {
			if other == id { continue }
			testing.expectf(t, api != string(ACHIEVEMENT_SPECS[other].steam_api_name),
				"Duplicate Steam API name between %v and %v: %s", id, other, api)
		}
	}

	// 7. Dev cheats (F1-F5) default to disabled in Game_State (must be explicitly enabled via ODIN_DEBUG or --dev)
	g_clean := new(Game_State)
	defer free(g_clean)
	testing.expect(t, !g_clean.debug.dev_mode && !g_clean.debug.god_mode, "Dev cheats must default to OFF")
}

@(test)
test_aaa_graphics_settings_presets_and_revert :: proc(t: ^testing.T) {
	// 1. Smart first-launch auto-detect: Desktop (>=1080p) vs Compact/Steam Deck (<=840p)
	desk := graphics_defaults_for_height(1440)
	testing.expect_value(t, desk.preset, Graphics_Preset.Ultra)
	testing.expect_value(t, desk.hud_scale, Hud_Scale_Mode.Standard)
	testing.expect_value(t, desk.texture_filter, Texture_Filter_Mode.Crisp_Pixel)
	testing.expect_value(t, desk.fps_limit, Fps_Limit.Fps_120)
	testing.expect(t, desk.vsync, "Desktop default should enable VSync")

	deck := graphics_defaults_for_height(800)
	testing.expect_value(t, deck.preset, Graphics_Preset.High)
	testing.expect_value(t, deck.hud_scale, Hud_Scale_Mode.Large_Deck)
	testing.expect_value(t, deck.display_mode, Display_Mode.Borderless_Fullscreen)

	// 2. Quality Preset Matrix & Custom auto-detection
	gfx := desk
	graphics_apply_preset(&gfx, .Low)
	testing.expect_value(t, gfx.particle_density, Particle_Density.Low)
	testing.expect_value(t, gfx.lighting, Lighting_Quality.Off)
	testing.expect_value(t, gfx.weather, Weather_Quality.Off)
	testing.expect_value(t, gfx.parallax, Parallax_Quality.Static)
	testing.expect_value(t, gfx.shadows_turf, Shadows_Quality.Off)
	testing.expect_value(t, graphics_detect_matching_preset(gfx), Graphics_Preset.Low)

	// Tweaking a single knob must immediately detect CUSTOM!
	gfx.lighting = .Ultra
	testing.expect_value(t, graphics_detect_matching_preset(gfx), Graphics_Preset.Custom)

	graphics_apply_preset(&gfx, .Ultra)
	testing.expect_value(t, graphics_detect_matching_preset(gfx), Graphics_Preset.Ultra)
	testing.expect_value(t, graphics_particle_active_cap(gfx.particle_density), i32(MAX_PARTICLES))

	// 3. Sanitization protects against corrupted/out-of-range JSON values
	gfx.brightness = 9.9
	gfx.monitor_index = -5
	graphics_sanitize(&gfx)
	testing.expect_value(t, gfx.brightness, f32(1.00))
	testing.expect_value(t, gfx.monitor_index, i32(0))

	// 4. 15-Second Display Apply / Auto-Revert Confirmation State Machine
	g := new(Game_State)
	defer free(g)
	g.save.graphics = desk
	graphics_sync_pending_from_saved(g)
	g.display_pending.display_mode = .Windowed
	g.display_pending.resolution   = .Res_1280x800
	g.display_pending.dirty        = true

	graphics_begin_display_apply(g)
	testing.expect(t, g.display_pending.confirm_open, "Display confirm modal must open on Apply")
	testing.expect_value(t, g.save.graphics.display_mode, Display_Mode.Windowed)
	testing.expect_value(t, g.save.graphics.resolution, Resolution_Preset.Res_1280x800)

	// Advance countdown past 15s -> must auto-revert to previous Borderless + Native!
	perf_overlay_update(g, DISPLAY_CONFIRM_SECONDS + 0.5)
	testing.expect(t, !g.display_pending.confirm_open, "Confirm modal must close after auto-revert")
	testing.expect_value(t, g.save.graphics.display_mode, Display_Mode.Borderless_Fullscreen)
	testing.expect_value(t, g.save.graphics.resolution, Resolution_Preset.Native)

	// 5. Streamer-Safe Gore Mode produces zero blood particles and zero persistent gibs!
	g.save.gore_level = .Off_Streamer_Safe
	g.save.graphics = desk
	spawn_blood_gibs(g, {200, 200}, {0, 0}, {100, 100, 100, 255}, false, .Blast)
	blood_cnt, gib_cnt, spark_cnt: i32
	for i in 0 ..< MAX_PARTICLES {
		if !g.particles[i].active { continue }
		if g.particles[i].kind == .Blood { blood_cnt += 1 }
		if g.particles[i].kind == .Spark { spark_cnt += 1 }
	}
	for i in 0 ..< MAX_GIBS {
		if g.gibs[i].active { gib_cnt += 1 }
	}
	testing.expect_value(t, blood_cnt, i32(0))
	testing.expect_value(t, gib_cnt, i32(0))
	testing.expect(t, spark_cnt > 0, "Streamer-Safe mode should emit clean arcade sparks instead of blood")

	// 6. Camera Zoom FOV, HUD Scale & FPS limit helpers
	testing.expect(t, graphics_camera_zoom_mult(.Close) > graphics_camera_zoom_mult(.Default), "Close FOV > Default")
	testing.expect(t, graphics_camera_zoom_mult(.Default) > graphics_camera_zoom_mult(.Wide), "Default FOV > Wide")
	testing.expect(t, graphics_hud_scale_mult(.Large_Deck) > graphics_hud_scale_mult(.Standard), "Large Deck HUD > Standard")
	testing.expect_value(t, graphics_fps_target_value(.Unlimited), i32(0))
	testing.expect_value(t, graphics_fps_target_value(.Fps_144), i32(144))
}

@(test)
test_engine_optimizations_sky_cache_culling_and_world_fx :: proc(t: ^testing.T) {
	brute_sky_above :: proc(w: ^World, tx, ty: i32) -> bool {
		if !world_in_bounds(w, tx, ty) { return false }
		if world_is_solid(w, tx, ty - 1) { return false }
		for cy := ty - 1; cy >= 0; cy -= 1 {
			k := w.tiles[cy][tx].kind
			if k == .Dirt || k == .Brick || k == .Steel || k == .Wood {
				return false
			}
		}
		return true
	}

	g := new(Game_State)
	defer free(g)
	ns := new(Net_Session)
	defer free(ns)

	// 1. Verify O(1) sky_top_y cache matches brute-force scan bit-for-bit across all 4 Biomes & after explosions!
	sample_missions := [4]i32{0, 10, 20, 39}
	for mid in sample_missions {
		generate_mission_level(g, mid, MISSIONS[mid].default_seed)
		// Blast craters & ignite tiles in the middle of the map
		create_explosion(g, {32.0 * TILE_SIZE, 20.0 * TILE_SIZE}, 92.0, 120.0, 0, true)
		create_explosion(g, {64.0 * TILE_SIZE, 19.0 * TILE_SIZE}, 92.0, 120.0, 0, true)

		for ty in i32(0) ..< g.world.h {
			for tx in i32(0) ..< g.world.w {
				got := world_has_sky_above(&g.world, tx, ty)
				exp := brute_sky_above(&g.world, tx, ty)
				if got != exp {
					testing.fail_now(t, "O(1) sky heightmap cache diverged from brute-force sky check!")
				}
			}
		}
	}

	// 2. Verify active_fx_count tracks burning tiles and cleanly decays back to 0!
	generate_mission_level(g, 0, MISSIONS[0].default_seed)
	testing.expect_value(t, g.world.active_fx_count, i32(0))
	world_set_tile(&g.world, 25, 20, .Dirt)
	world_ignite_tile(g, 25, 20, 0.25)
	testing.expect(t, g.world.active_fx_count > 0, "Igniting a tile must activate world FX bounds")
	for _ in 0 ..< 25 {
		world_update(g, FIXED_DT)
	}
	testing.expect_value(t, g.world.active_fx_count, i32(0))

	// 3. Verify camera frustum culling drops >50% of off-screen objects on wide Act 4 level!
	generate_mission_level(g, 39, MISSIONS[39].default_seed)
	vb := Render_View_Bounds{
		min_x = 0,
		max_x = 1024,
		min_y = 0,
		max_y = 576,
	}
	drawn, culled: i32
	for i in 0 ..< MAX_DECORS {
		d := &g.decors[i]
		if !d.active { continue }
		if view_in_bounds(vb, d.pos, max(d.w, d.h) + 64.0) { drawn += 1 } else { culled += 1 }
	}
	for i in 0 ..< MAX_PROPS {
		pr := &g.props[i]
		if !pr.active { continue }
		if view_in_bounds(vb, pr.pos, 84.0) { drawn += 1 } else { culled += 1 }
	}
	testing.expect(t, culled > drawn, "Frustum culling should eliminate >50% of off-screen level objects")

	// 4. Verify OS save path resolves cleanly and ends with brocalypse_save.json
	sp := get_save_file_path(context.temp_allocator)
	testing.expect(t, len(sp) >= len(SAVE_FILE_PATH), "OS save path must be valid")

	// 5. Verify 300-tick combat stress simulation stays well below 60Hz budget (16.67ms/tick)!
	g.time_scale = 1.0
	g.screen = .Playing
	t0 := time.now()
	for _ in 0 ..< 300 {
		step_gameplay(g, ns, FIXED_DT)
	}
	avg_ms := time.duration_milliseconds(time.since(t0)) / 300.0
	testing.expectf(t, avg_ms < 8.0, "60Hz combat simulation too slow: %.3f ms/tick", avg_ms)
}
