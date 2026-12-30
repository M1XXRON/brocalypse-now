package main

import "core:math"
import rl "vendor:raylib"

// ============================================================================
// Projectiles — Bullets, Rockets, Homing Barrage, Sticky Dynamite,
// Bomb Turkey Decoy, Molotov Napalm, Piercing Sniper & Orbital Airstrike!
// ============================================================================

spawn_projectile :: proc(g: ^Game_State, kind: Proj_Kind, owner: i8, pos, vel: Vec2, damage, life: f32) -> ^Projectile {
	for i in 0 ..< MAX_PROJS {
		if !g.projs[i].active {
			pr := &g.projs[i]
			pr^ = Projectile{
				active       = true,
				kind         = kind,
				owner_player = owner,
				pos          = pos,
				prev_pos     = pos,
				vel          = vel,
				damage       = damage,
				life         = life,
				max_life     = life,
				stuck_enemy  = -1,
				stuck_player = -1,
				angle        = math.atan2(vel.y, vel.x),
			}
			switch kind {
			case .Bullet, .Heavy_Bullet, .Enemy_Bullet, .Enemy_Laser: pr.radius = 3.5
			case .Shotgun_Pellet:                       pr.radius = 3.0
			case .Sniper_Round, .Enemy_Railgun:         pr.radius = 4.5
			case .Cryo_Bolt, .Enemy_Flame:              pr.radius = 6.0
			case .Enemy_Plasma:                         pr.radius = 7.0
			case .Rocket, .Homing_Rocket, .Boss_Missile, .Enemy_Shell: pr.radius = 6.0
			case .Grenade, .Sticky_Dynamite, .Molotov, .Airstrike_Flare: pr.radius = 6.0
			case .Turkey_Bomb:                          pr.radius = 10.0
			case .Throwing_Knife:                       pr.radius = 5.0
			case .Airstrike_Bomb:                       pr.radius = 9.0
			}
			return pr
		}
	}
	return nil
}

projectiles_update :: proc(g: ^Game_State, dt: f32) {
	for i in 0 ..< MAX_PROJS {
		pr := &g.projs[i]
		if !pr.active { continue }

		pr.prev_pos = pr.pos
		pr.life -= dt

		// Sticky dynamite stuck to an enemy or a co-op buddy!
		if pr.stuck {
			if pr.stuck_enemy >= 0 {
				e := &g.enemies[pr.stuck_enemy]
				if e.active {
					pr.pos = e.pos + pr.stuck_offset
				} else {
					pr.stuck = false
					pr.stuck_enemy = -1
				}
			} else if pr.stuck_player >= 0 {
				pl := &g.players[pr.stuck_player]
				if pl.active && pl.alive {
					pr.pos = pl.pos + pr.stuck_offset
				} else {
					pr.stuck = false
					pr.stuck_player = -1
				}
			}
			if rng_f32(&g.rng_state) < 0.35 {
				spawn_particle(g, .Spark, pr.pos + {0, -6}, {rng_range(&g.rng_state, -40, 40), -70}, 3, {255, 210, 70, 255}, 0.14)
			}
			if pr.life <= 0 {
				pr.active = false
				create_explosion(g, pr.pos, 96, pr.damage, pr.owner_player, true)
			}
			continue
		}

		// Kind-specific flight physics
		switch pr.kind {
		case .Grenade, .Molotov, .Airstrike_Flare:
			pr.vel.y += GRAVITY * 0.85 * dt
			pr.angle += 9.0 * dt
			if pr.kind == .Airstrike_Flare {
				spawn_particle(g, .Smoke, pr.pos, {rng_range(&g.rng_state, -20, 20), -95}, 9, {235, 50, 50, 200}, 0.5)
			}

		case .Sticky_Dynamite:
			pr.vel.y += GRAVITY * 0.82 * dt
			pr.angle += 10.0 * dt

		case .Turkey_Bomb:
			// Hops along the ground clucking & LURING enemies toward itself!
			pr.vel.y += GRAVITY * 0.9 * dt
			// Lure nearby enemies!
			for ei in 0 ..< MAX_ENEMIES {
				e := &g.enemies[ei]
				if !e.active || e.kind == .Turret { continue }
				d := math.hypot(e.pos.x - pr.pos.x, e.pos.y - pr.pos.y)
				if d < 260 {
					e.ai = .Suspicious
					e.alert_pos = pr.pos
					e.ai_timer = 2.0
				}
			}

		case .Homing_Rocket:
			// Seek nearest living enemy or boss!
			target_pos: Vec2
			found := false
			best_d: f32 = 580.0
			for ei in 0 ..< MAX_ENEMIES {
				e := &g.enemies[ei]
				if !e.active { continue }
				d := math.hypot(e.pos.x - pr.pos.x, e.pos.y - pr.pos.y)
				if d < best_d {
					best_d = d
					target_pos = e.pos
					found = true
				}
			}
			if !found && g.boss.active && !g.boss.defeated {
				target_pos = g.boss.pos
				found = true
			}
			if found {
				desired := target_pos - pr.pos
				dl := math.hypot(desired.x, desired.y)
				if dl > 1 {
					desired = desired * (520.0 / dl)
					pr.vel += (desired - pr.vel) * min(1.0, dt * 6.2)
				}
			}
			pr.angle = math.atan2(pr.vel.y, pr.vel.x)
			spawn_particle(g, .Smoke, pr.pos, -pr.vel * 0.1, 6, {210, 210, 220, 180}, 0.28)
			spawn_particle(g, .Fire, pr.pos, {0, 0}, 5, {255, 180, 50, 255}, 0.10)

		case .Rocket, .Boss_Missile, .Enemy_Shell:
			pr.angle = math.atan2(pr.vel.y, pr.vel.x)
			spawn_particle(g, .Smoke, pr.pos, -pr.vel * 0.08, 7, {180, 180, 190, 175}, 0.3)
			spawn_particle(g, .Fire, pr.pos, {0, 0}, 6, {255, 145, 35, 255}, 0.12)

		case .Airstrike_Bomb:
			pr.vel.y += GRAVITY * 0.7 * dt
			pr.angle = math.atan2(pr.vel.y, pr.vel.x)
			spawn_particle(g, .Smoke, pr.pos, {0, -50}, 8, {90, 90, 95, 170}, 0.3)

		case .Throwing_Knife:
			pr.vel.y += GRAVITY * 0.25 * dt
			pr.angle += 16.0 * dt

		case .Bullet, .Heavy_Bullet, .Shotgun_Pellet, .Sniper_Round, .Enemy_Bullet, .Enemy_Laser, .Enemy_Railgun:
			pr.angle = math.atan2(pr.vel.y, pr.vel.x)

		case .Cryo_Bolt:
			pr.angle = math.atan2(pr.vel.y, pr.vel.x)
			if rng_f32(&g.rng_state) < 0.55 {
				spawn_particle(g, .Spark, pr.pos, -pr.vel * 0.1 + {rng_range(&g.rng_state, -24, 24), rng_range(&g.rng_state, -24, 24)}, 4.0, {135, 235, 255, 220}, 0.22)
			}

		case .Enemy_Flame:
			pr.angle = math.atan2(pr.vel.y, pr.vel.x)
			pr.vel *= (1.0 - min(0.5, dt * 1.4))
			spawn_particle(g, .Fire, pr.pos, {rng_range(&g.rng_state, -30, 30), -45}, rng_range(&g.rng_state, 6, 12), {255, 130, 28, 225}, 0.24)
			ftx, fty := world_to_tile(pr.pos + {0, 10})
			if rng_f32(&g.rng_state) < 0.18 {
				world_ignite_tile(g, ftx, fty, 5.5)
			}

		case .Enemy_Plasma:
			pr.angle = math.atan2(pr.vel.y, pr.vel.x)
			if rng_f32(&g.rng_state) < 0.65 {
				spawn_particle(g, .Spark, pr.pos, {rng_range(&g.rng_state, -35, 35), rng_range(&g.rng_state, -35, 35)}, 4.5, {105, 255, 90, 230}, 0.18)
			}
		}

		// Sub-stepped movement so fast sniper/railgun rounds never tunnel through enemies/walls
		steps := 3 if (pr.kind == .Sniper_Round || pr.kind == .Enemy_Railgun || pr.kind == .Bullet || pr.kind == .Shotgun_Pellet || pr.kind == .Enemy_Laser) else 1
		step_dt := dt / f32(steps)
		destroyed := false

		for _ in 0 ..< steps {
			pr.pos += pr.vel * step_dt
			if projectile_check_hits(g, pr) {
				destroyed = true
				break
			}
		}
		if destroyed { continue }

		// Fuse expiration
		if pr.life <= 0 {
			pr.active = false
			switch pr.kind {
			case .Grenade, .Sticky_Dynamite:
				create_explosion(g, pr.pos, 96, pr.damage, pr.owner_player, true)
			case .Turkey_Bomb:
				for _ in 0 ..< 16 {
					spawn_particle(g, .Feather, pr.pos, {rng_range(&g.rng_state, -240, 240), rng_range(&g.rng_state, -280, -40)},
						7, {220, 155, 70, 255}, 1.0)
				}
				create_explosion(g, pr.pos, 128, pr.damage, pr.owner_player, true)
			case .Molotov:
				molotov_shatter(g, pr)
			case .Airstrike_Flare:
				call_orbital_airstrike(g, pr.pos, pr.owner_player)
			case .Rocket, .Homing_Rocket, .Boss_Missile, .Enemy_Shell, .Airstrike_Bomb:
				create_explosion(g, pr.pos, 90, pr.damage, pr.owner_player, true)
			case .Bullet, .Heavy_Bullet, .Shotgun_Pellet, .Sniper_Round, .Throwing_Knife, .Enemy_Bullet, .Cryo_Bolt, .Enemy_Flame, .Enemy_Laser, .Enemy_Plasma, .Enemy_Railgun:
			}
		}
	}
}

projectile_check_hits :: proc(g: ^Game_State, pr: ^Projectile) -> bool {
	// 1. Tile collision
	tx, ty := world_to_tile(pr.pos)
	if world_is_solid(&g.world, tx, ty) || (pr.kind == .Turkey_Bomb && pr.vel.y > 0 && world_is_bridge(&g.world, tx, ty)) {
		switch pr.kind {
		case .Grenade, .Turkey_Bomb, .Airstrike_Flare:
			// Bounce off tiles!
			ptx, pty := world_to_tile(pr.prev_pos)
			if ptx != tx { pr.vel.x = -pr.vel.x * 0.55 }
			if pty != ty { pr.vel.y = -pr.vel.y * 0.52 }
			if pr.kind == .Turkey_Bomb && pty != ty && math.abs(pr.vel.y) < 90 {
				pr.vel.y = -135 // little turkey hop!
				pr.vel.x *= 0.82
			}
			pr.pos = pr.prev_pos
			pr.bounces += 1
			if pr.kind == .Turkey_Bomb && pr.bounces == 1 {
				audio_play_at(g, pr.pos, .Turkey_Gobble, 1.06, 0.85)
			} else if pr.bounces <= 2 {
				audio_play_at(g, pr.pos, .Grenade_Bounce, 0.95, 0.85)
			}
			return false

		case .Sticky_Dynamite:
			pr.stuck = true
			pr.vel = {0, 0}
			pr.pos = pr.prev_pos
			return false

		case .Molotov:
			pr.active = false
			molotov_shatter(g, pr)
			return true

		case .Rocket, .Homing_Rocket, .Boss_Missile, .Enemy_Shell:
			pr.active = false
			rad: f32 = 104 if pr.kind == .Rocket else 82
			create_explosion(g, pr.pos, rad, pr.damage, pr.owner_player, true)
			return true

		case .Airstrike_Bomb:
			pr.active = false
			create_explosion(g, pr.pos, 118, pr.damage, pr.owner_player, true)
			return true

		case .Sniper_Round, .Enemy_Railgun:
			// Pierces thin destructible walls!
			broke := world_damage_tile(g, tx, ty, 38 if pr.kind == .Enemy_Railgun else 34, pr.owner_player, false)
			scol := rl.Color{245, 70, 255, 255} if pr.kind == .Enemy_Railgun else rl.Color{130, 235, 255, 255}
			spawn_particle(g, .Spark, pr.pos, -pr.vel * 0.08, 4.5, scol, 0.22)
			if broke && pr.pierce > 0 {
				pr.pierce -= 1
				return false
			}
			pr.active = false
			return true

		case .Cryo_Bolt:
			world_damage_tile(g, tx, ty, pr.damage * 0.55, pr.owner_player, false)
			for _ in 0 ..< 6 {
				spawn_particle(g, .Spark, pr.pos, {rng_range(&g.rng_state, -130, 130), rng_range(&g.rng_state, -130, 40)}, 4.5, {145, 235, 255, 255}, 0.26)
			}
			// Splash chill onto nearby players!
			for slot in 0 ..< MAX_PLAYERS {
				pl := &g.players[slot]
				if pl.active && pl.alive && math.hypot(pl.pos.x - pr.pos.x, pl.pos.y - pr.pos.y) < 42 {
					pl.cryo_slow_timer = max(pl.cryo_slow_timer, 2.2)
					spawn_float_text(g, pl.pos + {0, -30}, "CHILLED!", {130, 232, 255, 255}, 0.9)
				}
			}
			pr.active = false
			return true

		case .Enemy_Flame:
			world_ignite_tile(g, tx, ty, 6.0)
			world_damage_tile(g, tx, ty, 8.0, pr.owner_player, false)
			pr.active = false
			return true

		case .Enemy_Plasma:
			// Heavy plasma orb blasts cover tiles!
			world_damage_tile(g, tx, ty, 45.0, pr.owner_player, false)
			spawn_light(g, pr.pos, 72, {100, 255, 110, 255}, 0.12)
			for _ in 0 ..< 6 {
				spawn_particle(g, .Spark, pr.pos, {rng_range(&g.rng_state, -140, 140), rng_range(&g.rng_state, -140, 60)}, 4.5, {115, 255, 95, 255}, 0.24)
			}
			pr.active = false
			return true

		case .Bullet, .Heavy_Bullet, .Shotgun_Pellet, .Throwing_Knife, .Enemy_Bullet, .Enemy_Laser:
			world_damage_tile(g, tx, ty, pr.damage * 0.65, pr.owner_player, false)
			for _ in 0 ..< 3 {
				spawn_particle(g, .Spark, pr.pos, {-pr.vel.x * 0.15 + rng_range(&g.rng_state, -80, 80), rng_range(&g.rng_state, -120, 40)},
					3, {255, 230, 120, 255}, 0.18)
			}
			pr.active = false
			return true
		}
	}

	// 2. Prop hits (Barrels, Propane, Cages, Crates, Boulders!)
	if pr.kind != .Airstrike_Flare && pr.kind != .Turkey_Bomb {
		for i in 0 ..< MAX_PROPS {
			p := &g.props[i]
			if !p.active || p.kind == .Checkpoint { continue }
			if math.abs(pr.pos.x - p.pos.x) < p.w * 0.55 + pr.radius &&
				math.abs(pr.pos.y - p.pos.y) < p.h * 0.55 + pr.radius {
				if pr.kind == .Sticky_Dynamite {
					pr.stuck = true
					pr.vel = {0, 0}
					return false
				}
				if pr.kind == .Rocket || pr.kind == .Homing_Rocket || pr.kind == .Airstrike_Bomb || pr.kind == .Boss_Missile {
					pr.active = false
					create_explosion(g, pr.pos, 96, pr.damage, pr.owner_player, true)
					return true
				}
				if pr.kind == .Molotov {
					pr.active = false
					molotov_shatter(g, pr)
					return true
				}
				prop_damage(g, p, pr.damage, pr.owner_player)
				if pr.pierce > 0 {
					pr.pierce -= 1
					return false
				}
				pr.active = false
				return true
			}
		}

		// 2b. Pierce-through clutter shredding (bullets splinter signs, furniture, lamps, banners & flora without blocking combat shots!)
		if pr.kind == .Bullet || pr.kind == .Heavy_Bullet || pr.kind == .Shotgun_Pellet || pr.kind == .Sniper_Round || pr.kind == .Throwing_Knife || pr.kind == .Enemy_Bullet {
			for di in 0 ..< MAX_DECORS {
				d := &g.decors[di]
				if !d.active || !d.destructible || d.layer == .Front || decor_is_backwall(d.kind) { continue }
				if d.layer == .Back && !decor_is_building(d.kind) { continue }
				c := decor_center(d)
				hw := min(d.w * 0.36, 36.0)
				hh := min(d.h * 0.38, 36.0)
				if math.abs(pr.pos.x - c.x) < hw && math.abs(pr.pos.y - c.y) < hh {
					decor_damage(g, d, pr.damage * 0.55, pr.vel.x * 0.25, false)
					break
				}
			}
			// Critters (chickens & pigs)
			for ci in 0 ..< MAX_CRITTERS {
				c := &g.critters[ci]
				if !c.active { continue }
				if math.abs(pr.pos.x - c.pos.x) < 14 + pr.radius && math.abs(pr.pos.y - (c.pos.y - 10)) < 12 + pr.radius {
					critter_damage(g, c, pr.damage, {pr.vel.x * 0.25, -120})
					pr.active = false
					return true
				}
			}
		}
	}

	// 3. Enemy hits (player projectiles or deflected projectiles)
	if pr.owner_player >= 0 {
		for ei in 0 ..< MAX_ENEMIES {
			e := &g.enemies[ei]
			if !e.active { continue }
			if math.abs(pr.pos.x - e.pos.x) < e.w * 0.5 + pr.radius &&
				math.abs(pr.pos.y - e.pos.y) < e.h * 0.5 + pr.radius {
				if pr.kind == .Sticky_Dynamite {
					pr.stuck = true
					pr.stuck_enemy = i32(ei)
					pr.stuck_offset = pr.pos - e.pos
					enemy_alert(g, e, pr.pos)
					return false
				}
				if pr.kind == .Rocket || pr.kind == .Homing_Rocket || pr.kind == .Airstrike_Bomb {
					pr.active = false
					create_explosion(g, pr.pos, 102, pr.damage, pr.owner_player, true)
					return true
				}
				if pr.kind == .Molotov {
					pr.active = false
					molotov_shatter(g, pr)
					return true
				}
				if pr.kind == .Grenade || pr.kind == .Turkey_Bomb || pr.kind == .Airstrike_Flare {
					continue
				}
				enemy_damage(g, e, pr.damage, pr.owner_player, pr.vel * 0.25 + {0, -80})
				if pr.pierce > 0 {
					pr.pierce -= 1
					return false
				}
				pr.active = false
				return true
			}
		}

		// Boss hit check!
		if g.boss.active && !g.boss.defeated && pr.kind != .Grenade && pr.kind != .Turkey_Bomb && pr.kind != .Airstrike_Flare {
			if boss_hit_projectile(g, pr) {
				if pr.kind == .Rocket || pr.kind == .Homing_Rocket || pr.kind == .Airstrike_Bomb {
					create_explosion(g, pr.pos, 86, pr.damage * 0.5, pr.owner_player, false)
				}
				pr.active = false
				return true
			}
		}

		// Mission Core Objective hit check!
		if g.world.has_core_obj && !g.world.core_dead {
			if math.hypot(pr.pos.x - g.world.objective_x, pr.pos.y - g.world.objective_y) < 32 + pr.radius {
				if pr.kind == .Rocket || pr.kind == .Homing_Rocket {
					create_explosion(g, pr.pos, 88, pr.damage, pr.owner_player, true)
				} else {
					damage_mission_core(g, pr.damage)
				}
				pr.active = false
				return true
			}
		}
	}

	// 4. Player hits (Enemy projectiles AND FULL FRIENDLY FIRE from Co-op teammates!)
	for slot in 0 ..< MAX_PLAYERS {
		pl := &g.players[slot]
		if !pl.active || !pl.alive || pl.invuln_timer > 0 { continue }

		is_enemy_shot := (pr.owner_player == -1)
		is_friendly_fire := (g.mode == .Coop_Mission && pr.owner_player >= 0 && u8(pr.owner_player) != pl.slot && pr.life < pr.max_life - 0.04)
		if !is_enemy_shot && !is_friendly_fire { continue }

		if math.abs(pr.pos.x - pl.pos.x) < pl.w * 0.5 + pr.radius &&
			math.abs(pr.pos.y - pl.pos.y) < pl.h * 0.5 + pr.radius {
			if pr.kind == .Sticky_Dynamite {
				// Sticks right onto your buddy!!
				pr.stuck = true
				pr.stuck_player = i8(slot)
				pr.stuck_offset = pr.pos - pl.pos
				spawn_float_text(g, pl.pos + {0, -32}, "STUCK ON YOU!!", {255, 80, 70, 255}, 1.2)
				return false
			}
			if pr.kind == .Grenade || pr.kind == .Turkey_Bomb || pr.kind == .Airstrike_Flare {
				continue
			}
			if pr.kind == .Rocket || pr.kind == .Homing_Rocket || pr.kind == .Boss_Missile || pr.kind == .Enemy_Shell || pr.kind == .Airstrike_Bomb {
				pr.active = false
				create_explosion(g, pr.pos, 88, pr.damage, pr.owner_player, true)
				return true
			}
			if pr.kind == .Molotov {
				pr.active = false
				molotov_shatter(g, pr)
				return true
			}
			if pr.kind == .Cryo_Bolt {
				// Direct cryo hit chills heavily (first hit chills + knocks back; already-chilled hit shatters Bro!)
				if pl.cryo_slow_timer > 0.25 {
					player_kill(g, pl, pr.owner_player, "FROZEN SOLID!", .Standard)
				} else {
					pl.cryo_slow_timer = 2.8
					pl.vel.x += pr.vel.x * 0.28
					pl.vel.y = min(pl.vel.y, -110)
					achievement_unlock(g, .Cryo_Shattered)
					spawn_float_text(g, pl.pos + {0, -32}, "FROSTBITTEN!", {120, 230, 255, 255}, 1.1)
					audio_play_at(g, pl.pos, .Hit_Flesh, 1.35, 0.75)
				}
				pr.active = false
				return true
			}
			if pr.kind == .Enemy_Flame {
				pl.on_fire_timer = max(pl.on_fire_timer, 1.35)
				spawn_float_text(g, pl.pos + {0, -30}, "ROASTED!", {255, 130, 35, 255}, 1.0)
				pr.active = false
				return true
			}
			reason := "SHOT DOWN!" if is_enemy_shot else "FRIENDLY FIRE!"
			if is_enemy_shot {
				switch pr.kind {
				case .Enemy_Laser:   reason = "LASERED BY CLONE!"
				case .Enemy_Plasma:  reason = "PLASMA VAPORIZED!"
				case .Enemy_Railgun: reason = "RAILGUNNED!"
				case .Bullet, .Heavy_Bullet, .Shotgun_Pellet, .Sniper_Round, .Rocket, .Homing_Rocket, .Grenade, .Sticky_Dynamite, .Turkey_Bomb, .Molotov, .Throwing_Knife, .Airstrike_Flare, .Airstrike_Bomb, .Enemy_Bullet, .Enemy_Shell, .Boss_Missile, .Cryo_Bolt, .Enemy_Flame:
				}
			}
			player_kill(g, pl, pr.owner_player, reason)
			pr.active = false
			return true
		}
	}

	return false
}

molotov_shatter :: proc(g: ^Game_State, pr: ^Projectile) {
	audio_play_at(g, pr.pos, .Molotov_Smash, 1.0, 1.0)
	spawn_vfx_burst(g, .Molotov_Splash, pr.pos, 48, 84, 0.34, 1.0, 0, {0, -18}, true)
	spawn_vfx_burst(g, .Napalm_Pillar, pr.pos + {0, -14}, 54, 92, 0.45, 1.0, 0, {0, -24}, true)
	spawn_light(g, pr.pos, 140, {255, 140, 35, 255}, 0.35)
	for _ in 0 ..< 24 {
		spawn_particle(g, .Fire, pr.pos, {rng_range(&g.rng_state, -190, 190), rng_range(&g.rng_state, -220, -20)},
			rng_range(&g.rng_state, 9, 18), {255, 130, 25, 255}, rng_range(&g.rng_state, 0.35, 0.85))
	}
	tx, ty := world_to_tile(pr.pos)
	for dy in -2 ..= 2 {
		for dx in -3 ..= 3 {
			world_ignite_tile(g, tx + i32(dx), ty + i32(dy), 7.0)
		}
	}
	for ei in 0 ..< MAX_ENEMIES {
		e := &g.enemies[ei]
		if e.active && math.hypot(e.pos.x - pr.pos.x, e.pos.y - pr.pos.y) < 86 {
			enemy_ignite(g, e)
			enemy_damage(g, e, 28, pr.owner_player, {0, -90})
		}
	}
	// Friendly fire ignition!
	if g.mode == .Coop_Mission {
		for slot in 0 ..< MAX_PLAYERS {
			pl := &g.players[slot]
			if pl.active && pl.alive && math.hypot(pl.pos.x - pr.pos.x, pl.pos.y - pr.pos.y) < 68 {
				pl.on_fire_timer = 1.6
				spawn_float_text(g, pl.pos + {0, -30}, "ON FIRE!", {255, 130, 35, 255}, 1.1)
			}
		}
	}
}

call_orbital_airstrike :: proc(g: ^Game_State, target: Vec2, owner: i8) {
	audio_play(.Airstrike_Whistle, 1.0)
	audio_play_vo(.Ann_Airstrike, .Announcer)
	for k in -2 ..= 2 {
		spawn_pos := Vec2{target.x + f32(k) * 58.0 - 90.0, target.y - 520.0 - math.abs(f32(k)) * 75.0}
		spawn_projectile(g, .Airstrike_Bomb, owner, spawn_pos, {85, 420}, 135, 2.8)
	}
}
