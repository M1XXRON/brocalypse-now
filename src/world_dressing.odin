package main

import "core:math"
import rl "vendor:raylib"

// ============================================================================
// BROCALYPSE NOW — Milestone 2.5 World Dressing, Destructible Buildings & Critters
// - 3 Depth Layers (Back, Mid, Front) for crystal-clear combat readability
// - Destructible Vietnam Jungle buildings, interiors, flora & falling gravity
// - Broforce-style panicking village chickens & pigs that can trip landmines!
// ============================================================================

decor_is_backwall :: proc(kind: Decor_Kind) -> bool {
	return kind == .Wall_HQ || kind == .Wall_Barracks || kind == .Wall_Bamboo
}

decor_is_flora :: proc(kind: Decor_Kind) -> bool {
	return kind >= .Palm_Tall && kind <= .Front_Foliage
}

decor_is_building :: proc(kind: Decor_Kind) -> bool {
	return kind >= .Military_Tent && kind <= .Supply_Shed
}

decor_debris_color :: proc(biome: Biome, kind: Decor_Kind) -> rl.Color {
	if decor_is_flora(kind) {
		switch biome {
		case .Jungle:   return {225, 62, 54, 255} if kind == .Hibiscus_Shrub else {66, 148, 56, 255}
		case .Mountain: return {220, 236, 248, 255} if kind == .Front_Foliage else {76, 122, 108, 255}
		case .Refinery: return {138, 124, 114, 255}
		case .Citadel:  return {215, 74, 42, 255} if kind == .Hibiscus_Shrub else {74, 68, 78, 255}
		}
	}
	switch kind {
	case .Military_Tent, .Camo_Net:
		return {188, 204, 218, 255} if biome == .Mountain else {98, 112, 74, 255}
	case .Stilt_Hut, .Wall_Bamboo:
		return {142, 112, 82, 255} if biome == .Mountain else {186, 152, 86, 255}
	case .Checkpoint_Booth, .Rooftop_Dish, .Locker_Bunk, .Ceiling_Lamp:
		return {135, 148, 156, 255}
	case .Sandbag_Pillbox:
		return {165, 174, 186, 255} if biome == .Mountain else {184, 158, 110, 255}
	case .Supply_Shed, .Radio_Desk, .Weapon_Rack, .Supply_Stack, .Wall_Barracks:
		return {148, 102, 58, 255}
	case .Wall_HQ:
		return {118, 112, 98, 255}
	case .Danger_Sign:
		return {235, 192, 42, 255}
	case .Enemy_Banner:
		return {212, 42, 38, 255}
	case .Palm_Tall, .Palm_Lean, .Bamboo_Grove, .Fern_Bush, .Hibiscus_Shrub, .Hanging_Vines_A, .Hanging_Vines_B, .Front_Foliage:
		return {66, 148, 56, 255}
	}
	return {150, 125, 90, 255}
}

spawn_decor :: proc(
	g: ^Game_State,
	kind: Decor_Kind,
	layer: Decor_Layer,
	pos: Vec2,
	flip_x: f32 = 1.0,
	custom_w: f32 = 0,
	custom_h: f32 = 0,
) -> ^Decor_Object {
	for i in 0 ..< MAX_DECORS {
		if !g.decors[i].active {
			d := &g.decors[i]
			d^ = Decor_Object{
				active        = true,
				kind          = kind,
				layer         = layer,
				pos           = pos,
				flip_x        = 1.0 if flip_x >= 0 else -1.0,
				destructible  = true,
				falls_on_void = true,
			}
			switch kind {
			case .Military_Tent:
				d.w, d.h, d.hp = 148, 116, 75
			case .Stilt_Hut:
				d.w, d.h, d.hp = 142, 134, 85
			case .Checkpoint_Booth:
				d.w, d.h, d.hp = 146, 122, 90
			case .Sandbag_Pillbox:
				d.w, d.h, d.hp = 134, 92, 115
			case .Supply_Shed:
				d.w, d.h, d.hp = 144, 116, 95
			case .Wall_HQ, .Wall_Barracks, .Wall_Bamboo:
				d.w = custom_w if custom_w > 0 else 128
				d.h = custom_h if custom_h > 0 else 96
				d.hp = 160
				d.falls_on_void = false
			case .Danger_Sign:
				d.w, d.h, d.hp = 46, 48, 18
			case .Camo_Net:
				d.w, d.h, d.hp = 68, 56, 22
				d.falls_on_void = false
				d.top_anchored = true
			case .Radio_Desk:
				d.w, d.h, d.hp = 54, 48, 26
			case .Weapon_Rack:
				d.w, d.h, d.hp = 48, 54, 28
			case .Locker_Bunk:
				d.w, d.h, d.hp = 66, 56, 36
			case .Ceiling_Lamp:
				d.w, d.h, d.hp = 42, 42, 12
				d.falls_on_void = false
				d.top_anchored = true
			case .Supply_Stack:
				d.w, d.h, d.hp = 56, 48, 30
			case .Enemy_Banner:
				d.w, d.h, d.hp = 54, 66, 22
			case .Rooftop_Dish:
				d.w, d.h, d.hp = 58, 66, 42
			case .Palm_Tall:
				d.w, d.h, d.hp = 128, 152, 48
			case .Palm_Lean:
				d.w, d.h, d.hp = 126, 146, 44
			case .Bamboo_Grove:
				d.w, d.h, d.hp = 92, 124, 34
			case .Fern_Bush:
				d.w, d.h, d.hp = 64, 48, 14
			case .Hibiscus_Shrub:
				d.w, d.h, d.hp = 60, 48, 14
			case .Hanging_Vines_A, .Hanging_Vines_B:
				d.w, d.h, d.hp = 66, 72, 14
				d.falls_on_void = false
				d.top_anchored = true
			case .Front_Foliage:
				d.w, d.h, d.hp = 72, 44, 14
			}
			if custom_w > 0 && !decor_is_backwall(kind) { d.w = custom_w }
			if custom_h > 0 && !decor_is_backwall(kind) { d.h = custom_h }
			d.max_hp = d.hp
			return d
		}
	}
	return nil
}

decor_center :: proc(d: ^Decor_Object) -> Vec2 {
	if decor_is_backwall(d.kind) {
		return d.pos
	}
	if d.top_anchored {
		return {d.pos.x, d.pos.y + d.h * 0.45}
	}
	return {d.pos.x, d.pos.y - d.h * 0.46}
}

decor_damage :: proc(g: ^Game_State, d: ^Decor_Object, dmg: f32, blast_dir_x: f32 = 0, ignite: bool = false) {
	if !d.active || !d.destructible { return }
	d.hp -= dmg
	d.hit_flash = 0.10
	d.sway_vel += clamp(blast_dir_x * 0.65, -240, 240)
	if ignite && !decor_is_backwall(d.kind) && d.kind != .Rooftop_Dish && d.kind != .Ceiling_Lamp {
		d.fire_timer = max(d.fire_timer, 3.8)
	}

	c := decor_center(d)
	col := decor_debris_color(g.world.biome, d.kind)

	if d.hp <= 0 {
		d.active = false
		if decor_is_building(d.kind) {
			add_camera_shake(g, 7.5)
			audio_play_at(g, c, .Tile_Wood_Break, 0.78, 0.95)
			spawn_vfx_burst(g, .Wood_Splinters, c, 54, 92, 0.32)
			spawn_vfx_burst(g, .Smoke_Plume, c + {0, -10}, 48, 86, 0.44, 1.0, 0, {0, -30})
			for _ in 0 ..< 16 {
				spawn_particle(g, .Debris, c + {rng_range(&g.rng_state, -d.w * 0.3, d.w * 0.3), rng_range(&g.rng_state, -d.h * 0.25, d.h * 0.25)},
					{rng_range(&g.rng_state, -240, 240), rng_range(&g.rng_state, -310, -50)},
					rng_range(&g.rng_state, 5, 11), col, rng_range(&g.rng_state, 0.45, 0.95))
			}
			for _ in 0 ..< 6 {
				spawn_particle(g, .Smoke, c + {rng_range(&g.rng_state, -28, 28), rng_range(&g.rng_state, -24, 12)},
					{rng_range(&g.rng_state, -35, 35), rng_range(&g.rng_state, -90, -35)},
					rng_range(&g.rng_state, 14, 24), {68, 64, 62, 185}, rng_range(&g.rng_state, 0.55, 1.05))
			}
		} else if decor_is_flora(d.kind) {
			audio_play_at(g, c, .Tile_Wood_Break, 1.25, 0.55)
			if d.kind == .Palm_Tall || d.kind == .Palm_Lean || d.kind == .Bamboo_Grove {
				spawn_vfx_burst(g, .Wood_Splinters, c, 40, 68, 0.26)
			}
			cnt := 11 if (d.kind == .Palm_Tall || d.kind == .Palm_Lean) else 6
			for _ in 0 ..< cnt {
				pcol := col if rng_f32(&g.rng_state) < 0.7 else rl.Color{116, 86, 52, 255}
				spawn_particle(g, .Feather, c + {rng_range(&g.rng_state, -d.w * 0.25, d.w * 0.25), rng_range(&g.rng_state, -d.h * 0.3, d.h * 0.2)},
					{rng_range(&g.rng_state, -190, 190), rng_range(&g.rng_state, -230, -30)},
					rng_range(&g.rng_state, 4, 8), pcol, rng_range(&g.rng_state, 0.55, 1.1))
			}
		} else if d.kind == .Ceiling_Lamp || d.kind == .Rooftop_Dish {
			audio_play_at(g, c, .Hit_Steel_Ricochet, 1.05, 0.80)
			spawn_vfx_burst(g, .Electric_Zap, c, 28, 52, 0.24, 1.0, 0, {}, true)
			for _ in 0 ..< 10 {
				spawn_particle(g, .Spark, c, {rng_range(&g.rng_state, -220, 220), rng_range(&g.rng_state, -220, 40)},
					rng_range(&g.rng_state, 2.5, 5.0), {255, 240, 120, 255}, rng_range(&g.rng_state, 0.25, 0.55))
			}
		} else {
			audio_play_at(g, c, .Tile_Wood_Break, 1.05, 0.65)
			for _ in 0 ..< 8 {
				spawn_particle(g, .Debris, c + {rng_range(&g.rng_state, -14, 14), rng_range(&g.rng_state, -12, 12)},
					{rng_range(&g.rng_state, -180, 180), rng_range(&g.rng_state, -240, -40)},
					rng_range(&g.rng_state, 4, 8), col, rng_range(&g.rng_state, 0.35, 0.75))
			}
		}
	} else {
		// Chip / leaf burst without destroying
		for _ in 0 ..< 2 {
			spawn_particle(g, .Debris, c + {rng_range(&g.rng_state, -10, 10), rng_range(&g.rng_state, -10, 10)},
				{rng_range(&g.rng_state, -110, 110), rng_range(&g.rng_state, -140, -25)},
				rng_range(&g.rng_state, 3, 6), col, 0.30)
		}
	}
}

decor_blast_impulse :: proc(g: ^Game_State, pos: Vec2, radius: f32, damage: f32, ignite: bool) {
	for i in 0 ..< MAX_DECORS {
		d := &g.decors[i]
		if !d.active { continue }
		c := decor_center(d)
		dist := math.hypot(c.x - pos.x, c.y - pos.y)
		// Shockwave sways nearby trees, banners, lamps & vines even outside lethal radius!
		if dist < radius * 2.2 {
			dir_x: f32 = 1.0 if c.x >= pos.x else -1.0
			push := (1.0 - dist / (radius * 2.2)) * 220.0
			d.sway_vel += dir_x * push
		}
		hit_r := radius + min(d.w, d.h) * 0.25
		if dist <= hit_r && d.destructible {
			falloff := 1.0 - (dist / max(hit_r + 12.0, 1.0)) * 0.45
			// Backwalls take reduced blast damage so building interiors tear away gradually!
			mult: f32 = 0.55 if decor_is_backwall(d.kind) else 0.95
			decor_damage(g, d, damage * falloff * mult, c.x - pos.x, ignite)
		}
	}
}

decors_update :: proc(g: ^Game_State, dt: f32) {
	for i in 0 ..< MAX_DECORS {
		d := &g.decors[i]
		if !d.active { continue }

		if d.hit_flash > 0 { d.hit_flash -= dt }

		// Spring-damped sway physics for palms, banners, lamps & hanging vines
		if math.abs(d.sway) > 0.01 || math.abs(d.sway_vel) > 0.01 {
			d.sway_vel += -d.sway * 26.0 * dt
			d.sway_vel *= math.pow(f32(0.06), dt)
			d.sway = clamp(d.sway + d.sway_vel * dt, -26.0, 26.0)
		}

		// Burning decor
		if d.fire_timer > 0 {
			d.fire_timer -= dt
			c := decor_center(d)
			if rng_f32(&g.rng_state) < 0.24 {
				spawn_particle(g, .Fire, c + {rng_range(&g.rng_state, -d.w * 0.25, d.w * 0.25), rng_range(&g.rng_state, -10, 10)},
					{rng_range(&g.rng_state, -24, 24), rng_range(&g.rng_state, -90, -35)},
					rng_range(&g.rng_state, 5, 10), {255, 132, 32, 225}, 0.28)
			}
			decor_damage(g, d, 11.0 * dt, 0, false)
			if !d.active { continue }
		}

		// Top-anchored props (lamps, hanging vines, camo nets) break if ceiling tile above is destroyed!
		if d.top_anchored {
			tx, ty := world_to_tile({d.pos.x, d.pos.y - 4.0})
			if !world_is_solid(&g.world, tx, ty) && !world_is_bridge(&g.world, tx, ty) {
				decor_damage(g, d, 999, 0, false)
				continue
			}
		}

		// Grounded buildings, furniture & trees fall into craters if floor below is blown out!
		if d.falls_on_void {
			half_span := min(d.w * 0.28, 36.0)
			tx_l, ty := world_to_tile({d.pos.x - half_span, d.pos.y + 3.0})
			tx_m, _  := world_to_tile({d.pos.x, d.pos.y + 3.0})
			tx_r, _  := world_to_tile({d.pos.x + half_span, d.pos.y + 3.0})
			supported := world_is_solid(&g.world, tx_m, ty) || world_is_bridge(&g.world, tx_m, ty) ||
				(decor_is_building(d.kind) && (world_is_solid(&g.world, tx_l, ty) || world_is_solid(&g.world, tx_r, ty)))
			if !supported {
				d.vel.y = min(d.vel.y + GRAVITY * 0.92 * dt, MAX_FALL_SPEED)
				d.pos.y += d.vel.y * dt
				btx, bty := world_to_tile({d.pos.x, d.pos.y})
				if world_is_solid(&g.world, btx, bty) || world_is_bridge(&g.world, btx, bty) {
					d.pos.y = f32(bty) * TILE_SIZE
					if d.vel.y > 220.0 {
						// Heavy crash damage when a building/furniture/tree drops into a crater!
						decor_damage(g, d, d.vel.y * 0.22, 0, false)
					}
					d.vel.y = 0
				} else if d.pos.y > f32(g.world.h - 2) * TILE_SIZE {
					d.active = false
				}
			} else {
				d.vel.y = 0
			}
		}
	}
}

// ============================================================================
// Broforce-Style Panicking Village Critters (Chickens & Pigs!)
// ============================================================================
spawn_critter :: proc(g: ^Game_State, kind: Critter_Kind, pos: Vec2) -> ^Critter {
	for i in 0 ..< MAX_CRITTERS {
		if !g.critters[i].active {
			c := &g.critters[i]
			c^ = Critter{
				active   = true,
				kind     = kind,
				pos      = pos,
				facing   = 1.0 if rng_f32(&g.rng_state) < 0.5 else -1.0,
				hp       = 10.0 if kind == .Chicken else 18.0,
				wander_t = rng_range(&g.rng_state, 0.5, 2.2),
			}
			return c
		}
	}
	return nil
}

critters_panic_in_radius :: proc(g: ^Game_State, pos: Vec2, radius: f32) {
	for i in 0 ..< MAX_CRITTERS {
		c := &g.critters[i]
		if !c.active { continue }
		if math.hypot(c.pos.x - pos.x, c.pos.y - pos.y) <= radius {
			was_calm := c.panic_timer <= 0.1
			c.panic_timer = rng_range(&g.rng_state, 3.2, 5.5)
			c.facing = 1.0 if c.pos.x >= pos.x else -1.0
			if was_calm {
				c.vel.y = -150.0 if c.kind == .Chicken else -110.0
				if c.kind == .Chicken {
					audio_play_at(g, c.pos, .Turkey_Gobble, 1.38, 0.45)
				}
			}
		}
	}
}

critter_damage :: proc(g: ^Game_State, c: ^Critter, dmg: f32, knock: Vec2) {
	if !c.active { return }
	c.hp -= dmg
	c.panic_timer = 5.0
	c.vel += knock * 0.45
	if c.hp <= 0 {
		c.active = false
		if c.kind == .Chicken {
			// Classic comedic Broforce feather explosion!
			audio_play_at(g, c.pos, .Turkey_Gobble, 1.55, 0.65)
			for _ in 0 ..< 16 {
				col := rl.Color{248, 244, 232, 255} if rng_f32(&g.rng_state) < 0.72 else rl.Color{198, 148, 92, 255}
				spawn_particle(g, .Feather, c.pos + {0, -6},
					{rng_range(&g.rng_state, -220, 220), rng_range(&g.rng_state, -260, -40)},
					rng_range(&g.rng_state, 5, 9), col, rng_range(&g.rng_state, 0.75, 1.35))
			}
			spawn_float_text(g, c.pos + {0, -18}, "CLUCK!!", {255, 242, 180, 255}, 0.82)
		} else {
			// Gore Deluxe bacon burst!
			audio_play_at(g, c.pos, .Hit_Flesh, 1.35, 0.75)
			world_splatter_blood(g, c.pos, 32.0)
			spawn_death_anim(g, c.pos, c.facing, .Standard, 0.72, false)
			for _ in 0 ..< 12 {
				spawn_particle(g, .Blood, c.pos,
					{rng_range(&g.rng_state, -200, 200), rng_range(&g.rng_state, -240, -30)},
					rng_range(&g.rng_state, 4, 8), {210, 26, 26, 255}, 0.55)
			}
			spawn_float_text(g, c.pos + {0, -18}, "BACON!!", {255, 165, 140, 255}, 0.85)
		}
	}
}

critters_update :: proc(g: ^Game_State, dt: f32) {
	for i in 0 ..< MAX_CRITTERS {
		c := &g.critters[i]
		if !c.active { continue }

		if c.panic_timer > 0 {
			c.panic_timer -= dt
			spd: f32 = 165.0 if c.kind == .Chicken else 148.0
			c.vel.x = c.facing * spd
			c.anim_t += dt * 16.0
			// Chickens flutter-hop in panic!
			if c.kind == .Chicken && c.on_ground && rng_f32(&g.rng_state) < 2.2 * dt {
				c.vel.y = -210.0
			}
			if c.kind == .Chicken && rng_f32(&g.rng_state) < 3.5 * dt {
				spawn_particle(g, .Feather, c.pos + {0, -6}, {-c.facing * 45, rng_range(&g.rng_state, -60, -10)},
					5.5, {248, 244, 232, 240}, 0.65)
			}
		} else {
			c.wander_t -= dt
			if c.wander_t <= 0 {
				c.wander_t = rng_range(&g.rng_state, 0.9, 2.6)
				r := rng_f32(&g.rng_state)
				if r < 0.35 {
					c.vel.x = 0
				} else {
					c.facing = 1.0 if r < 0.68 else -1.0
					c.vel.x = c.facing * (34.0 if c.kind == .Chicken else 28.0)
				}
			}
			if math.abs(c.vel.x) > 4 {
				c.anim_t += dt * 6.5
			}
		}

		// Gravity & tile collision
		grav_mult: f32 = 0.62 if (c.kind == .Chicken && c.vel.y > 0) else 1.0
		c.vel.y = min(c.vel.y + GRAVITY * grav_mult * dt, MAX_FALL_SPEED)

		// Horizontal step
		nx := c.pos.x + c.vel.x * dt
		htx, hty := world_to_tile({nx + c.facing * 10.0, c.pos.y - 6.0})
		if world_is_solid(&g.world, htx, hty) || nx < 18.0 || nx > f32(g.world.w) * TILE_SIZE - 18.0 {
			// Hop over 1-tile ledges when panicking, otherwise turn around!
			if c.panic_timer > 0 && c.on_ground && !world_is_solid(&g.world, htx, hty - 1) && nx > 20.0 && nx < f32(g.world.w) * TILE_SIZE - 20.0 {
				c.vel.y = -290.0
			} else {
				c.facing = -c.facing
				c.vel.x = c.facing * math.abs(c.vel.x)
			}
		} else {
			c.pos.x = nx
		}

		// Vertical step
		ny := c.pos.y + c.vel.y * dt
		c.on_ground = false
		if c.vel.y >= 0 {
			btx, bty := world_to_tile({c.pos.x, ny})
			if world_is_solid(&g.world, btx, bty) || world_is_bridge(&g.world, btx, bty) {
				c.pos.y = f32(bty) * TILE_SIZE
				c.vel.y = 0
				c.on_ground = true
			} else {
				c.pos.y = ny
			}
		} else {
			ttx, tty := world_to_tile({c.pos.x, ny - 14.0})
			if world_is_solid(&g.world, ttx, tty) {
				c.vel.y = 0
			} else {
				c.pos.y = ny
			}
		}

		if c.pos.y > f32(g.world.h - 2) * TILE_SIZE {
			c.active = false
		}
	}
}
