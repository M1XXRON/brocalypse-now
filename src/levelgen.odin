package main

import "core:math"

// ============================================================================
// Deterministic Seed-Based Procedural Level Generator (Milestone 2.5 Deluxe!)
// Generates rich Broforce + Metal Slug Vietnam Jungle military camps,
// command HQs with destructible interiors, barracks, bamboo stilt villages,
// checkpoint gates, watchtowers, sandbag pillboxes, lush 3-layer flora & critters!
// ============================================================================

@(private="file")
floor_y_world :: proc(ty: i32) -> f32 {
	return f32(ty) * TILE_SIZE
}

@(private="file")
tile_cx :: proc(tx: i32) -> f32 {
	return f32(tx) * TILE_SIZE + TILE_SIZE * 0.5
}

@(private="file")
ground_pos :: proc(tx, gy: i32, off_x: f32 = 0) -> Vec2 {
	return {tile_cx(tx) + off_x, floor_y_world(gy)}
}

@(private="file")
spawn_prop_on_floor :: proc(g: ^Game_State, kind: Prop_Kind, tx, gy: i32, off_x: f32 = 0, bro: Bro_Kind = .Rambro) -> ^Prop {
	p := spawn_prop(g, kind, {tile_cx(tx) + off_x, floor_y_world(gy) - 16.0}, bro)
	if p != nil {
		p.pos.y = floor_y_world(gy) - p.h * 0.5
	}
	return p
}

@(private="file")
place_room_backwall :: proc(g: ^Game_State, wall_kind: Decor_Kind, tx0, tx1, ceil_ty, floor_ty: i32) {
	// Fill interior between walls (tx0+1 .. tx1-1) and (ceil_ty+1 .. floor_ty-1) with tileable 2K interior backwall panels!
	in_x0 := f32(tx0 + 1) * TILE_SIZE - 4.0
	in_x1 := f32(tx1) * TILE_SIZE + 4.0
	top_y := f32(ceil_ty + 1) * TILE_SIZE - 2.0
	bot_y := f32(floor_ty) * TILE_SIZE + 2.0
	room_w := in_x1 - in_x0
	room_h := bot_y - top_y
	if room_w < 16 || room_h < 16 { return }

	panels := max(i32(1), i32(math.round(room_w / 108.0)))
	pw := room_w / f32(panels)
	for i in 0 ..< panels {
		cx := in_x0 + (f32(i) + 0.5) * pw
		cy := top_y + room_h * 0.5
		flip: f32 = 1.0 if (i % 2 == 0) else -1.0
		spawn_decor(g, wall_kind, .Back, {cx, cy}, flip, pw + 2.0, room_h + 2.0)
	}
}

@(private="file")
has_nearby_building :: proc(g: ^Game_State, wx, wy, min_dist: f32) -> bool {
	for i in 0 ..< MAX_DECORS {
		d := &g.decors[i]
		if !d.active { continue }
		if decor_is_building(d.kind) || decor_is_backwall(d.kind) {
			if math.abs(d.pos.x - wx) < min_dist && math.abs(d.pos.y - wy) < 120.0 {
				return true
			}
		}
	}
	return false
}

@(private="file")
populate_jungle_atmosphere :: proc(g: ^Game_State, lrng: ^u64) {
	w := &g.world
	last_palm_tx: i32 = -10
	last_bush_tx: i32 = -10
	last_front_tx: i32 = -10
	last_vine_tx: i32 = -10

	for tx in i32(1) ..< w.w - 1 {
		// Find highest exposed dirt/wood surface under open sky
		for ty in i32(4) ..< w.h - 3 {
			t := w.tiles[ty][tx].kind
			if t == .Dirt && world_has_sky_above(w, tx, ty) {
				wx := tile_cx(tx)
				wy := floor_y_world(ty)
				near_bldg := has_nearby_building(g, wx, wy, 74.0)

				// 1. Tall Background Palms & Bamboo Groves along open jungle stretches!
				if !near_bldg && tx - last_palm_tx >= 5 && rng_f32(lrng) < 0.42 {
					r := rng_f32(lrng)
					kind := Decor_Kind.Palm_Tall
					if r < 0.36      { kind = .Palm_Tall }
					else if r < 0.72 { kind = .Palm_Lean }
					else             { kind = .Bamboo_Grove }
					flip: f32 = 1.0 if rng_f32(lrng) < 0.5 else -1.0
					scale := rng_range(lrng, 0.90, 1.18)
					d := spawn_decor(g, kind, .Back, {wx + rng_range(lrng, -8, 8), wy}, flip)
					if d != nil {
						d.w *= scale
						d.h *= scale
					}
					last_palm_tx = tx
				}

				// 2. Lush Mid-layer Jungle Ferns & Red Hibiscus Shrubs!
				if !near_bldg && tx - last_bush_tx >= 4 && rng_f32(lrng) < 0.46 {
					kind := Decor_Kind.Fern_Bush if rng_f32(lrng) < 0.62 else Decor_Kind.Hibiscus_Shrub
					flip: f32 = 1.0 if rng_f32(lrng) < 0.5 else -1.0
					spawn_decor(g, kind, .Mid, {wx + rng_range(lrng, -6, 6), wy}, flip)
					last_bush_tx = tx
				}

				// 3. Semi-transparent Foreground Jungle Foliage Clumps for cinematic depth!
				is_ledge := !world_is_solid(w, tx - 1, ty) || !world_is_solid(w, tx + 1, ty)
				if tx - last_front_tx >= 7 && (is_ledge || rng_f32(lrng) < 0.24) {
					flip: f32 = 1.0 if rng_f32(lrng) < 0.5 else -1.0
					spawn_decor(g, .Front_Foliage, .Front, {wx, wy + 5.0}, flip)
					last_front_tx = tx
				}
				break
			}
		}

		// 4. Hanging Jungle Vines under bridges, overhangs & cave ceilings!
		if tx - last_vine_tx >= 4 {
			for ty in i32(5) ..< w.h - 6 {
				t := w.tiles[ty][tx].kind
				if (t == .Bridge || t == .Wood || t == .Dirt) &&
					w.tiles[ty + 1][tx].kind == .Empty &&
					w.tiles[ty + 2][tx].kind == .Empty {
					if rng_f32(lrng) < 0.34 {
						vkind := Decor_Kind.Hanging_Vines_A if rng_f32(lrng) < 0.5 else Decor_Kind.Hanging_Vines_B
						vlayer := Decor_Layer.Front if t == .Bridge else Decor_Layer.Mid
						flip: f32 = 1.0 if rng_f32(lrng) < 0.5 else -1.0
						spawn_decor(g, vkind, vlayer, {tile_cx(tx), floor_y_world(ty + 1)}, flip)
						last_vine_tx = tx
						break
					}
				}
			}
		}
	}
}

generate_mission_level :: proc(g: ^Game_State, mission_idx: i32, seed: u64) {
	idx := clamp(mission_idx, 0, i32(len(MISSIONS) - 1))
	def := MISSIONS[idx]

	g.mission_idx = idx
	g.mode = def.mode
	g.current_seed = seed
	g.world = World{}
	g.world.w = min(def.width_tiles, i32(WORLD_MAX_W))
	g.world.h = 34
	g.world.biome = def.biome
	g.world.seed = seed
	g.world.night_tint = def.night_tint
	g.world.archetype = def.archetype

	// Clear all entities
	for i in 0 ..< MAX_PROPS      { g.props[i].active = false }
	for i in 0 ..< MAX_DECORS     { g.decors[i].active = false }
	for i in 0 ..< MAX_CRITTERS   { g.critters[i].active = false }
	for i in 0 ..< MAX_ENEMIES    { g.enemies[i].active = false }
	for i in 0 ..< MAX_PROJS      { g.projs[i].active = false }
	for i in 0 ..< MAX_PARTICLES  { g.particles[i].active = false }
	for i in 0 ..< MAX_GIBS        { g.gibs[i].active = false }
	g.gib_next_slot = 0
	for i in 0 ..< MAX_LIGHTS      { g.lights[i].active = false }
	for i in 0 ..< MAX_EXPLOSIONS  { g.explosions[i].active = false }
	for i in 0 ..< MAX_DEATH_ANIMS { g.death_anims[i].active = false }
	for i in 0 ..< MAX_VFX_BURSTS  { g.vfx_bursts[i].active = false }
	for i in 0 ..< MAX_FLOAT_TEXT { g.float_texts[i].active = false }
	g.boss = Boss{}
	g.chopper = Evac_Chopper{}
	g.stats = Mission_Stats{}
	g.mission_timer = 0
	g.time_scale = 1.0
	g.slowmo_timer = 0
	g.hitstop_timer = 0
	g.net_event_count = 0

	// Use dedicated deterministic level RNG
	lrng := seed ~ (u64(idx + 1) * 0x9E3779B97F4A7C15)
	if lrng == 0 { lrng = 1337 }
	g.rng_state = lrng

	w := &g.world
	ground_y: i32 = 22

	// 1. Base bedrock floor ONLY (screen/world edges act as invisible boundaries)
	for tx in 0 ..< w.w {
		world_set_tile(w, tx, w.h - 1, .Steel)
		world_set_tile(w, tx, w.h - 2, .Steel)
	}

	// Fill underground dirt below ground_y
	fill_ground :: proc(w: ^World, x0, x1, gy: i32, rng: ^u64) {
		for tx := x0; tx < x1; tx += 1 {
			for ty := gy; ty < w.h - 2; ty += 1 {
				kind := Tile_Kind.Dirt
				if ty > gy + 4 && rng_f32(rng) < 0.22 {
					kind = .Brick
				}
				world_set_tile(w, tx, ty, kind, u8(rng_int(rng, 0, 3)))
			}
		}
	}

	// 2. Spawn Drop Zone (tx 0..13) — lush jungle LZ with palms, sandbags, sign & village chicken!
	fill_ground(w, 0, 14, ground_y, &lrng)
	for tx in i32(3) ..< i32(9) {
		world_set_tile(w, tx, ground_y, .Steel)
	}
	w.spawn_pos = tile_to_center(5, ground_y - 2)
	w.checkpoint = w.spawn_pos

	spawn_decor(g, .Palm_Tall, .Back, ground_pos(1, ground_y), 1.0)
	spawn_decor(g, .Bamboo_Grove, .Back, ground_pos(2, ground_y, 8), -1.0)
	spawn_decor(g, .Hibiscus_Shrub, .Mid, ground_pos(2, ground_y, -4), 1.0)
	spawn_decor(g, .Front_Foliage, .Front, ground_pos(1, ground_y, 12), 1.0)
	spawn_prop_on_floor(g, .Sandbags, 9, ground_y, 10)
	spawn_prop_on_floor(g, .Crate, 11, ground_y)
	spawn_decor(g, .Danger_Sign, .Mid, ground_pos(12, ground_y, 6), 1.0)
	spawn_decor(g, .Palm_Lean, .Back, ground_pos(13, ground_y), -1.0)
	if def.biome == .Jungle {
		spawn_critter(g, .Chicken, ground_pos(10, ground_y))
	}

	// 3. Modular Procedural Chunks across the main battlefield (8 Rich Set-Piece Archetypes!)
	boss_zone_w: i32 = 26
	evac_zone_w: i32 = 18
	cursor_x: i32 = 14
	end_chunks_x := w.w - boss_zone_w - evac_zone_w
	chunk_idx := 0
	next_checkpoint_x: i32 = 46

	for cursor_x < end_chunks_x {
		chunk_w := rng_int(&lrng, 15, 20)
		if cursor_x + chunk_w > end_chunks_x {
			chunk_w = end_chunks_x - cursor_x
		}
		if chunk_w < 11 { break }

		// Slight elevation shift (Tower_Assault has dramatic vertical climbs!)
		prev_gy := ground_y
		delta := rng_int(&lrng, -3, 3) if def.archetype == .Tower_Assault else rng_int(&lrng, -2, 2)
		ground_y = clamp(ground_y + delta, 16 if def.archetype == .Tower_Assault else 17, 24)

		// Archetype-driven level pacing across all 10 levels of each Act!
		archetype: i32
		if def.mode == .Coop_Mission && chunk_idx % 2 == 1 {
			archetype = 5 // Dual-route Co-op Assault Fortress!
		} else {
			switch def.archetype {
			case .Infiltration:
				if chunk_idx == 0      { archetype = 7 }
				else if chunk_idx == 1 { archetype = 0 }
				else if chunk_idx == 2 { archetype = 6 }
				else                   { archetype = rng_int(&lrng, 0, 7) }
			case .Outpost_Blitz:
				pool := [4]i32{7, 0, 3, 7}
				archetype = pool[chunk_idx % 4]
			case .POW_Rescue:
				pool := [4]i32{6, 2, 7, 2}
				archetype = pool[chunk_idx % 4]
			case .Radar_Sabotage:
				pool := [4]i32{0, 5, 0, 3}
				archetype = pool[chunk_idx % 4]
			case .Mini_Boss:
				pool := [3]i32{7, 0, 4}
				archetype = pool[chunk_idx % 3]
			case .Tower_Assault:
				pool := [4]i32{3, 1, 5, 3}
				archetype = pool[chunk_idx % 4]
			case .Night_Ambush:
				pool := [4]i32{3, 7, 6, 0}
				archetype = pool[chunk_idx % 4]
			case .Fuel_Depot:
				pool := [4]i32{4, 7, 4, 1}
				archetype = pool[chunk_idx % 4]
			case .Fortress_Gauntlet:
				pool := [4]i32{5, 0, 3, 7}
				archetype = pool[chunk_idx % 4]
			case .Act_Boss:
				pool := [4]i32{7, 5, 4, 0}
				archetype = pool[chunk_idx % 4]
			}
		}

		// Smooth step/ladder if elevation rose
		if ground_y < prev_gy {
			for ty := ground_y; ty < prev_gy; ty += 1 {
				world_set_tile(w, cursor_x - 1, ty, .Ladder)
			}
		}

		switch archetype {
		case 0: // Fortified Command HQ Bunker (Enterable 2K Interior with Vietnam Map, Radio Desk & Dish!)
			fill_ground(w, cursor_x, cursor_x + chunk_w, ground_y, &lrng)
			bx0 := cursor_x + 3
			bx1 := cursor_x + chunk_w - 3
			bh: i32 = 4
			wall_mat := Tile_Kind.Brick if def.difficulty > 1.05 else Tile_Kind.Wood
			for tx := bx0; tx <= bx1; tx += 1 {
				world_set_tile(w, tx, ground_y - bh, wall_mat, u8(rng_int(&lrng, 0, 3)))
				if tx == bx0 || tx == bx1 {
					for ty := ground_y - bh; ty < ground_y; ty += 1 {
						if ty == ground_y - 1 || ty == ground_y - 2 { continue } // full doorway
						world_set_tile(w, tx, ty, wall_mat)
					}
				}
			}
			// Roof ladder
			for ty := ground_y - bh; ty < ground_y; ty += 1 {
				world_set_tile(w, bx0 - 1, ty, .Ladder)
			}

			// Rich Command HQ Interior!
			place_room_backwall(g, .Wall_HQ, bx0, bx1, ground_y - bh, ground_y)
			mid := (bx0 + bx1) / 2
			spawn_decor(g, .Radio_Desk, .Mid, ground_pos(bx0 + 2, ground_y), 1.0)
			spawn_decor(g, .Weapon_Rack, .Mid, ground_pos(bx1 - 2, ground_y), -1.0)
			spawn_decor(g, .Ceiling_Lamp, .Mid, {tile_cx(mid), floor_y_world(ground_y - bh + 1)}, 1.0)
			// Rooftop radar dish, searchlight, banner & sandbag cover!
			spawn_decor(g, .Rooftop_Dish, .Mid, ground_pos(bx1 - 2, ground_y - bh), -1.0)
			spawn_prop_on_floor(g, .Watch_Spotlight, bx0 + 2, ground_y - bh)
			spawn_decor(g, .Enemy_Banner, .Mid, ground_pos(bx0 - 2, ground_y), 1.0)
			spawn_prop_on_floor(g, .Sandbags, cursor_x + 1, ground_y)
			spawn_prop_on_floor(g, .Barbed_Wire, bx1 + 2, ground_y)

			// Garrison & explosives
			spawn_enemy(g, .Mook, tile_to_center(bx0 + 3, ground_y - 1))
			spawn_enemy(g, .Heavy if def.difficulty > 1.0 else .Mook, tile_to_center(bx1 - 2, ground_y - 1))
			spawn_enemy(g, .Sniper if rng_f32(&lrng) < 0.5 else .Mook, tile_to_center(mid, ground_y - bh - 1))
			spawn_prop_on_floor(g, .Barrel_Red, mid, ground_y)
			spawn_prop_on_floor(g, .Propane_Blue, bx0 + 1, ground_y - bh)

		case 1: // Jungle Ravine with Destructible Wooden Bridge, Vines, Campfire & Hanging Boulder Trap!
			gap_x0 := cursor_x + 3
			gap_x1 := cursor_x + chunk_w - 3
			fill_ground(w, cursor_x, gap_x0, ground_y, &lrng)
			fill_ground(w, gap_x1, cursor_x + chunk_w, ground_y, &lrng)
			ravine_y := min(w.h - 4, ground_y + 6)
			fill_ground(w, gap_x0, gap_x1, ravine_y, &lrng)
			for ty := ground_y; ty < ravine_y; ty += 1 {
				world_set_tile(w, gap_x0, ty, .Ladder)
				world_set_tile(w, gap_x1 - 1, ty, .Ladder)
			}
			for tx := gap_x0; tx < gap_x1; tx += 1 {
				world_set_tile(w, tx, ground_y, .Bridge)
			}
			mid := (gap_x0 + gap_x1) / 2
			world_set_tile(w, mid, ground_y - 5, .Wood)
			spawn_prop_on_floor(g, .Boulder, mid, ground_y - 5)

			// Lush ravine dressing + cliff fortifications
			spawn_decor(g, .Danger_Sign, .Mid, ground_pos(gap_x0 - 1, ground_y), 1.0)
			spawn_prop_on_floor(g, .Sandbags, gap_x1 + 1, ground_y)
			spawn_decor(g, .Hanging_Vines_A, .Front, {tile_cx(gap_x0 + 2), floor_y_world(ground_y + 1)}, 1.0)
			spawn_decor(g, .Hanging_Vines_B, .Front, {tile_cx(gap_x1 - 2), floor_y_world(ground_y + 1)}, -1.0)
			spawn_prop_on_floor(g, .Campfire, mid - 1, ravine_y)
			spawn_decor(g, .Fern_Bush, .Mid, ground_pos(mid + 2, ravine_y), 1.0)
			spawn_decor(g, .Supply_Stack, .Mid, ground_pos(gap_x0 + 2, ravine_y), 1.0)

			spawn_prop_on_floor(g, .Barrel_Red, mid - 1, ground_y)
			spawn_enemy(g, .Mook, tile_to_center(mid + 1, ground_y - 1))
			spawn_enemy(g, .Kamikaze, tile_to_center(gap_x1 - 2, ground_y - 1))
			spawn_enemy(g, .Dog, tile_to_center(mid + 1, ravine_y - 1))

		case 2: // Army Barracks + Underground POW Vault with Full Bunk Interior!
			fill_ground(w, cursor_x, cursor_x + chunk_w, ground_y, &lrng)
			t_y := ground_y + 4
			for tx := cursor_x + 2; tx < cursor_x + chunk_w - 2; tx += 1 {
				world_set_tile(w, tx, t_y - 2, .Empty)
				world_set_tile(w, tx, t_y - 1, .Empty)
				world_set_tile(w, tx, t_y, .Empty)
				if tx == cursor_x + 2 || tx == cursor_x + chunk_w - 3 {
					for sy := ground_y; sy <= t_y; sy += 1 {
						world_set_tile(w, tx, sy, .Ladder)
					}
				}
			}
			mid := cursor_x + chunk_w / 2
			// Underground POW Vault interior
			place_room_backwall(g, .Wall_Barracks, cursor_x + 2, cursor_x + chunk_w - 3, t_y - 3, t_y + 1)
			spawn_decor(g, .Ceiling_Lamp, .Mid, {tile_cx(mid), floor_y_world(t_y - 2)}, 1.0)
			spawn_decor(g, .Locker_Bunk, .Mid, ground_pos(cursor_x + 4, t_y + 1), 1.0)
			spawn_decor(g, .Supply_Stack, .Mid, ground_pos(cursor_x + chunk_w - 5, t_y + 1), -1.0)

			cage_bro := Bro_Kind(rng_int(&lrng, 0, i32(BRO_COUNT - 1)))
			spawn_prop_on_floor(g, .Cage, mid, t_y + 1, 0, cage_bro)
			spawn_prop_on_floor(g, .Oil_Drum, mid - 2, t_y + 1)
			spawn_enemy(g, .Mook, tile_to_center(mid + 2, t_y))

			// Surface Military Camp Tent, Landmine & Turret!
			spawn_decor(g, .Military_Tent, .Back, ground_pos(cursor_x + 5, ground_y), 1.0)
			spawn_decor(g, .Enemy_Banner, .Mid, ground_pos(cursor_x + 2, ground_y), 1.0)
			spawn_prop_on_floor(g, .Landmine, cursor_x + 8, ground_y)
			spawn_prop_on_floor(g, .Sandbags, mid - 2, ground_y)
			spawn_enemy(g, .Turret, tile_to_center(mid + 1, ground_y - 1))
			spawn_enemy(g, .Mook, tile_to_center(cursor_x + 4, ground_y - 1))
			spawn_prop_on_floor(g, .Propane_Blue, cursor_x + chunk_w - 4, ground_y)

		case 3: // 2-Story Jungle Watchtower + Searchlight + Sandbag Pillbox!
			fill_ground(w, cursor_x, cursor_x + chunk_w, ground_y, &lrng)
			tw_x := cursor_x + chunk_w / 2
			for floor_i in 1 ..= 2 {
				fy := ground_y - i32(floor_i) * 4
				for dx in -2 ..= 2 {
					world_set_tile(w, tw_x + i32(dx), fy, .Bridge if dx != 0 else .Wood)
				}
				for ty := fy; ty < fy + 4; ty += 1 {
					world_set_tile(w, tw_x - 2, ty, .Wood)
					world_set_tile(w, tw_x + 2, ty, .Wood)
					world_set_tile(w, tw_x - 3, ty, .Ladder)
				}
			}
			// Interior rooms & tactical watchtower gear
			place_room_backwall(g, .Wall_Barracks, tw_x - 2, tw_x + 2, ground_y - 4, ground_y)
			spawn_decor(g, .Weapon_Rack, .Mid, ground_pos(tw_x, ground_y), 1.0)
			spawn_decor(g, .Ceiling_Lamp, .Mid, {tile_cx(tw_x), floor_y_world(ground_y - 3)}, 1.0)
			spawn_decor(g, .Camo_Net, .Mid, {tile_cx(tw_x), floor_y_world(ground_y - 7)}, 1.0)
			spawn_prop_on_floor(g, .Watch_Spotlight, tw_x + 1, ground_y - 8)
			spawn_decor(g, .Sandbag_Pillbox, .Back, ground_pos(cursor_x + 3, ground_y), 1.0)
			spawn_prop_on_floor(g, .Barbed_Wire, cursor_x + 1, ground_y)
			spawn_prop_on_floor(g, .Landmine, tw_x + 4, ground_y)
			spawn_decor(g, .Danger_Sign, .Mid, ground_pos(tw_x + 5, ground_y), 1.0)

			spawn_enemy(g, .Sniper, tile_to_center(tw_x - 1, ground_y - 9))
			spawn_enemy(g, .Heavy, tile_to_center(tw_x, ground_y - 5))
			spawn_enemy(g, .Dog, tile_to_center(cursor_x + 4, ground_y - 1))
			spawn_prop_on_floor(g, .Ammo_Stack, tw_x - 1, ground_y)
			spawn_prop_on_floor(g, .Barrel_Red, tw_x + 1, ground_y)
			spawn_prop_on_floor(g, .Barrel_Red, tw_x, ground_y - 4)

		case 4: // Smuggler Munitions & Napalm Depot (Chain-Reaction Paradise!)
			fill_ground(w, cursor_x, cursor_x + chunk_w, ground_y, &lrng)
			mid := cursor_x + chunk_w / 2
			// Wooden supply shed backdrop + warning signs + searchlight
			spawn_decor(g, .Supply_Shed, .Back, ground_pos(mid - 2, ground_y), 1.0)
			spawn_decor(g, .Supply_Stack, .Mid, ground_pos(cursor_x + 2, ground_y), 1.0)
			spawn_decor(g, .Danger_Sign, .Mid, ground_pos(cursor_x + 1, ground_y, -8), 1.0)
			spawn_prop_on_floor(g, .Watch_Spotlight, cursor_x + chunk_w - 2, ground_y)

			for k := cursor_x + 3; k < cursor_x + chunk_w - 3; k += 3 {
				r := rng_f32(&lrng)
				if r < 0.24 {
					spawn_prop_on_floor(g, .Ammo_Stack, k, ground_y)
				} else if r < 0.48 {
					spawn_prop_on_floor(g, .Napalm_Can, k, ground_y)
				} else if r < 0.70 {
					spawn_prop_on_floor(g, .Barrel_Red, k, ground_y)
				} else if r < 0.86 {
					spawn_prop_on_floor(g, .Oil_Drum, k, ground_y)
				} else {
					spawn_prop_on_floor(g, .Propane_Blue, k, ground_y)
				}
			}
			// Elevated catwalk with draped camo net & crates
			for tx := cursor_x + 2; tx < cursor_x + chunk_w - 2; tx += 1 {
				world_set_tile(w, tx, ground_y - 4, .Bridge)
			}
			for ty := ground_y - 4; ty < ground_y; ty += 1 {
				world_set_tile(w, cursor_x + 2, ty, .Ladder)
			}
			spawn_decor(g, .Camo_Net, .Mid, {tile_cx(mid), floor_y_world(ground_y - 3)}, 1.0)
			spawn_decor(g, .Enemy_Banner, .Mid, ground_pos(cursor_x + chunk_w - 4, ground_y - 4), -1.0)

			spawn_enemy(g, .Kamikaze, tile_to_center(cursor_x + 5, ground_y - 1))
			spawn_enemy(g, .Mook, tile_to_center(cursor_x + chunk_w - 5, ground_y - 1))
			spawn_enemy(g, .Mook, tile_to_center(mid, ground_y - 5))
			spawn_prop_on_floor(g, .Crate, cursor_x + 4, ground_y - 4)

		case 5: // Dual-Deck Barracks Assault Fortress (Upper & Lower Parallel Routes!)
			fill_ground(w, cursor_x, cursor_x + chunk_w, ground_y, &lrng)
			upper_y := ground_y - 5
			for tx := cursor_x + 1; tx < cursor_x + chunk_w - 1; tx += 1 {
				mat := Tile_Kind.Brick if (tx % 3 == 0) else Tile_Kind.Wood
				world_set_tile(w, tx, upper_y, mat)
			}
			for ty := upper_y; ty < ground_y; ty += 1 {
				world_set_tile(w, cursor_x + 2, ty, .Ladder)
				world_set_tile(w, cursor_x + chunk_w - 3, ty, .Ladder)
			}
			mid := cursor_x + chunk_w / 2
			// Full lower-deck barracks interior + upper-deck rooftop gear!
			place_room_backwall(g, .Wall_Barracks, cursor_x + 2, cursor_x + chunk_w - 3, upper_y, ground_y)
			spawn_decor(g, .Locker_Bunk, .Mid, ground_pos(cursor_x + 5, ground_y), 1.0)
			spawn_decor(g, .Radio_Desk, .Mid, ground_pos(cursor_x + chunk_w - 5, ground_y), -1.0)
			spawn_decor(g, .Ceiling_Lamp, .Mid, {tile_cx(mid - 2), floor_y_world(upper_y + 1)}, 1.0)
			spawn_decor(g, .Ceiling_Lamp, .Mid, {tile_cx(mid + 3), floor_y_world(upper_y + 1)}, 1.0)
			spawn_decor(g, .Rooftop_Dish, .Mid, ground_pos(cursor_x + 4, upper_y), 1.0)
			spawn_prop_on_floor(g, .Sandbags, mid - 2, upper_y)
			spawn_decor(g, .Enemy_Banner, .Mid, ground_pos(cursor_x + chunk_w - 4, upper_y), -1.0)

			spawn_prop_on_floor(g, .Boulder, mid, upper_y)
			spawn_prop_on_floor(g, .Barrel_Red, mid - 3, ground_y)
			spawn_prop_on_floor(g, .Propane_Blue, mid + 3, upper_y)
			spawn_enemy(g, .Heavy, tile_to_center(mid, ground_y - 1))
			spawn_enemy(g, .Mook, tile_to_center(mid - 2, upper_y - 1))
			spawn_enemy(g, .Turret, tile_to_center(mid + 4, upper_y - 1))
			if def.mode == .Coop_Mission {
				spawn_enemy(g, .Kamikaze, tile_to_center(mid + 2, ground_y - 1))
			}

		case 6: // Vietnamese Bamboo Stilt-Hut Jungle Village + Campfire + Chickens & Pigs!
			fill_ground(w, cursor_x, cursor_x + chunk_w, ground_y, &lrng)
			mid := cursor_x + chunk_w / 2
			// Bamboo stilt huts on left & right + enterable bamboo supply shack in middle!
			spawn_decor(g, .Stilt_Hut, .Back, ground_pos(cursor_x + 4, ground_y), 1.0)
			spawn_decor(g, .Stilt_Hut, .Back, ground_pos(cursor_x + chunk_w - 4, ground_y), -1.0)

			// Elevated bamboo walkway connecting huts with woven interior backwall below
			for tx := mid - 3; tx <= mid + 3; tx += 1 {
				world_set_tile(w, tx, ground_y - 4, .Wood)
			}
			for ty := ground_y - 4; ty < ground_y; ty += 1 {
				world_set_tile(w, mid - 3, ty, .Ladder)
			}
			place_room_backwall(g, .Wall_Bamboo, mid - 3, mid + 3, ground_y - 4, ground_y)
			spawn_decor(g, .Ceiling_Lamp, .Mid, {tile_cx(mid), floor_y_world(ground_y - 3)}, 1.0)
			spawn_decor(g, .Supply_Stack, .Mid, ground_pos(mid + 1, ground_y), 1.0)

			// Village square campfire, lush bamboo & hibiscus, + roaming Broforce critters!
			spawn_prop_on_floor(g, .Campfire, mid - 1, ground_y)
			spawn_decor(g, .Bamboo_Grove, .Back, ground_pos(cursor_x + 1, ground_y), 1.0)
			spawn_decor(g, .Hibiscus_Shrub, .Mid, ground_pos(cursor_x + 2, ground_y), 1.0)
			spawn_decor(g, .Palm_Lean, .Back, ground_pos(cursor_x + chunk_w - 1, ground_y), -1.0)
			spawn_prop_on_floor(g, .Napalm_Can, mid + 2, ground_y - 4)
			spawn_prop_on_floor(g, .Landmine, cursor_x + chunk_w - 2, ground_y)

			// Village chickens & muddy pig (Jungle & Alpine camps only)
			if def.biome == .Jungle || def.biome == .Mountain {
				spawn_critter(g, .Chicken, ground_pos(cursor_x + 3, ground_y))
				spawn_critter(g, .Pig, ground_pos(mid - 2, ground_y))
				spawn_critter(g, .Chicken, ground_pos(cursor_x + chunk_w - 5, ground_y))
			}

			spawn_enemy(g, .Mook, tile_to_center(cursor_x + 5, ground_y - 1))
			spawn_enemy(g, .Mook, tile_to_center(mid, ground_y - 5))
			spawn_enemy(g, .Kamikaze if rng_f32(&lrng) < 0.5 else .Dog, tile_to_center(cursor_x + chunk_w - 4, ground_y - 1))

		case 7: // Military Checkpoint Gate, Command Tent, Pillbox & Barricades!
			fill_ground(w, cursor_x, cursor_x + chunk_w, ground_y, &lrng)
			mid := cursor_x + chunk_w / 2
			// Guard booth with red-white striped barrier + command tent + sandbag pillbox!
			spawn_decor(g, .Checkpoint_Booth, .Back, ground_pos(cursor_x + 4, ground_y), 1.0)
			spawn_decor(g, .Military_Tent, .Back, ground_pos(mid + 1, ground_y), 1.0)
			spawn_decor(g, .Sandbag_Pillbox, .Back, ground_pos(cursor_x + chunk_w - 4, ground_y), -1.0)

			// Fortified perimeter props & camp details
			spawn_prop_on_floor(g, .Barbed_Wire, cursor_x + 1, ground_y)
			spawn_decor(g, .Danger_Sign, .Mid, ground_pos(cursor_x + 2, ground_y), 1.0)
			spawn_prop_on_floor(g, .Sandbags, cursor_x + 6, ground_y)
			spawn_prop_on_floor(g, .Campfire, mid - 2, ground_y)
			spawn_decor(g, .Enemy_Banner, .Mid, ground_pos(mid + 3, ground_y), 1.0)
			spawn_prop_on_floor(g, .Ammo_Stack, mid + 2, ground_y)
			spawn_prop_on_floor(g, .Watch_Spotlight, cursor_x + chunk_w - 2, ground_y)
			spawn_prop_on_floor(g, .Landmine, cursor_x + 7, ground_y)

			// Roaming camp pig (Jungle & Alpine camps only)
			if def.biome == .Jungle || def.biome == .Mountain {
				spawn_critter(g, .Pig, ground_pos(mid - 1, ground_y))
			}

			spawn_enemy(g, .Mook, tile_to_center(cursor_x + 5, ground_y - 1))
			spawn_enemy(g, .Mook, tile_to_center(mid + 1, ground_y - 1))
			spawn_enemy(g, .Heavy if def.difficulty > 1.0 else .Mook, tile_to_center(cursor_x + chunk_w - 4, ground_y - 1))
		}

		// Periodically place Flag Checkpoints & Caged Bros
		if cursor_x >= next_checkpoint_x {
			cp_x := cursor_x + 2
			spawn_prop_on_floor(g, .Checkpoint, cp_x, ground_y)
			next_checkpoint_x = cursor_x + 36
		}
		if chunk_idx % 2 == 0 || def.archetype == .POW_Rescue {
			cage_x := cursor_x + chunk_w - 2
			cage_bro := Bro_Kind(rng_int(&lrng, 0, i32(BRO_COUNT - 1)))
			spawn_prop_on_floor(g, .Cage, cage_x, ground_y, 0, cage_bro)
		}
		if def.archetype == .Night_Ambush {
			// Extra twilight searchlights, snipers & dogs on Lv.7 Night Ambush!
			spawn_prop_on_floor(g, .Watch_Spotlight, cursor_x + 3, ground_y)
			spawn_enemy(g, .Dog, tile_to_center(cursor_x + chunk_w - 4, ground_y - 1))
		}

		cursor_x += chunk_w
		chunk_idx += 1
	}

	// 4. Boss / Core Objective Arena (Fortified Enemy Stronghold!)
	arena_x0 := cursor_x
	arena_x1 := w.w - evac_zone_w
	arena_y: i32 = 22
	fill_ground(w, arena_x0, arena_x1, arena_y, &lrng)
	for tx := arena_x0; tx < arena_x1; tx += 1 {
		world_set_tile(w, tx, arena_y + 2, .Steel)
	}
	if arena_y < ground_y {
		for ty := arena_y; ty < ground_y; ty += 1 {
			world_set_tile(w, arena_x0 - 1, ty, .Ladder)
		}
	}
	spawn_prop_on_floor(g, .Checkpoint, arena_x0 + 2, arena_y)
	spawn_prop_on_floor(g, .Crate, arena_x0 + 4, arena_y)
	spawn_prop_on_floor(g, .Cage, arena_x0 + 6, arena_y, 0, Bro_Kind(rng_int(&lrng, 0, i32(BRO_COUNT - 1))))

	// Arena fortifications, banners, searchlights & tactical cover!
	arena_mid := (arena_x0 + arena_x1) / 2
	for dx in -3 ..= 3 {
		world_set_tile(w, arena_mid - 4 + i32(dx), arena_y - 4, .Bridge)
		world_set_tile(w, arena_mid + 4 + i32(dx), arena_y - 4, .Bridge)
	}
	spawn_decor(g, .Camo_Net, .Mid, {tile_cx(arena_mid - 4), floor_y_world(arena_y - 3)}, 1.0)
	spawn_decor(g, .Camo_Net, .Mid, {tile_cx(arena_mid + 4), floor_y_world(arena_y - 3)}, -1.0)
	spawn_decor(g, .Enemy_Banner, .Mid, ground_pos(arena_mid - 6, arena_y - 4), 1.0)
	spawn_decor(g, .Enemy_Banner, .Mid, ground_pos(arena_mid + 6, arena_y - 4), -1.0)
	spawn_prop_on_floor(g, .Watch_Spotlight, arena_x0 + 3, arena_y)
	spawn_prop_on_floor(g, .Sandbags, arena_mid - 4, arena_y)
	spawn_prop_on_floor(g, .Ammo_Stack, arena_mid - 2, arena_y)
	spawn_prop_on_floor(g, .Propane_Blue, arena_mid + 2, arena_y)

	w.boss_arena_x = f32(arena_x0) * TILE_SIZE

	if def.boss != .None {
		floor_y := f32(arena_y) * TILE_SIZE
		boss_pos := Vec2{f32(arena_x1 - 7) * TILE_SIZE + TILE_SIZE * 0.5, floor_y - 32.0}
		if def.boss == .Jungle_Guntruck || def.boss == .Flame_Barge {
			boss_pos = Vec2{f32(arena_x1 - 7) * TILE_SIZE + TILE_SIZE * 0.5, floor_y - 38.0}
		} else if def.boss == .Goliath_Railcannon {
			boss_pos = Vec2{f32(arena_x1 - 7) * TILE_SIZE + TILE_SIZE * 0.5, floor_y - 44.0}
		} else if def.boss == .Apocalypse_Gunship || def.boss == .Viper_Chopper {
			boss_pos = tile_to_center(arena_x1 - 8, arena_y - 8)
		} else if def.boss == .Omega_Mech || def.boss == .Avalanche_Mech {
			boss_pos = Vec2{f32(arena_x1 - 7) * TILE_SIZE + TILE_SIZE * 0.5, floor_y - 76.0}
		}
		boss_spawn(g, def.boss, boss_pos)
	} else {
		w.has_core_obj = true
		w.core_hp = 260 * def.difficulty
		w.core_max_hp = w.core_hp
		w.core_dead = false
		floor_y := f32(arena_y) * TILE_SIZE
		w.objective_x = f32(arena_x1 - 6) * TILE_SIZE + TILE_SIZE * 0.5
		w.objective_y = floor_y - 48.0
		spawn_decor(g, .Sandbag_Pillbox, .Back, ground_pos(arena_x1 - 9, arena_y), 1.0)
		spawn_enemy(g, .Heavy, tile_to_center(arena_x1 - 9, arena_y - 1))
		spawn_enemy(g, .Turret, tile_to_center(arena_x1 - 3, arena_y - 1))
		spawn_enemy(g, .Sniper, tile_to_center(arena_mid + 4, arena_y - 5))
		spawn_prop_on_floor(g, .Barrel_Red, arena_x1 - 8, arena_y)
		spawn_prop_on_floor(g, .Napalm_Can, arena_x1 - 4, arena_y)
	}

	// 5. Final Exploding Bridge + Evacuation Helipad!
	evac_x0 := arena_x1
	evac_x1 := w.w
	for tx := evac_x0; tx < evac_x0 + 10; tx += 1 {
		world_set_tile(w, tx, arena_y, .Bridge)
		world_set_tile(w, tx, arena_y + 1, .Wood)
	}
	fill_ground(w, evac_x0 + 10, evac_x1, arena_y, &lrng)
	for tx := evac_x0 + 10; tx < evac_x1; tx += 1 {
		world_set_tile(w, tx, arena_y, .Steel)
	}
	// Evac LZ atmosphere: warning sign, sweeping spotlight, palms & hanging bridge vines!
	spawn_decor(g, .Danger_Sign, .Mid, ground_pos(evac_x0 - 1, arena_y), 1.0)
	spawn_prop_on_floor(g, .Watch_Spotlight, evac_x0 + 11, arena_y)
	spawn_decor(g, .Palm_Tall, .Back, ground_pos(evac_x1 - 2, arena_y), -1.0)
	spawn_decor(g, .Front_Foliage, .Front, ground_pos(evac_x0 + 11, arena_y, 8), 1.0)

	helipad_center := tile_to_center(evac_x0 + 13, arena_y - 1)
	w.evac_x = helipad_center.x
	w.evac_y = helipad_center.y

	g.chopper = Evac_Chopper{
		active            = false,
		pos               = {helipad_center.x + 480, helipad_center.y - 360},
		target_pos        = {helipad_center.x, helipad_center.y - 165},
		bridge_start_tx   = evac_x0,
		bridge_end_tx     = evac_x0 + 9,
		bridge_y          = arena_y,
		bridge_explode_tx = evac_x0,
	}

	// 6. Populate lush organic jungle flora, palms, bushes, foreground leaves & hanging vines!
	populate_jungle_atmosphere(g, &lrng)

	// Initialize players & lives (scaled by Campaign Difficulty!)
	switch g.save.difficulty {
	case .Recruit:     g.lives = 6 if def.mode == .Solo_Campaign else 8
	case .Classic_Bro: g.lives = 4 if def.mode == .Solo_Campaign else 6
	case .Hardcore:    g.lives = 3 if def.mode == .Solo_Campaign else 4
	}
	for slot in 0 ..< MAX_PLAYERS {
		pl := &g.players[slot]
		if def.mode == .Solo_Campaign {
			pl.active = (slot == 0)
		}
		if pl.active {
			start_bro := Bro_Kind((int(seed) + slot) % int(BRO_COUNT))
			pl.slot = u8(slot)
			pl.kills = 0
			pl.ff_kills = 0
			pl.deaths = 0
			pl.tiles_destroyed = 0
			pl.bros_rescued = 0
			revive_player_at(g, pl, w.spawn_pos + {f32(slot) * 24, 0}, start_bro)
		}
	}

	// Center camera on local player
	lp := &g.players[g.local_slot]
	g.cam.pos = lp.pos
	g.cam.zoom = 1.0
	g.cam.shake = 0

	set_banner(g, def.code_name, {255, 225, 70, 255}, 2.6)
	audio_on_mission_start()
}

damage_mission_core :: proc(g: ^Game_State, dmg: f32) {
	if !g.world.has_core_obj || g.world.core_dead { return }
	g.world.core_hp -= dmg
	spawn_light(g, {g.world.objective_x, g.world.objective_y}, 95, {255, 160, 50, 255}, 0.12)
	if g.world.core_hp <= 0 {
		g.world.core_hp = 0
		g.world.core_dead = true
		create_explosion(g, {g.world.objective_x, g.world.objective_y}, 135, 180, -1, true)
		summon_evac_chopper(g)
	}
}
