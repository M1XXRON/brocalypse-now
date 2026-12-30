package main

import "core:math"
import rl "vendor:raylib"

// ============================================================================
// Particles, Gibs, Dynamic Light Flashes, Screen Shake & Floating Combat Text
// ============================================================================

add_camera_shake :: proc(g: ^Game_State, amount: f32) {
	mult: f32 = 1.0
	switch g.save.shake_level {
	case .Full: mult = 1.0
	case .Half: mult = 0.5
	case .Off:  mult = 0.0
	}
	if mult <= 0.001 { return }
	g.cam.shake = min(28.0, g.cam.shake + amount * mult)
}

spawn_particle :: proc(g: ^Game_State, kind: Particle_Kind, pos, vel: Vec2, size: f32, color: rl.Color, life: f32) {
	// Respect Debris & Shell Casing quality setting
	if kind == .Shell_Casing && g.save.graphics.debris == .Low {
		return
	}
	if kind == .Debris && g.save.graphics.debris == .Low && rng_f32(&g.rng_state) > 0.45 {
		return
	}
	// Respect Streamer-Safe Gore mode (no arterial red droplets)
	if kind == .Blood && g.save.gore_level == .Off_Streamer_Safe {
		return
	}
	// Respect Particle Density budget & probabilistic throttling (keep Shockwave/Muzzle/Flag always visible)
	if kind != .Shockwave && kind != .Muzzle && kind != .Flag_Confetti {
		dens := graphics_particle_density_mult(g.save.graphics.particle_density)
		if dens < 0.99 && rng_f32(&g.rng_state) > dens {
			return
		}
	}
	cap_slots := graphics_particle_active_cap(g.save.graphics.particle_density)
	for i in 0 ..< cap_slots {
		if !g.particles[i].active {
			grav: f32 = GRAVITY * 0.7
			switch kind {
			case .Fire:          grav = -140
			case .Smoke:         grav = -75
			case .Shockwave, .Muzzle: grav = 0
			case .Feather:       grav = 95
			case .Flag_Confetti: grav = 160
			case .Spark, .Blood, .Debris, .Shell_Casing:
			}
			g.particles[i] = Particle{
				active   = true,
				kind     = kind,
				pos      = pos,
				vel      = vel,
				size     = size,
				angle    = rng_range(&g.rng_state, 0, math.TAU),
				ang_vel  = rng_range(&g.rng_state, -12, 12),
				color    = color,
				life     = life,
				max_life = life,
				gravity  = grav,
			}
			return
		}
	}
}

spawn_light :: proc(g: ^Game_State, pos: Vec2, radius: f32, color: rl.Color, life: f32) {
	for i in 0 ..< MAX_LIGHTS {
		if !g.lights[i].active {
			g.lights[i] = Light_Flash{
				active   = true,
				pos      = pos,
				radius   = radius,
				color    = color,
				life     = life,
				max_life = life,
			}
			return
		}
	}
}

spawn_explosion_fx :: proc(g: ^Game_State, pos: Vec2, radius: f32) {
	for i in 0 ..< MAX_EXPLOSIONS {
		if !g.explosions[i].active {
			variant: i32 = 0
			if radius >= 115.0 {
				variant = 4 // Massive airstrike/radar blast
			} else if radius >= 102.0 {
				variant = 3 if (rng_next(&g.rng_state) % 2 == 0) else 0
			} else {
				variant = i32(rng_next(&g.rng_state) % 3)
			}
			g.explosions[i] = Explosion_FX{
				active   = true,
				pos      = pos,
				scale    = max(0.85, radius / 44.0),
				angle    = rng_range(&g.rng_state, -14, 14),
				timer    = 0,
				duration = 0.46,
				variant  = variant,
			}
			return
		}
	}
}

spawn_vfx_burst :: proc(
	g: ^Game_State,
	vfx: Vfx_Id,
	pos: Vec2,
	size: f32,
	end_size: f32,
	life: f32,
	flip_x: f32 = 1.0,
	angle: f32 = 0.0,
	vel: Vec2 = {0, 0},
	additive: bool = false,
	tint: rl.Color = rl.WHITE,
) {
	for i in 0 ..< MAX_VFX_BURSTS {
		if !g.vfx_bursts[i].active {
			g.vfx_bursts[i] = Vfx_Burst{
				active   = true,
				vfx      = vfx,
				pos      = pos,
				vel      = vel,
				size     = size,
				end_size = end_size,
				angle    = angle,
				flip_x   = 1.0 if flip_x >= 0 else -1.0,
				life     = life,
				max_life = life,
				additive = additive,
				tint     = tint,
			}
			return
		}
	}
}

spawn_float_text :: proc(g: ^Game_State, pos: Vec2, msg: string, color: rl.Color, scale: f32 = 1.0) {
	for i in 0 ..< MAX_FLOAT_TEXT {
		if !g.float_texts[i].active {
			ft := &g.float_texts[i]
			ft.active = true
			ft.pos = pos
			ft.vel = {0, -52}
			ft.color = color
			ft.scale = scale
			ft.life = 1.15
			ft.max_life = 1.15
			n := min(len(msg), len(ft.text) - 1)
			for k in 0 ..< n {
				ft.text[k] = msg[k]
			}
			ft.text[n] = 0
			ft.text_len = u8(n)
			return
		}
	}
}

spawn_death_anim :: proc(g: ^Game_State, pos: Vec2, facing: f32, kind: Death_Kind, scale: f32 = 1.0, is_bro: bool = false) {
	dur: f32 = 0.50
	switch kind {
	case .Standard: dur = 0.52
	case .Blast:    dur = 0.44
	case .Blade:    dur = 0.48
	case .Fire:     dur = 0.85
	}
	for i in 0 ..< MAX_DEATH_ANIMS {
		if !g.death_anims[i].active {
			g.death_anims[i] = Death_Anim{
				active   = true,
				kind     = kind,
				pos      = pos,
				facing   = 1.0 if facing >= 0 else -1.0,
				scale    = scale,
				timer    = 0,
				duration = dur,
				is_bro   = is_bro,
			}
			return
		}
	}
}

@(private="file")
alloc_gib_slot :: proc(g: ^Game_State) -> ^Gib {
	// First prefer an inactive slot; otherwise ring-buffer overwrite oldest settled remains
	for i in 0 ..< MAX_GIBS {
		if !g.gibs[i].active {
			return &g.gibs[i]
		}
	}
	idx := g.gib_next_slot % MAX_GIBS
	g.gib_next_slot = (g.gib_next_slot + 1) % MAX_GIBS
	return &g.gibs[idx]
}

spawn_blood_gibs :: proc(g: ^Game_State, pos, base_vel: Vec2, outfit_col: rl.Color, is_bro: bool, death_kind: Death_Kind = .Standard) {
	// Streamer-Safe mode: crisp arcade impact sparks & comic smoke puffs instead of blood/gibs!
	if g.save.gore_level == .Off_Streamer_Safe {
		for _ in 0 ..< 10 {
			ang := rng_range(&g.rng_state, 0, math.TAU)
			spd := rng_range(&g.rng_state, 80, 260)
			spawn_particle(g, .Spark, pos, base_vel * 0.35 + {math.cos(ang) * spd, math.sin(ang) * spd - 70},
				rng_range(&g.rng_state, 3.5, 6.5), {255, 236, 120, 255}, rng_range(&g.rng_state, 0.25, 0.55))
		}
		for _ in 0 ..< 6 {
			ang := rng_range(&g.rng_state, 0, math.TAU)
			spd := rng_range(&g.rng_state, 20, 95)
			spawn_particle(g, .Smoke, pos, {math.cos(ang) * spd, math.sin(ang) * spd - 65},
				rng_range(&g.rng_state, 10, 18), {210, 218, 228, 195}, rng_range(&g.rng_state, 0.35, 0.65))
		}
		return
	}

	// 1. Juicy 80s arterial blood / ember spray (scaled by Gore & Gibs option)
	spray_cnt := 26 if death_kind == .Blast else (18 if death_kind == .Fire else 22)
	if g.save.gore_level == .Classic {
		spray_cnt = max(6, spray_cnt / 2)
	}
	for _ in 0 ..< spray_cnt {
		ang := rng_range(&g.rng_state, 0, math.TAU)
		spd := rng_range(&g.rng_state, 70, 360 if death_kind == .Blast else 300)
		if death_kind == .Fire {
			spawn_particle(g, .Fire, pos, base_vel * 0.3 + {math.cos(ang) * spd * 0.6, math.sin(ang) * spd * 0.6 - 110},
				rng_range(&g.rng_state, 5, 11), {255, u8(rng_int(&g.rng_state, 95, 200)), 25, 255}, rng_range(&g.rng_state, 0.35, 0.75))
		} else {
			spawn_particle(g, .Blood, pos, base_vel * 0.5 + {math.cos(ang) * spd, math.sin(ang) * spd - 95},
				rng_range(&g.rng_state, 3, 6.5), {u8(rng_int(&g.rng_state, 155, 225)), 14, 22, 255}, rng_range(&g.rng_state, 0.45, 0.95))
		}
	}

	// 2. Spawn persistent 2K Hi-Bit gore gibs (stay on the battlefield until mission end!)
	if death_kind == .Fire {
		for k in 0 ..< 3 {
			gb := alloc_gib_slot(g)
			gb^ = Gib{
				active  = true,
				kind    = .Charred_Skull if k == 0 else .Ribcage,
				pos     = pos + {rng_range(&g.rng_state, -8, 8), rng_range(&g.rng_state, -8, 4)},
				vel     = base_vel * 0.45 + {rng_range(&g.rng_state, -130, 130), rng_range(&g.rng_state, -210, -70)},
				size    = {18, 18} if k == 0 else {16, 16},
				angle   = rng_range(&g.rng_state, -0.5, 0.5),
				ang_vel = rng_range(&g.rng_state, -10, 10),
				color   = {145, 135, 130, 255},
				life    = 9999.0,
				is_head = (k == 0),
				settled = false,
				flip_x  = 1.0 if rng_f32(&g.rng_state) > 0.5 else -1.0,
			}
		}
		return
	}

	// Pick rich gore anatomy pieces (helmet/skull, ribcage, boot, arm, juicy flesh chunks)
	piece_kinds: [7]Gib_Kind
	piece_count := 6
	if death_kind == .Blast {
		piece_kinds = {.Helmet, .Skull, .Ribcage, .Boot, .Arm, .Flesh, .Flesh}
		piece_count = 7
	} else if death_kind == .Blade {
		piece_kinds = {.Skull, .Ribcage, .Arm, .Boot, .Flesh, .Flesh, .Helmet}
		piece_count = 6
	} else {
		piece_kinds = {.Helmet if !is_bro else .Skull, .Ribcage, .Boot, .Arm, .Flesh, .Flesh, .Skull}
		piece_count = 6
	}
	if g.save.gore_level == .Classic {
		piece_count = max(2, piece_count / 2)
	}

	vel_boost: f32 = 1.45 if death_kind == .Blast else (1.15 if death_kind == .Blade else 1.0)
	for k in 0 ..< piece_count {
		gk := piece_kinds[k]
		sz: f32 = 18.0
		switch gk {
		case .Helmet:        sz = 18.0
		case .Skull:         sz = 16.0
		case .Ribcage:       sz = 22.0
		case .Boot:          sz = 19.0
		case .Arm:           sz = 18.0
		case .Flesh:         sz = rng_range(&g.rng_state, 13.0, 17.0)
		case .Charred_Skull: sz = 18.0
		case .Blood_Puddle:  sz = 30.0
		}
		gb := alloc_gib_slot(g)
		gb^ = Gib{
			active  = true,
			kind    = gk,
			pos     = pos + {rng_range(&g.rng_state, -8, 8), rng_range(&g.rng_state, -10, 6)},
			vel     = base_vel * 0.60 + {rng_range(&g.rng_state, -200, 200) * vel_boost, rng_range(&g.rng_state, -310, -90) * vel_boost},
			size    = {sz, sz},
			angle   = rng_range(&g.rng_state, 0, math.TAU),
			ang_vel = rng_range(&g.rng_state, -14, 14),
			color   = outfit_col,
			life    = 9999.0,
			is_head = (gk == .Skull || gk == .Helmet),
			settled = false,
			flip_x  = 1.0 if rng_f32(&g.rng_state) > 0.5 else -1.0,
		}
	}

	// Ground blood puddle right beneath the fallen victim!
	puddle := alloc_gib_slot(g)
	puddle^ = Gib{
		active  = true,
		kind    = .Blood_Puddle,
		pos     = pos + {rng_range(&g.rng_state, -6, 6), 4},
		vel     = {0, 80},
		size    = {rng_range(&g.rng_state, 32, 46), rng_range(&g.rng_state, 16, 22)},
		angle   = 0,
		ang_vel = 0,
		color   = rl.WHITE,
		life    = 9999.0,
		settled = false,
		flip_x  = 1.0 if rng_f32(&g.rng_state) > 0.5 else -1.0,
	}
}

particles_update :: proc(g: ^Game_State, dt: f32) {
	// Particles
	for i in 0 ..< MAX_PARTICLES {
		p := &g.particles[i]
		if !p.active { continue }
		p.life -= dt
		if p.life <= 0 {
			p.active = false
			continue
		}
		p.vel.y += p.gravity * dt
		p.pos += p.vel * dt
		p.angle += p.ang_vel * dt

		if p.kind == .Blood || p.kind == .Shell_Casing || p.kind == .Debris {
			tx, ty := world_to_tile(p.pos)
			if world_is_solid(&g.world, tx, ty) {
				if p.kind == .Blood {
					// Paint permanent blood onto hit tile!
					t := &g.world.tiles[ty][tx]
					t.blood_amt = min(1.0, t.blood_amt + 0.35)
					t.blood_mask |= 1
					p.active = false
				} else {
					p.vel.y = -p.vel.y * 0.45
					p.vel.x *= 0.6
					p.pos.y -= 3
				}
			}
		}
	}

	// Persistent 2K Hi-Bit gibs (bounce, smear blood, settle on floor, fall if cratered!)
	for i in 0 ..< MAX_GIBS {
		gb := &g.gibs[i]
		if !gb.active { continue }

		if gb.settled {
			// Re-wake if floor beneath the remains was blown away!
			btx, bty := world_to_tile(gb.pos + {0, 6})
			if !world_is_solid(&g.world, btx, bty) && !world_is_bridge(&g.world, btx, bty) {
				gb.settled = false
				gb.vel = {rng_range(&g.rng_state, -25, 25), 20}
			}
			continue
		}

		gb.vel.y = min(gb.vel.y + GRAVITY * 0.92 * dt, MAX_FALL_SPEED)
		prev := gb.pos
		gb.pos += gb.vel * dt
		if gb.kind != .Blood_Puddle {
			gb.angle += gb.ang_vel * dt
		}

		if gb.pos.y > f32(g.world.h - 1) * TILE_SIZE {
			gb.active = false
			continue
		}

		if gb.kind != .Blood_Puddle && gb.kind != .Charred_Skull && math.hypot(gb.vel.x, gb.vel.y) > 135 && rng_f32(&g.rng_state) < 0.28 {
			spawn_particle(g, .Blood, gb.pos, {0, 0}, 3, {185, 18, 22, 220}, 0.24)
		}

		tx, ty := world_to_tile(gb.pos + {0, 4})
		hit_solid := world_is_solid(&g.world, tx, ty) || (gb.vel.y > 0 && world_is_bridge(&g.world, tx, ty))
		if hit_solid {
			ptx, pty := world_to_tile(prev + {0, 4})
			if pty != ty {
				if gb.kind == .Blood_Puddle {
					gb.pos.y = f32(ty) * TILE_SIZE - 1.0
					gb.vel = {0, 0}
					gb.settled = true
				} else {
					gb.vel.y = -gb.vel.y * 0.36
					gb.vel.x *= 0.65
					gb.ang_vel *= 0.55
					gb.pos.y = f32(ty) * TILE_SIZE - 4.0
					if math.abs(gb.vel.y) < 38 && math.abs(gb.vel.x) < 28 {
						gb.vel = {0, 0}
						gb.ang_vel = 0
						gb.settled = true
					}
				}
			} else if ptx != tx {
				gb.vel.x = -gb.vel.x * 0.45
				gb.pos.x = prev.x
			}
			if gb.kind != .Charred_Skull && world_in_bounds(&g.world, tx, ty) {
				t := &g.world.tiles[ty][tx]
				t.blood_amt = min(1.0, t.blood_amt + 0.28)
				t.blood_mask |= 1
			}
		}
	}

	// Dynamic lights
	for i in 0 ..< MAX_LIGHTS {
		l := &g.lights[i]
		if !l.active { continue }
		l.life -= dt
		if l.life <= 0 { l.active = false }
	}

	// Hi-Bit Multi-Frame Pixel Explosions
	for i in 0 ..< MAX_EXPLOSIONS {
		ex := &g.explosions[i]
		if !ex.active { continue }
		ex.timer += dt
		if ex.timer >= ex.duration { ex.active = false }
	}

	// 2K Hi-Bit Multi-Frame Gore Death Animations
	for i in 0 ..< MAX_DEATH_ANIMS {
		da := &g.death_anims[i]
		if !da.active { continue }
		da.timer += dt
		if da.timer >= da.duration { da.active = false }
	}

	// 2K Hi-Bit VFX Atlas Bursts
	for i in 0 ..< MAX_VFX_BURSTS {
		vb := &g.vfx_bursts[i]
		if !vb.active { continue }
		vb.life -= dt
		if vb.life <= 0 {
			vb.active = false
			continue
		}
		vb.pos += vb.vel * dt
	}

	// Floating texts
	for i in 0 ..< MAX_FLOAT_TEXT {
		ft := &g.float_texts[i]
		if !ft.active { continue }
		ft.life -= dt
		if ft.life <= 0 {
			ft.active = false
			continue
		}
		ft.pos += ft.vel * dt
		ft.vel.y *= 0.95
	}
}
