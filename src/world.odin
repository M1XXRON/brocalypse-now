package main

import "core:math"
import rl "vendor:raylib"

// ============================================================================
// Destructible Tile World, Falling Supports, Fire Propagation & Explosions
// ============================================================================

world_in_bounds :: proc(w: ^World, tx, ty: i32) -> bool {
	return tx >= 0 && tx < w.w && ty >= 0 && ty < w.h
}

world_get_tile :: proc(w: ^World, tx, ty: i32) -> Tile_Kind {
	if !world_in_bounds(w, tx, ty) {
		if ty < 0 || tx < 0 || tx >= w.w { return .Empty }
		return .Steel
	}
	return w.tiles[ty][tx].kind
}

@(private="file")
tile_blocks_sky :: proc(k: Tile_Kind) -> bool {
	return k == .Dirt || k == .Brick || k == .Steel || k == .Wood
}

world_recompute_sky_column :: proc(w: ^World, tx: i32) {
	if tx < 0 || tx >= w.w { return }
	top := w.h
	for ty in i32(0) ..< w.h {
		if tile_blocks_sky(w.tiles[ty][tx].kind) {
			top = ty
			break
		}
	}
	w.sky_top_y[tx] = top
}

world_rebuild_sky_cache :: proc(w: ^World) {
	for tx in i32(0) ..< w.w {
		world_recompute_sky_column(w, tx)
	}
	w.sky_cache_valid = true
}

world_mark_tile_fx_active :: proc(w: ^World, tx, ty: i32) {
	if !world_in_bounds(w, tx, ty) { return }
	if w.active_fx_count <= 0 {
		w.active_fx_min_x = tx
		w.active_fx_max_x = tx
		w.active_fx_min_y = ty
		w.active_fx_max_y = ty
		w.active_fx_count = 1
	} else {
		if tx < w.active_fx_min_x { w.active_fx_min_x = tx }
		if tx > w.active_fx_max_x { w.active_fx_max_x = tx }
		if ty < w.active_fx_min_y { w.active_fx_min_y = ty }
		if ty > w.active_fx_max_y { w.active_fx_max_y = ty }
		w.active_fx_count += 1
	}
}

// O(1) sky-above lookup via cached column heightmap (bit-exact match with vertical scan!)
world_has_sky_above :: proc(w: ^World, tx, ty: i32) -> bool {
	if !world_in_bounds(w, tx, ty) { return false }
	if world_is_solid(w, tx, ty - 1) { return false }
	if !w.sky_cache_valid {
		world_rebuild_sky_cache(w)
	}
	return ty <= w.sky_top_y[tx]
}

tile_max_hp :: proc(kind: Tile_Kind) -> f32 {
	switch kind {
	case .Empty:  return 0
	case .Dirt:   return 22
	case .Wood:   return 26
	case .Bridge: return 18
	case .Brick:  return 58
	case .Steel:  return 999999
	case .Ladder: return 24
	case .Spikes: return 30
	}
	return 20
}

world_set_tile :: proc(w: ^World, tx, ty: i32, kind: Tile_Kind, variant: u8 = 0) {
	if !world_in_bounds(w, tx, ty) { return }
	hp := tile_max_hp(kind)
	w.tiles[ty][tx] = Tile{
		kind    = kind,
		hp      = hp,
		max_hp  = hp,
		variant = variant,
	}
	if w.sky_cache_valid {
		world_recompute_sky_column(w, tx)
	}
}

world_is_solid :: proc(w: ^World, tx, ty: i32) -> bool {
	k := world_get_tile(w, tx, ty)
	return k == .Dirt || k == .Wood || k == .Brick || k == .Steel || k == .Spikes
}

world_is_bridge :: proc(w: ^World, tx, ty: i32) -> bool {
	return world_get_tile(w, tx, ty) == .Bridge
}

world_is_ladder :: proc(w: ^World, tx, ty: i32) -> bool {
	return world_get_tile(w, tx, ty) == .Ladder
}

world_to_tile :: proc(pos: Vec2) -> (i32, i32) {
	return i32(math.floor(pos.x / TILE_SIZE)), i32(math.floor(pos.y / TILE_SIZE))
}

tile_to_center :: proc(tx, ty: i32) -> Vec2 {
	return {f32(tx) * TILE_SIZE + TILE_SIZE * 0.5, f32(ty) * TILE_SIZE + TILE_SIZE * 0.5}
}

tile_debris_color :: proc(biome: Biome, kind: Tile_Kind) -> rl.Color {
	switch kind {
	case .Dirt:
		switch biome {
		case .Jungle:   return {112, 82, 52, 255}
		case .Mountain: return {118, 114, 108, 255}
		case .Refinery: return {88, 76, 68, 255}
		case .Citadel:  return {96, 84, 88, 255}
		}
	case .Wood, .Bridge, .Ladder:
		return {150, 102, 56, 255}
	case .Brick:
		switch biome {
		case .Citadel:  return {135, 65, 60, 255}
		case .Refinery: return {125, 86, 68, 255}
		case .Jungle, .Mountain: return {145, 92, 74, 255}
		}
	case .Steel:
		return {130, 145, 160, 255}
	case .Spikes:
		return {190, 195, 205, 255}
	case .Empty:
		return {200, 200, 200, 255}
	}
	return {130, 110, 90, 255}
}

world_damage_tile :: proc(g: ^Game_State, tx, ty: i32, dmg: f32, attacker: i8 = -1, is_blast: bool = false) -> bool {
	if !world_in_bounds(&g.world, tx, ty) { return false }
	t := &g.world.tiles[ty][tx]
	if t.kind == .Empty { return false }
	if t.kind == .Steel {
		if !is_blast {
			audio_play_at(g, tile_to_center(tx, ty), .Hit_Steel_Ricochet, 1.0, 0.72)
			spawn_vfx_burst(g, .Ricochet_Spark, tile_to_center(tx, ty), 22, 34, 0.14, 1.0, rng_range(&g.rng_state, 0, 360), {}, true)
		}
		return false
	}
	if t.kind == .Ladder && !is_blast { return false }

	t.hp -= dmg
	center := tile_to_center(tx, ty)
	col := tile_debris_color(g.world.biome, t.kind)

	if t.hp <= 0 {
		old_kind := t.kind
		t.kind = .Empty
		t.hp = 0
		t.fire_timer = 0
		t.blood_mask = 0
		t.blood_amt = 0
		if g.world.sky_cache_valid {
			world_recompute_sky_column(&g.world, tx)
		}

		g.stats.tiles_destroyed += 1
		g.save.total_tiles_destroyed += 1
		if g.save.total_tiles_destroyed >= 500 {
			achievement_unlock(g, .Demolition_Man)
		}
		if attacker >= 0 && int(attacker) < MAX_PLAYERS {
			g.players[attacker].tiles_destroyed += 1
		}

		switch old_kind {
		case .Dirt:
			audio_play_at(g, center, .Tile_Dirt_Break, 1.0, 0.85)
			if !is_blast { spawn_vfx_burst(g, .Dirt_Clod_Burst, center, 30, 48, 0.24) }
		case .Wood, .Bridge, .Ladder:
			audio_play_at(g, center, .Tile_Wood_Break, 1.0, 0.88)
			if !is_blast { spawn_vfx_burst(g, .Wood_Splinters, center, 32, 50, 0.24) }
		case .Brick, .Spikes:
			audio_play_at(g, center, .Tile_Brick_Break, 1.0, 0.90)
			if !is_blast { spawn_vfx_burst(g, .Brick_Rubble, center, 32, 52, 0.26) }
		case .Empty, .Steel:
		}

		// Debris burst (scaled by Debris & Casings quality!)
		cnt := 5 if !is_blast else 7
		switch g.save.graphics.debris {
		case .Low:      cnt = 2
		case .Standard: // default 5 / 7
		case .Heavy:    cnt = 9 if !is_blast else 12
		}
		for _ in 0 ..< cnt {
			spawn_particle(g, .Debris, center + {rng_range(&g.rng_state, -10, 10), rng_range(&g.rng_state, -10, 10)},
				{rng_range(&g.rng_state, -190, 190), rng_range(&g.rng_state, -280, -40)},
				rng_range(&g.rng_state, 4, 9), col, rng_range(&g.rng_state, 0.35, 0.75))
		}

		// Check if any bridge neighbor should now collapse
		if old_kind == .Wood || old_kind == .Bridge || old_kind == .Dirt || old_kind == .Brick {
			world_check_bridge_collapse(g, tx - 1, ty)
			world_check_bridge_collapse(g, tx + 1, ty)
			world_check_bridge_collapse(g, tx, ty - 1)
		}

		// Network sync event
		push_net_event(g, Net_World_Event{
			kind = .Tile_Break,
			a    = i16(tx),
			b    = i16(ty),
		})
		return true
	} else {
		// Chip sparks
		for _ in 0 ..< 2 {
			spawn_particle(g, .Debris, center + {rng_range(&g.rng_state, -8, 8), rng_range(&g.rng_state, -8, 8)},
				{rng_range(&g.rng_state, -100, 100), rng_range(&g.rng_state, -140, -20)},
				rng_range(&g.rng_state, 2.5, 5), col, 0.25)
		}
	}
	return false
}

// Bridges unsupported on both sides collapse in a chain reaction!
world_check_bridge_collapse :: proc(g: ^Game_State, tx, ty: i32) {
	if !world_in_bounds(&g.world, tx, ty) { return }
	t := &g.world.tiles[ty][tx]
	if t.kind != .Bridge { return }
	// Walk left & right along contiguous bridge segment to see if at least one anchor exists
	anchored := false
	lx := tx
	for lx >= 0 && g.world.tiles[ty][lx].kind == .Bridge {
		if world_is_solid(&g.world, lx, ty + 1) { anchored = true }
		lx -= 1
	}
	if world_is_solid(&g.world, lx, ty) { anchored = true }

	rx := tx
	for rx < g.world.w && g.world.tiles[ty][rx].kind == .Bridge {
		if world_is_solid(&g.world, rx, ty + 1) { anchored = true }
		rx += 1
	}
	if world_is_solid(&g.world, rx, ty) { anchored = true }

	if !anchored {
		for x := lx + 1; x < rx; x += 1 {
			if world_in_bounds(&g.world, x, ty) && g.world.tiles[ty][x].kind == .Bridge {
				if g.world.tiles[ty][x].collapse_t <= 0 {
					dist := math.abs(f32(x - tx))
					g.world.tiles[ty][x].collapse_t = 0.08 + dist * 0.055
					world_mark_tile_fx_active(&g.world, x, ty)
				}
			}
		}
	}
}

world_ignite_tile :: proc(g: ^Game_State, tx, ty: i32, dur: f32 = 5.5) {
	if !world_in_bounds(&g.world, tx, ty) { return }
	t := &g.world.tiles[ty][tx]
	if t.kind == .Wood || t.kind == .Bridge || t.kind == .Ladder || t.kind == .Dirt {
		if t.fire_timer < dur {
			t.fire_timer = dur
			world_mark_tile_fx_active(&g.world, tx, ty)
			push_net_event(g, Net_World_Event{
				kind = .Tile_Fire,
				a    = i16(tx),
				b    = i16(ty),
				val  = dur,
			})
		}
	}
}

world_splatter_blood :: proc(g: ^Game_State, pos: Vec2, radius: f32 = 42.0) {
	if g.save.gore_level == .Off_Streamer_Safe { return }
	cx, cy := world_to_tile(pos)
	r := i32(math.ceil(radius / TILE_SIZE))
	for ty := cy - r; ty <= cy + r; ty += 1 {
		for tx := cx - r; tx <= cx + r; tx += 1 {
			if !world_in_bounds(&g.world, tx, ty) { continue }
			t := &g.world.tiles[ty][tx]
			if t.kind == .Empty || t.kind == .Ladder { continue }
			c := tile_to_center(tx, ty)
			d := math.hypot(c.x - pos.x, c.y - pos.y)
			if d <= radius + TILE_SIZE * 0.5 {
				t.blood_amt = min(1.0, t.blood_amt + 0.55)
				if !world_is_solid(&g.world, tx, ty - 1) { t.blood_mask |= 1 }
				if !world_is_solid(&g.world, tx, ty + 1) { t.blood_mask |= 2 }
				if !world_is_solid(&g.world, tx - 1, ty) { t.blood_mask |= 4 }
				if !world_is_solid(&g.world, tx + 1, ty) { t.blood_mask |= 8 }
			}
		}
	}
}

world_update :: proc(g: ^Game_State, dt: f32) {
	g.world.fire_accum += dt
	do_spread := false
	if g.world.fire_accum >= 0.45 {
		g.world.fire_accum = 0
		do_spread = true
	}

	// Fast-path: skip scanning 9,200 tiles 60x/sec when no tiles are burning or collapsing!
	if g.world.active_fx_count > 0 {
		min_tx := clamp(g.world.active_fx_min_x, i32(0), g.world.w - 1)
		max_tx := clamp(g.world.active_fx_max_x, i32(0), g.world.w - 1)
		min_ty := clamp(g.world.active_fx_min_y, i32(0), g.world.h - 1)
		max_ty := clamp(g.world.active_fx_max_y, i32(0), g.world.h - 1)

		rem_fx: i32 = 0
		n_min_x := g.world.w
		n_max_x: i32 = -1
		n_min_y := g.world.h
		n_max_y: i32 = -1

		for ty := min_ty; ty <= max_ty; ty += 1 {
			for tx := min_tx; tx <= max_tx; tx += 1 {
				t := &g.world.tiles[ty][tx]
				if t.kind == .Empty { continue }

				// Collapsing bridges
				if t.collapse_t > 0 {
					t.collapse_t -= dt
					if t.collapse_t <= 0 {
						world_damage_tile(g, tx, ty, 999, -1, true)
						continue
					}
					rem_fx += 1
					if tx < n_min_x { n_min_x = tx }
					if tx > n_max_x { n_max_x = tx }
					if ty < n_min_y { n_min_y = ty }
					if ty > n_max_y { n_max_y = ty }
				}

				// Burning tiles
				if t.fire_timer > 0 {
					t.fire_timer -= dt
					c := tile_to_center(tx, ty)
					if rng_f32(&g.rng_state) < 0.28 {
						spawn_particle(g, .Fire, c + {rng_range(&g.rng_state, -12, 12), -TILE_SIZE * 0.4},
							{rng_range(&g.rng_state, -24, 24), rng_range(&g.rng_state, -95, -40)},
							rng_range(&g.rng_state, 5, 11), {255, 130, 30, 230}, rng_range(&g.rng_state, 0.22, 0.45))
					}
					if t.kind == .Wood || t.kind == .Bridge || t.kind == .Ladder {
						if world_damage_tile(g, tx, ty, 6.5 * dt, -1, true) {
							continue
						}
					}
					if do_spread {
						dirs := [4][2]i32{{-1, 0}, {1, 0}, {0, -1}, {0, 1}}
						for d in dirs {
							nx, ny := tx + d[0], ty + d[1]
							if world_in_bounds(&g.world, nx, ny) {
								nt := &g.world.tiles[ny][nx]
								if (nt.kind == .Wood || nt.kind == .Bridge || nt.kind == .Ladder) && nt.fire_timer <= 0 {
									if rng_f32(&g.rng_state) < 0.35 {
										world_ignite_tile(g, nx, ny, 5.0)
										rem_fx += 1
										if nx < n_min_x { n_min_x = nx }
										if nx > n_max_x { n_max_x = nx }
										if ny < n_min_y { n_min_y = ny }
										if ny > n_max_y { n_max_y = ny }
									}
								}
							}
						}
						// Ignite enemies / players standing on burning tiles
						for i in 0 ..< MAX_ENEMIES {
							e := &g.enemies[i]
							if !e.active { continue }
							if math.hypot(e.pos.x - c.x, e.pos.y - c.y) < 34 {
								enemy_ignite(g, e)
							}
						}
						for i in 0 ..< MAX_PROPS {
							p := &g.props[i]
							if !p.active { continue }
							if (p.kind == .Barrel_Red || p.kind == .Propane_Blue || p.kind == .Oil_Drum || p.kind == .Ammo_Stack || p.kind == .Napalm_Can || p.kind == .Landmine) &&
								math.hypot(p.pos.x - c.x, p.pos.y - c.y) < 38 {
								prop_damage(g, p, 25, -1, true)
							}
						}
					}
					if t.fire_timer > 0 {
						rem_fx += 1
						if tx < n_min_x { n_min_x = tx }
						if tx > n_max_x { n_max_x = tx }
						if ty < n_min_y { n_min_y = ty }
						if ty > n_max_y { n_max_y = ty }
					}
				}
			}
		}

		// Preserve any newly-triggered bridge collapses outside current pass bounds
		if rem_fx > 0 {
			g.world.active_fx_count = rem_fx
			g.world.active_fx_min_x = min(n_min_x, g.world.active_fx_min_x) if g.world.active_fx_min_x < min_tx else n_min_x
			g.world.active_fx_max_x = max(n_max_x, g.world.active_fx_max_x) if g.world.active_fx_max_x > max_tx else n_max_x
			g.world.active_fx_min_y = min(n_min_y, g.world.active_fx_min_y) if g.world.active_fx_min_y < min_ty else n_min_y
			g.world.active_fx_max_y = max(n_max_y, g.world.active_fx_max_y) if g.world.active_fx_max_y > max_ty else n_max_y
		} else if g.world.active_fx_min_x >= min_tx && g.world.active_fx_max_x <= max_tx &&
			g.world.active_fx_min_y >= min_ty && g.world.active_fx_max_y <= max_ty {
			g.world.active_fx_count = 0
		}
	}

	// Update Mission Core Objective gravity (falls into craters if floor beneath is blown up!)
	if g.world.has_core_obj && !g.world.core_dead {
		core_bottom := g.world.objective_y + TILE_SIZE * 1.5
		left_tx  := i32(math.floor((g.world.objective_x - 28.0) / TILE_SIZE))
		mid_tx   := i32(math.floor(g.world.objective_x / TILE_SIZE))
		right_tx := i32(math.floor((g.world.objective_x + 28.0) / TILE_SIZE))
		by := i32(math.floor((core_bottom + 2.0) / TILE_SIZE))
		supported := world_is_solid(&g.world, left_tx, by) || world_is_solid(&g.world, mid_tx, by) || world_is_solid(&g.world, right_tx, by)
		if !supported {
			g.world.objective_y += 280.0 * dt
			new_by := i32(math.floor((g.world.objective_y + TILE_SIZE * 1.5) / TILE_SIZE))
			if world_is_solid(&g.world, mid_tx, new_by) || world_is_solid(&g.world, left_tx, new_by) || world_is_solid(&g.world, right_tx, new_by) {
				g.world.objective_y = f32(new_by) * TILE_SIZE - TILE_SIZE * 1.5
				add_camera_shake(g, 6.0)
				audio_play_at(g, {g.world.objective_x, g.world.objective_y}, .Prop_Boulder_Crash, 0.85, 0.8)
			}
			if g.world.objective_y > f32(g.world.h - 2) * TILE_SIZE {
				damage_mission_core(g, 9999)
			}
		}
	}

	// Update props, destructible buildings/decorations & panicking village critters
	props_update(g, dt)
	decors_update(g, dt)
	critters_update(g, dt)
}

spawn_prop :: proc(g: ^Game_State, kind: Prop_Kind, pos: Vec2, bro: Bro_Kind = .Rambro) -> ^Prop {
	for i in 0 ..< MAX_PROPS {
		if !g.props[i].active {
			p := &g.props[i]
			p^ = Prop{
				active       = true,
				id           = u16(i),
				kind         = kind,
				pos          = pos,
				prisoner_bro = bro,
			}
			switch kind {
			case .Barrel_Red:
				p.w, p.h, p.hp = 22, 28, 18
			case .Propane_Blue:
				p.w, p.h, p.hp = 16, 28, 14
			case .Boulder:
				p.w, p.h, p.hp = 30, 30, 85
			case .Cage:
				p.w, p.h, p.hp = 34, 38, 22
			case .Checkpoint:
				p.w, p.h, p.hp = 22, 56, 99999
			case .Crate:
				p.w, p.h, p.hp = 26, 26, 16
			case .Oil_Drum:
				p.w, p.h, p.hp = 22, 28, 16
			case .Sandbags:
				p.w, p.h, p.hp = 44, 24, 90
			case .Barbed_Wire:
				p.w, p.h, p.hp = 40, 26, 26
			case .Landmine:
				p.w, p.h, p.hp = 22, 12, 8
			case .Ammo_Stack:
				p.w, p.h, p.hp = 36, 36, 22
			case .Napalm_Can:
				p.w, p.h, p.hp = 30, 30, 14
			case .Watch_Spotlight:
				p.w, p.h, p.hp = 30, 38, 28
			case .Campfire:
				p.w, p.h, p.hp = 34, 28, 20
			}
			return p
		}
	}
	return nil
}

prop_damage :: proc(g: ^Game_State, p: ^Prop, dmg: f32, attacker: i8, from_fire: bool = false) {
	if !p.active { return }
	if p.kind == .Checkpoint { return }

	// Propane launches immediately into wild rocket flight on first hit!
	if p.kind == .Propane_Blue && !p.ignited {
		p.ignited = true
		p.fuse = rng_range(&g.rng_state, 0.75, 1.35)
		ang := rng_range(&g.rng_state, -2.5, -0.6)
		if attacker >= 0 && int(attacker) < MAX_PLAYERS {
			if g.players[attacker].facing > 0 {
				ang = rng_range(&g.rng_state, -0.75, -0.15)
			} else {
				ang = rng_range(&g.rng_state, -2.95, -2.35)
			}
		}
		p.rocket_dir = {math.cos(ang), math.sin(ang)}
		p.vel = p.rocket_dir * 320
		p.ang_vel = rng_range(&g.rng_state, -14, 14)
		// Seamless Propane_Hiss loop automatically engages in audio_sync_game_state!
		return
	}

	p.hp -= dmg
	if p.kind == .Barrel_Red && !p.ignited && p.hp <= 10 && p.hp > 0 {
		p.ignited = true
		p.fuse = 0.28
		return
	}

	if p.hp <= 0 {
		switch p.kind {
		case .Barrel_Red:
			p.active = false
			create_explosion(g, p.pos, 96, 120, attacker, true)
		case .Propane_Blue:
			p.active = false
			create_explosion(g, p.pos, 108, 130, attacker, true)
		case .Oil_Drum:
			p.active = false
			create_explosion(g, p.pos, 72, 70, attacker, true)
			tx, ty := world_to_tile(p.pos)
			for dy in -2 ..= 2 {
				for dx in -3 ..= 3 {
					world_ignite_tile(g, tx + i32(dx), ty + i32(dy), 7.5)
				}
			}
		case .Boulder:
			p.active = false
			audio_play_at(g, p.pos, .Prop_Boulder_Crash, 1.08, 0.90)
			for _ in 0 ..< 12 {
				spawn_particle(g, .Debris, p.pos, {rng_range(&g.rng_state, -220, 220), rng_range(&g.rng_state, -260, -40)},
					rng_range(&g.rng_state, 5, 11), {130, 128, 124, 255}, 0.65)
			}
		case .Cage:
			p.active = false
			cage_rescue(g, p, attacker)
		case .Crate:
			p.active = false
			audio_play_at(g, p.pos, .Tile_Wood_Break, 0.92, 0.90)
			// Refill special ammo for nearby/attacking player
			if attacker >= 0 && int(attacker) < MAX_PLAYERS && g.players[attacker].active {
				pl := &g.players[attacker]
				pl.special_ammo = pl.max_special
				spawn_float_text(g, p.pos + {0, -18}, "SPECIAL FULL!", {255, 230, 80, 255}, 1.0)
			}
			for _ in 0 ..< 8 {
				spawn_particle(g, .Debris, p.pos, {rng_range(&g.rng_state, -160, 160), rng_range(&g.rng_state, -200, -40)},
					6, {165, 115, 65, 255}, 0.5)
			}
		case .Checkpoint:
		case .Sandbags:
			p.active = false
			audio_play_at(g, p.pos, .Tile_Dirt_Break, 0.90, 0.92)
			spawn_vfx_burst(g, .Dirt_Clod_Burst, p.pos, 34, 58, 0.28)
			for _ in 0 ..< 12 {
				spawn_particle(g, .Debris, p.pos + {rng_range(&g.rng_state, -16, 16), rng_range(&g.rng_state, -8, 8)},
					{rng_range(&g.rng_state, -170, 170), rng_range(&g.rng_state, -220, -30)},
					rng_range(&g.rng_state, 4, 8), {194, 166, 114, 255}, rng_range(&g.rng_state, 0.4, 0.75))
			}
		case .Barbed_Wire:
			p.active = false
			audio_play_at(g, p.pos, .Hit_Steel_Ricochet, 1.15, 0.80)
			for _ in 0 ..< 8 {
				col := rl.Color{165, 172, 182, 255} if rng_f32(&g.rng_state) < 0.6 else rl.Color{135, 92, 52, 255}
				spawn_particle(g, .Debris, p.pos, {rng_range(&g.rng_state, -160, 160), rng_range(&g.rng_state, -200, -30)},
					rng_range(&g.rng_state, 3, 6), col, 0.45)
			}
		case .Landmine:
			p.active = false
			spawn_float_text(g, p.pos + {0, -20}, "MINE!!", {255, 85, 55, 255}, 0.95)
			create_explosion(g, p.pos, 92, 130, attacker, true)
		case .Ammo_Stack:
			p.active = false
			spawn_vfx_burst(g, .Grenade_Shrapnel, p.pos, 58, 108, 0.34)
			if attacker >= 0 && int(attacker) < MAX_PLAYERS && g.players[attacker].active {
				pl := &g.players[attacker]
				pl.special_ammo = pl.max_special
				spawn_float_text(g, p.pos + {0, -26}, "AMMO CACHE!", {255, 235, 95, 255}, 1.0)
			}
			create_explosion(g, p.pos, 122, 145, attacker, true)
		case .Napalm_Can:
			p.active = false
			spawn_vfx_burst(g, .Napalm_Pillar, p.pos + {0, -20}, 62, 118, 0.42)
			spawn_vfx_burst(g, .Oil_Inferno, p.pos, 54, 96, 0.38)
			create_explosion(g, p.pos, 86, 85, attacker, true)
			tx, ty := world_to_tile(p.pos)
			for dy in -2 ..= 2 {
				for dx in -4 ..= 4 {
					world_ignite_tile(g, tx + i32(dx), ty + i32(dy), 8.5)
				}
			}
		case .Watch_Spotlight:
			p.active = false
			audio_play_at(g, p.pos, .Hit_Steel_Ricochet, 0.95, 0.90)
			spawn_vfx_burst(g, .Electric_Zap, p.pos, 36, 68, 0.28, 1.0, 0, {}, true)
			for _ in 0 ..< 14 {
				spawn_particle(g, .Spark, p.pos, {rng_range(&g.rng_state, -240, 240), rng_range(&g.rng_state, -240, 20)},
					rng_range(&g.rng_state, 3, 6), {255, 245, 140, 255}, 0.45)
			}
		case .Campfire:
			p.active = false
			audio_play_at(g, p.pos, .Tile_Wood_Break, 1.0, 0.80)
			spawn_vfx_burst(g, .Oil_Inferno, p.pos, 42, 72, 0.30)
			tx, ty := world_to_tile(p.pos)
			for dx in -1 ..= 1 {
				world_ignite_tile(g, tx + i32(dx), ty + 1, 5.5)
			}
			for ei in 0 ..< MAX_ENEMIES {
				e := &g.enemies[ei]
				if e.active && math.hypot(e.pos.x - p.pos.x, e.pos.y - p.pos.y) < 58 {
					enemy_ignite(g, e)
				}
			}
			for _ in 0 ..< 12 {
				spawn_particle(g, .Fire, p.pos, {rng_range(&g.rng_state, -160, 160), rng_range(&g.rng_state, -220, -40)},
					rng_range(&g.rng_state, 5, 10), {255, 140, 35, 240}, 0.45)
			}
		}
	} else if p.kind == .Sandbags {
		for _ in 0 ..< 3 {
			spawn_particle(g, .Debris, p.pos + {rng_range(&g.rng_state, -12, 12), rng_range(&g.rng_state, -6, 6)},
				{rng_range(&g.rng_state, -110, 110), rng_range(&g.rng_state, -140, -20)},
				rng_range(&g.rng_state, 3, 5), {198, 172, 122, 255}, 0.28)
		}
	}
}

cage_rescue :: proc(g: ^Game_State, p: ^Prop, rescuer: i8) {
	audio_play(.Prop_Cage_Break, 1.0)
	spawn_vfx_burst(g, .Cage_Padlock_Break, p.pos + {0, -8}, 42, 68, 0.34, 1.0, 0, {0, -28})
	spawn_vfx_burst(g, .Freedom_Rescue_Aura, p.pos, 52, 96, 0.42, 1.0, 0, {0, -10}, true)
	g.lives += 1
	g.stats.bros_rescued += 1
	g.save.total_bros_rescued += 1
	if g.save.total_bros_rescued >= 5 {
		achievement_unlock(g, .Bro_Savior)
	}

	// Confetti & sparks
	for _ in 0 ..< 18 {
		cols := [3]rl.Color{{240, 50, 50, 255}, {245, 245, 245, 255}, {55, 120, 245, 255}}
		c := cols[rng_int(&g.rng_state, 0, 2)]
		spawn_particle(g, .Flag_Confetti, p.pos, {rng_range(&g.rng_state, -200, 200), rng_range(&g.rng_state, -280, -80)},
			rng_range(&g.rng_state, 4, 8), c, rng_range(&g.rng_state, 0.7, 1.3))
	}

	// Revive any dead teammate in co-op right at the cage!
	revived_ally := false
	voiced_bro := p.prisoner_bro
	for i in 0 ..< MAX_PLAYERS {
		ally := &g.players[i]
		if ally.active && !ally.alive {
			revive_player_at(g, ally, p.pos + {0, -4}, p.prisoner_bro)
			spawn_float_text(g, p.pos + {0, -34}, "ALLY REVIVED!", {90, 255, 140, 255}, 1.25)
			revived_ally = true
			break
		}
	}

	// Classic arcade rescue: rescuer immediately swaps to a new random Bro!
	if rescuer >= 0 && int(rescuer) < MAX_PLAYERS && g.players[rescuer].active && g.players[rescuer].alive {
		pl := &g.players[rescuer]
		pl.bros_rescued += 1
		new_bro := pick_different_bro(g, pl.bro)
		if !revived_ally {
			new_bro = p.prisoner_bro
			if new_bro == pl.bro {
				new_bro = pick_different_bro(g, pl.bro)
			}
		}
		player_apply_bro(pl, new_bro)
		voiced_bro = new_bro
		pl.invuln_timer = 1.1
		spec := BRO_SPECS[new_bro]
		spawn_float_text(g, pl.pos + {0, -36}, spec.name, {255, 235, 90, 255}, 1.25)
		set_banner(g, spec.name, {255, 220, 65, 255}, 1.6)
	}
	audio_play_bro_rescue(voiced_bro, true)
}

props_update :: proc(g: ^Game_State, dt: f32) {
	for i in 0 ..< MAX_PROPS {
		p := &g.props[i]
		if !p.active { continue }

		switch p.kind {
		case .Checkpoint:
			prop_apply_gravity(g, p, dt)
			if !p.activated {
				for slot in 0 ..< MAX_PLAYERS {
					pl := &g.players[slot]
					if pl.active && pl.alive && math.hypot(pl.pos.x - p.pos.x, pl.pos.y - p.pos.y) < 42 {
						p.activated = true
						g.world.checkpoint = p.pos + {0, -16}
						audio_play(.Checkpoint, 1.0)
						audio_play_vo(.Ann_Checkpoint, .Announcer)
						spawn_float_text(g, p.pos + {0, -48}, "CHECKPOINT!", {95, 230, 255, 255}, 1.2)
						set_banner(g, "CHECKPOINT LIBERATED!", {95, 220, 255, 255}, 1.7)
						for _ in 0 ..< 16 {
							cols := [3]rl.Color{{240, 50, 50, 255}, {255, 255, 255, 255}, {65, 130, 255, 255}}
							spawn_particle(g, .Flag_Confetti, p.pos + {0, -24},
								{rng_range(&g.rng_state, -160, 160), rng_range(&g.rng_state, -240, -70)},
								6, cols[rng_int(&g.rng_state, 0, 2)], 1.1)
						}
						// Also revive dead allies on checkpoint if lives > 0
						for k in 0 ..< MAX_PLAYERS {
							ally := &g.players[k]
							if ally.active && !ally.alive && g.lives > 0 {
								g.lives -= 1
								revive_player_at(g, ally, g.world.checkpoint, pick_random_bro(g))
							}
						}
						break
					}
				}
			} else if p.flag_raise < 1.0 {
				p.flag_raise = min(1.0, p.flag_raise + dt * 2.4)
			}

		case .Propane_Blue:
			if p.ignited {
				p.fuse -= dt
				// Erratic rocket thrust!
				p.angle += p.ang_vel * dt
				wobble := math.sin(p.fuse * 26.0) * 1.4
				dir := Vec2{
					p.rocket_dir.x * math.cos(wobble * dt) - p.rocket_dir.y * math.sin(wobble * dt),
					p.rocket_dir.x * math.sin(wobble * dt) + p.rocket_dir.y * math.cos(wobble * dt),
				}
				p.rocket_dir = dir
				p.vel += p.rocket_dir * 920.0 * dt
				spd := math.hypot(p.vel.x, p.vel.y)
				if spd > 620 {
					p.vel = p.vel * (620 / spd)
				}
				p.pos += p.vel * dt

				// Exhaust flame trail
				spawn_particle(g, .Fire, p.pos - p.rocket_dir * 12,
					-p.rocket_dir * 140 + {rng_range(&g.rng_state, -40, 40), rng_range(&g.rng_state, -40, 40)},
					rng_range(&g.rng_state, 6, 12), {255, 160, 45, 255}, 0.22)
				spawn_particle(g, .Smoke, p.pos - p.rocket_dir * 16,
					{rng_range(&g.rng_state, -25, 25), rng_range(&g.rng_state, -45, -10)},
					rng_range(&g.rng_state, 7, 13), {185, 185, 195, 180}, 0.45)

				// Hit enemies or walls -> BOOM!
				tx, ty := world_to_tile(p.pos)
				hit := world_is_solid(&g.world, tx, ty) || p.fuse <= 0
				if !hit {
					for ei in 0 ..< MAX_ENEMIES {
						e := &g.enemies[ei]
						if e.active && math.hypot(e.pos.x - p.pos.x, e.pos.y - p.pos.y) < 22 {
							hit = true
							break
						}
					}
				}
				if hit {
					p.active = false
					create_explosion(g, p.pos, 110, 135, -1, true)
				}
			} else {
				prop_apply_gravity(g, p, dt)
			}

		case .Barrel_Red, .Oil_Drum:
			if p.ignited {
				p.fuse -= dt
				spawn_particle(g, .Fire, p.pos + {0, -12}, {rng_range(&g.rng_state, -30, 30), -90}, 7, {255, 140, 20, 255}, 0.2)
				if p.fuse <= 0 {
					prop_damage(g, p, 999, -1, true)
					continue
				}
			}
			prop_apply_gravity(g, p, dt)

		case .Boulder:
			// Check if tile below is gone -> falls and crushes everything underneath!
			tx, ty := world_to_tile(p.pos + {0, p.h * 0.5 + 3})
			supported := world_is_solid(&g.world, tx, ty) || world_is_bridge(&g.world, tx, ty)
			if !supported {
				p.falling = true
			}
			if p.falling {
				p.vel.y = min(p.vel.y + GRAVITY * 1.15 * dt, MAX_FALL_SPEED)
				p.pos += p.vel * dt
				p.angle += p.vel.y * 0.008 * dt

				// Crush enemies!
				for ei in 0 ..< MAX_ENEMIES {
					e := &g.enemies[ei]
					if e.active && math.hypot(e.pos.x - p.pos.x, e.pos.y - p.pos.y) < 26 {
						enemy_damage(g, e, 250, -1, {0, 140})
					}
				}
				// Crush players (classic arcade boulder hazard!)
				if p.vel.y > 160 {
					for slot in 0 ..< MAX_PLAYERS {
						pl := &g.players[slot]
						if pl.active && pl.alive && math.hypot(pl.pos.x - p.pos.x, pl.pos.y - p.pos.y) < 22 {
							player_kill(g, pl, -1, "CRUSHED BY BOULDER!")
						}
					}
				}

				// Hit ground
				btx, bty := world_to_tile(p.pos + {0, p.h * 0.5})
				if world_is_solid(&g.world, btx, bty) {
					if p.vel.y > 220 {
						// Smash dirt beneath or shatter on impact
						add_camera_shake(g, 8.0)
						world_damage_tile(g, btx, bty, 28, -1, true)
						audio_play_at(g, p.pos, .Prop_Boulder_Crash, 1.0, 0.96)
					}
					p.pos.y = f32(bty) * TILE_SIZE - p.h * 0.5
					p.vel.y = 0
					p.falling = false
				}
			}

		case .Cage, .Crate, .Sandbags, .Watch_Spotlight:
			prop_apply_gravity(g, p, dt)

		case .Ammo_Stack, .Napalm_Can:
			if p.ignited {
				p.fuse -= dt
				spawn_particle(g, .Fire, p.pos + {0, -14}, {rng_range(&g.rng_state, -30, 30), -95}, 7, {255, 145, 25, 255}, 0.22)
				if p.fuse <= 0 {
					prop_damage(g, p, 999, -1, true)
					continue
				}
			}
			prop_apply_gravity(g, p, dt)

		case .Campfire:
			prop_apply_gravity(g, p, dt)
			if rng_f32(&g.rng_state) < 4.5 * dt {
				spawn_particle(g, .Smoke, p.pos + {rng_range(&g.rng_state, -6, 6), -14},
					{rng_range(&g.rng_state, -14, 14), rng_range(&g.rng_state, -55, -28)},
					rng_range(&g.rng_state, 6, 11), {155, 150, 145, 130}, 0.75)
			}
			if rng_f32(&g.rng_state) < 6.0 * dt {
				spawn_particle(g, .Spark, p.pos + {rng_range(&g.rng_state, -8, 8), -6},
					{rng_range(&g.rng_state, -24, 24), rng_range(&g.rng_state, -100, -45)},
					2.5, {255, 195, 70, 240}, 0.35)
			}

		case .Barbed_Wire:
			prop_apply_gravity(g, p, dt)
			// Slow & scratch enemies walking through barbed wire!
			for ei in 0 ..< MAX_ENEMIES {
				e := &g.enemies[ei]
				if !e.active || e.kind == .Turret { continue }
				if math.abs(e.pos.x - p.pos.x) < 20 && math.abs(e.pos.y - p.pos.y) < 18 {
					e.vel.x *= 0.42
					if rng_f32(&g.rng_state) < 3.0 * dt {
						enemy_damage(g, e, 6, -1, {0, -40})
					}
				}
			}
			// Slightly slows players trudging through it (jump or slash it!)
			for slot in 0 ..< MAX_PLAYERS {
				pl := &g.players[slot]
				if !pl.active || !pl.alive || pl.dash_timer > 0 { continue }
				if math.abs(pl.pos.x - p.pos.x) < 18 && math.abs(pl.pos.y - p.pos.y) < 16 {
					pl.vel.x *= 0.65
				}
			}

		case .Landmine:
			prop_apply_gravity(g, p, dt)
			triggered := false
			for ei in 0 ..< MAX_ENEMIES {
				e := &g.enemies[ei]
				if e.active && e.kind != .Turret && math.abs(e.pos.x - p.pos.x) < 18 && math.abs((e.pos.y + e.h * 0.5) - (p.pos.y + p.h * 0.5)) < 16 {
					triggered = true
					break
				}
			}
			if !triggered {
				for slot in 0 ..< MAX_PLAYERS {
					pl := &g.players[slot]
					if pl.active && pl.alive && pl.invuln_timer <= 0 && math.abs(pl.pos.x - p.pos.x) < 16 && math.abs((pl.pos.y + pl.h * 0.5) - (p.pos.y + p.h * 0.5)) < 15 {
						triggered = true
						break
					}
				}
			}
			if !triggered {
				// Panicking chickens & pigs can hilariously trip landmines!
				for ci in 0 ..< MAX_CRITTERS {
					c := &g.critters[ci]
					if c.active && math.abs(c.pos.x - p.pos.x) < 16 && math.abs(c.pos.y - (p.pos.y + p.h * 0.5)) < 14 {
						triggered = true
						break
					}
				}
			}
			if triggered {
				prop_damage(g, p, 999, -1, false)
				continue
			}
		}
	}
}

prop_apply_gravity :: proc(g: ^Game_State, p: ^Prop, dt: f32) {
	tx, ty := world_to_tile(p.pos + {0, p.h * 0.5 + 2})
	if !world_is_solid(&g.world, tx, ty) && !world_is_bridge(&g.world, tx, ty) {
		p.vel.y = min(p.vel.y + GRAVITY * dt, MAX_FALL_SPEED)
		p.pos.y += p.vel.y * dt
		btx, bty := world_to_tile(p.pos + {0, p.h * 0.5})
		if world_is_solid(&g.world, btx, bty) || world_is_bridge(&g.world, btx, bty) {
			p.pos.y = f32(bty) * TILE_SIZE - p.h * 0.5
			if p.vel.y > 320 && (p.kind == .Barrel_Red || p.kind == .Oil_Drum || p.kind == .Ammo_Stack || p.kind == .Napalm_Can || p.kind == .Landmine) {
				prop_damage(g, p, 999, -1)
			}
			p.vel.y = 0
		}
	} else {
		p.vel.y = 0
	}
	// Friction on horizontal velocity (e.g., MacBrover tossing a barrel!)
	if math.abs(p.vel.x) > 1 {
		p.pos.x += p.vel.x * dt
		p.vel.x *= math.pow(f32(0.08), dt)
		htx, hty := world_to_tile(p.pos + {(p.w * 0.5 + 2) * (1 if p.vel.x > 0 else -1), 0})
		if world_is_solid(&g.world, htx, hty) {
			if math.abs(p.vel.x) > 180 && (p.kind == .Barrel_Red || p.kind == .Propane_Blue || p.kind == .Oil_Drum || p.kind == .Ammo_Stack || p.kind == .Napalm_Can) {
				prop_damage(g, p, 999, -1)
			}
			p.vel.x = -p.vel.x * 0.35
		}
	}
	// Invisible screen-edge boundaries for props (no ugly vertical steel walls!)
	min_px := p.w * 0.5 + 4.0
	max_px := f32(g.world.w) * TILE_SIZE - p.w * 0.5 - 4.0
	if p.pos.x < min_px { p.pos.x = min_px; p.vel.x = math.abs(p.vel.x) * 0.35 }
	if p.pos.x > max_px { p.pos.x = max_px; p.vel.x = -math.abs(p.vel.x) * 0.35 }
}

// ============================================================================
// Master Explosion System (Crater + Chain Reactions + Full Friendly Fire!)
// ============================================================================
create_explosion :: proc(g: ^Game_State, pos: Vec2, radius: f32, damage: f32, attacker: i8, ignite_fire: bool = false) {
	exp_id := Sfx_Id.Exp_Heavy if radius >= 92.0 else Sfx_Id.Exp_Small
	audio_play_at(g, pos, exp_id, 1.0, 1.0, 1400.0)
	add_camera_shake(g, min(22.0, radius * 0.17))
	g.save.total_explosions += 1
	if g.save.total_explosions >= 25 {
		achievement_unlock(g, .Cool_Guys)
	}

	// Dynamic light flash + Multi-frame Hi-Bit pixel fireball!
	spawn_light(g, pos, radius * 2.2, {255, 195, 75, 255}, 0.24)
	if g.save.graphics.explosion_flash != .Off {
		g.flash_overlay_alpha = min(1.0, g.flash_overlay_alpha + clamp(radius / 185.0, 0.22, 0.72))
	}
	spawn_explosion_fx(g, pos, radius)
	spawn_particle(g, .Shockwave, pos, {0, 0}, radius * 1.15, {255, 230, 150, 220}, 0.22)

	// Fireball + smoke + sparks (Ultra 150% Overdrive adds extra fiery embers!)
	spark_cnt := 24 if g.save.graphics.particle_density == .Ultra else 16
	fire_cnt  := 30 if g.save.graphics.particle_density == .Ultra else 22
	for _ in 0 ..< fire_cnt {
		ang := rng_range(&g.rng_state, 0, math.TAU)
		spd := rng_range(&g.rng_state, radius * 0.8, radius * 3.4)
		spawn_particle(g, .Fire, pos + {math.cos(ang), math.sin(ang)} * rng_range(&g.rng_state, 0, radius * 0.25),
			{math.cos(ang) * spd, math.sin(ang) * spd - 45},
			rng_range(&g.rng_state, 10, 24), {255, u8(rng_int(&g.rng_state, 90, 210)), 25, 255}, rng_range(&g.rng_state, 0.22, 0.48))
	}
	for _ in 0 ..< 14 {
		ang := rng_range(&g.rng_state, 0, math.TAU)
		spd := rng_range(&g.rng_state, 30, 160)
		spawn_particle(g, .Smoke, pos, {math.cos(ang) * spd, math.sin(ang) * spd - 70},
			rng_range(&g.rng_state, 14, 30), {55, 52, 56, 200}, rng_range(&g.rng_state, 0.55, 1.15))
	}
	for _ in 0 ..< spark_cnt {
		ang := rng_range(&g.rng_state, 0, math.TAU)
		spd := rng_range(&g.rng_state, 180, 520)
		spawn_particle(g, .Spark, pos, {math.cos(ang) * spd, math.sin(ang) * spd - 80},
			rng_range(&g.rng_state, 2.5, 5), {255, 245, 150, 255}, rng_range(&g.rng_state, 0.25, 0.55))
	}

	// Carve crater into destructible tiles
	cx, cy := world_to_tile(pos)
	tr := i32(math.ceil(radius / TILE_SIZE))
	for ty := cy - tr; ty <= cy + tr; ty += 1 {
		for tx := cx - tr; tx <= cx + tr; tx += 1 {
			if !world_in_bounds(&g.world, tx, ty) { continue }
			c := tile_to_center(tx, ty)
			d := math.hypot(c.x - pos.x, c.y - pos.y)
			if d <= radius {
				falloff := 1.0 - (d / (radius + 8.0)) * 0.55
				world_damage_tile(g, tx, ty, damage * falloff, attacker, true)
				if ignite_fire && d > radius * 0.55 && rng_f32(&g.rng_state) < 0.45 {
					world_ignite_tile(g, tx, ty, 5.5)
				}
			}
		}
	}

	// Alert nearby enemies to sound of explosion!
	alert_enemies_in_radius(g, pos, radius * 5.2)

	// Damage enemies
	killed_here := 0
	for i in 0 ..< MAX_ENEMIES {
		e := &g.enemies[i]
		if !e.active { continue }
		d := math.hypot(e.pos.x - pos.x, e.pos.y - pos.y)
		if d <= radius + 16 {
			dir := Vec2{e.pos.x - pos.x, e.pos.y - pos.y}
			if d > 0.01 { dir = dir * (1.0 / d) } else { dir = {0, -1} }
			falloff := 1.0 - (d / (radius + 24)) * 0.5
			if enemy_damage(g, e, damage * falloff, attacker, dir * 420 + {0, -180}, .Blast) {
				killed_here += 1
			} else if ignite_fire {
				enemy_ignite(g, e)
			}
		}
	}

	// Dramatic mini slow-mo when blowing up 3+ enemies at once + Announcer Multikill!
	if killed_here >= 2 {
		audio_play_multikill(killed_here)
	}
	if killed_here >= 3 && g.slowmo_timer < 0.25 {
		g.slowmo_timer = 0.28
		g.time_scale = 0.35
	}

	// Damage boss
	if g.boss.active && !g.boss.defeated {
		boss_damage_area(g, pos, radius, damage * 0.85, attacker)
	}

	// Damage mission core objective if present
	if g.world.has_core_obj && !g.world.core_dead {
		if math.hypot(g.world.objective_x - pos.x, g.world.objective_y - pos.y) <= radius + 36 {
			damage_mission_core(g, damage)
		}
	}

	// Chain-react props, shatter buildings/decor & panic critters!
	for i in 0 ..< MAX_PROPS {
		p := &g.props[i]
		if !p.active { continue }
		d := math.hypot(p.pos.x - pos.x, p.pos.y - pos.y)
		if d <= radius + 16 {
			prop_damage(g, p, damage, attacker, true)
		}
	}
	decor_blast_impulse(g, pos, radius, damage, ignite_fire)
	critters_panic_in_radius(g, pos, radius * 4.5)
	for ci in 0 ..< MAX_CRITTERS {
		c := &g.critters[ci]
		if !c.active { continue }
		d := math.hypot(c.pos.x - pos.x, c.pos.y - pos.y)
		if d <= radius + 14 {
			dir := Vec2{c.pos.x - pos.x, c.pos.y - pos.y}
			if d > 0.01 { dir = dir * (1.0 / d) } else { dir = {0, -1} }
			critter_damage(g, c, damage, dir * 320 + {0, -160})
		}
	}

	// FULL FRIENDLY FIRE (Helldivers chaos!): blasts kill/launch players inside lethal radius!
	for slot in 0 ..< MAX_PLAYERS {
		pl := &g.players[slot]
		if !pl.active || !pl.alive || pl.invuln_timer > 0 { continue }
		d := math.hypot(pl.pos.x - pos.x, pl.pos.y - pos.y)
		if d <= radius * 0.72 {
			// Self-damage check: allow slight grace on own close grenade only? No, pure Helldivers chaos!
			reason := "BLOWN TO BITS!"
			if attacker >= 0 && u8(attacker) != pl.slot {
				reason = "FRIENDLY FIRE BLAST!"
			}
			player_kill(g, pl, attacker, reason, .Blast)
		} else if d <= radius * 1.15 {
			// Shockwave knockback without instant kill on the edge!
			dir := Vec2{pl.pos.x - pos.x, pl.pos.y - pos.y}
			if d > 0.01 { dir = dir * (1.0 / d) }
			pl.vel += dir * 320 + {0, -140}
		}
	}

	push_net_event(g, Net_World_Event{
		kind = .Explosion,
		a    = i16(pos.x),
		b    = i16(pos.y),
		val  = radius,
	})
}
