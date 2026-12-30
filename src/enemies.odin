package main

import "core:math"
import rl "vendor:raylib"

// ============================================================================
// Enemies (6 types + ? / ! / Fire Panic AI), 3 Multi-Phase Bosses,
// and Classic Arcade Exploding Bridge + Evacuation Chopper Loop
// ============================================================================

spawn_enemy :: proc(g: ^Game_State, kind: Enemy_Kind, pos: Vec2) -> ^Enemy {
	for i in 0 ..< MAX_ENEMIES {
		if !g.enemies[i].active {
			e := &g.enemies[i]
			e^ = Enemy{
				active       = true,
				id           = u16(i),
				kind         = kind,
				pos          = pos,
				facing       = -1,
				ai           = .Patrol,
				patrol_min_x = pos.x - 110,
				patrol_max_x = pos.x + 110,
			}
			switch kind {
			case .Mook:     e.w, e.h, e.hp = 18, 28, 24
			case .Heavy:    e.w, e.h, e.hp = 24, 34, 88
			case .Kamikaze: e.w, e.h, e.hp = 18, 28, 20
			case .Sniper:   e.w, e.h, e.hp = 18, 28, 22
			case .Dog:      e.w, e.h, e.hp = 22, 16, 18
			case .Turret:   e.w, e.h, e.hp = 28, 24, 65
			}
			hp_mult: f32 = 1.0
			switch g.save.difficulty {
			case .Recruit:     hp_mult = 0.75
			case .Classic_Bro: hp_mult = 1.0
			case .Hardcore:    hp_mult = 1.35
			}
			e.hp = math.round(e.hp * hp_mult)
			e.max_hp = e.hp
			return e
		}
	}
	return nil
}

enemy_alert :: proc(g: ^Game_State, e: ^Enemy, target: Vec2) {
	if !e.active { return }
	if e.ai != .Alert && e.ai != .Fire_Panic {
		e.ai = .Alert
		e.ai_timer = 4.0
		if e.kind == .Dog {
			audio_play_at(g, e.pos, .Dog_Bark, 1.0, 0.9)
		} else if e.kind == .Turret {
			audio_play_at(g, e.pos, .Turret_Turn, 1.0, 0.85)
		} else {
			audio_play_at(g, e.pos, .Alert, 1.0, 0.8)
			audio_play_enemy_vo(g, e.pos, e.kind, .Alert)
		}
	}
	e.alert_pos = target
}

alert_enemies_in_radius :: proc(g: ^Game_State, pos: Vec2, radius: f32) {
	voiced := false
	for i in 0 ..< MAX_ENEMIES {
		e := &g.enemies[i]
		if !e.active || e.ai == .Alert || e.ai == .Fire_Panic { continue }
		if math.hypot(e.pos.x - pos.x, e.pos.y - pos.y) <= radius {
			was_patrol := (e.ai == .Patrol)
			e.ai = .Suspicious
			e.alert_pos = pos
			e.ai_timer = 3.0
			if was_patrol && !voiced {
				audio_play_enemy_vo(g, e.pos, e.kind, .Suspicious)
				voiced = true
			}
		}
	}
}

enemy_ignite :: proc(g: ^Game_State, e: ^Enemy) {
	if !e.active || e.kind == .Turret { return }
	was_burning := e.on_fire_timer > 0
	e.on_fire_timer = 3.2
	e.ai = .Fire_Panic
	e.facing = 1 if rng_f32(&g.rng_state) > 0.5 else -1
	if !was_burning {
		audio_play_enemy_vo(g, e.pos, e.kind, .Fire_Panic)
	}
}

enemy_damage :: proc(g: ^Game_State, e: ^Enemy, dmg: f32, attacker: i8, knock: Vec2, death_kind: Death_Kind = .Standard) -> bool {
	if !e.active { return false }
	e.hp -= dmg
	e.hit_flash = 0.12
	e.vel += knock * (0.25 if e.kind == .Heavy else 0.7)
	enemy_alert(g, e, e.pos - knock)

	if e.hp <= 0 {
		e.active = false
		g.stats.enemies_killed += 1
		g.save.total_kills += 1
		if attacker >= 0 && int(attacker) < MAX_PLAYERS {
			g.players[attacker].kills += 1
		}

		// Arcade Achievement checks on enemy kill!
		achievement_unlock(g, .First_Blood)
		if g.save.total_kills >= 100 {
			achievement_unlock(g, .Centurion)
		}
		if g.world.biome == .Mountain && (e.kind == .Heavy || e.kind == .Sniper || e.kind == .Turret) {
			achievement_unlock(g, .Cryo_Shattered)
		}
		if g.world.biome == .Refinery && e.kind == .Dog {
			achievement_unlock(g, .Drone_Swatter)
		}

		audio_play_at(g, e.pos, .Hit_Flesh, 1.0, 0.9)
		audio_play_enemy_vo(g, e.pos, e.kind, .Death)
		if e.kind != .Turret {
			spawn_vfx_burst(g, .Blood_Spray, e.pos, 34, 56, 0.24, 1.0 if knock.x >= 0 else -1.0)
		}

		if e.kind == .Kamikaze {
			// Chain-reaction suicide bomber explosion!
			spawn_death_anim(g, e.pos + {0, e.h * 0.5}, e.facing, .Blast, 1.05, false)
			rad: f32 = 108 if g.world.biome == .Citadel else 96
			create_explosion(g, e.pos, rad, 115, attacker, true)
			if g.world.biome == .Refinery {
				// Act 3 Napalm Suicide spills burning napalm over nearby floor!
				tx, ty := world_to_tile(e.pos)
				for dy in -1 ..= 2 {
					for dx in -3 ..= 3 {
						world_ignite_tile(g, tx + i32(dx), ty + i32(dy), 7.5)
					}
				}
			}
		} else if e.kind == .Turret || (e.kind == .Dog && (g.world.biome == .Refinery || g.world.biome == .Citadel)) {
			// Turrets, Act 3 Sawblade Drone & Act 4 Hellhound Mech explode mechanically!
			create_explosion(g, e.pos, 64, 65, attacker, false)
		} else {
			world_splatter_blood(g, e.pos, 42)
			outfit := rl.Color{95, 42, 42, 255}
			if g.world.biome == .Mountain { outfit = {180, 205, 225, 255} }
			if g.world.biome == .Refinery { outfit = {205, 125, 38, 255} }
			if g.world.biome == .Citadel  { outfit = {145, 28, 38, 255} }
			d_scale: f32 = 1.0
			if e.kind == .Heavy { outfit = {65, 68, 76, 255}; d_scale = 1.18 }
			if e.kind == .Dog   { outfit = {110, 75, 48, 255}; d_scale = 0.82 }
			spawn_death_anim(g, e.pos + {0, e.h * 0.5}, e.facing, death_kind, d_scale, false)
			spawn_blood_gibs(g, e.pos, knock, outfit, false, death_kind)
		}
		return true
	} else {
		spawn_particle(g, .Blood, e.pos, knock * 0.4 + {0, -60}, 4, {205, 22, 28, 255}, 0.35)
		audio_play_at(g, e.pos, .Hit_Flesh, 1.15, 0.72)
	}
	return false
}

find_nearest_alive_player :: proc(g: ^Game_State, pos: Vec2, max_dist: f32) -> (player: ^Player, dist: f32) {
	best_d := max_dist
	best_p: ^Player = nil
	for slot in 0 ..< MAX_PLAYERS {
		pl := &g.players[slot]
		if !pl.active || !pl.alive || pl.boarded_chopper { continue }
		d := math.hypot(pl.pos.x - pos.x, pl.pos.y - pos.y)
		if d < best_d {
			best_d = d
			best_p = pl
		}
	}
	return best_p, best_d
}

has_line_of_sight :: proc(g: ^Game_State, a, b: Vec2) -> bool {
	diff := b - a
	d := math.hypot(diff.x, diff.y)
	steps := i32(d / 18.0)
	if steps <= 1 { return true }
	for s in 1 ..< steps {
		p := a + diff * (f32(s) / f32(steps))
		tx, ty := world_to_tile(p)
		if world_is_solid(&g.world, tx, ty) {
			return false
		}
	}
	return true
}

enemies_update :: proc(g: ^Game_State, dt: f32) {
	for i in 0 ..< MAX_ENEMIES {
		e := &g.enemies[i]
		if !e.active { continue }

		if e.hit_flash > 0   { e.hit_flash = max(0, e.hit_flash - dt) }
		fire_rate_mult: f32 = 1.0
		switch g.save.difficulty {
		case .Recruit:     fire_rate_mult = 0.78
		case .Classic_Bro: fire_rate_mult = 1.0
		case .Hardcore:    fire_rate_mult = 1.25
		}
		if e.fire_cd > 0     { e.fire_cd = max(0, e.fire_cd - dt * fire_rate_mult) }
		if e.fire_anim_t > 0 { e.fire_anim_t = max(0, e.fire_anim_t - dt) }
		e.anim_t += dt * 7.0

		// Fire Panic! Runs wildly screaming & spreading fire!
		if e.on_fire_timer > 0 {
			e.on_fire_timer -= dt
			e.ai = .Fire_Panic
			if rng_f32(&g.rng_state) < 0.45 {
				spawn_particle(g, .Fire, e.pos + {rng_range(&g.rng_state, -6, 6), -8}, {0, -90}, 8, {255, 130, 25, 255}, 0.25)
			}
			// Spread fire to floor underneath
			ftx, fty := world_to_tile(e.pos + {0, e.h * 0.5 + 3})
			if rng_f32(&g.rng_state) < 0.08 {
				world_ignite_tile(g, ftx, fty, 4.5)
			}
			e.vel.x = e.facing * 185.0
			front_tx, front_ty := world_to_tile(e.pos + {e.facing * 18, 0})
			if world_is_solid(&g.world, front_tx, front_ty) {
				e.facing = -e.facing
			}
			if e.on_fire_timer <= 0 {
				enemy_damage(g, e, 999, -1, {0, -100}, .Fire)
				continue
			}
		} else {
			// Vision detection
			sight_range: f32 = 540 if e.kind == .Sniper else 360
			target, tdist := find_nearest_alive_player(g, e.pos, sight_range)
			if target != nil && has_line_of_sight(g, e.pos + {0, -6}, target.pos) {
				facing_ok := (target.pos.x - e.pos.x) * e.facing >= -40 || tdist < 140 || e.ai == .Alert || e.kind == .Turret
				if facing_ok {
					enemy_alert(g, e, target.pos)
				}
			}

			switch e.ai {
			case .Patrol:
				if e.kind == .Turret {
					e.vel.x = 0
				} else {
					spd: f32 = 55 if e.kind != .Dog else 85
					e.vel.x = e.facing * spd
					if e.pos.x < e.patrol_min_x { e.facing =  1 }
					if e.pos.x > e.patrol_max_x { e.facing = -1 }
					// Turn at walls or ledges
					ftx, fty := world_to_tile(e.pos + {e.facing * 16, 0})
					ltx, lty := world_to_tile(e.pos + {e.facing * 16, e.h * 0.5 + 8})
					if world_is_solid(&g.world, ftx, fty) || (!world_is_solid(&g.world, ltx, lty) && !world_is_bridge(&g.world, ltx, lty)) {
						e.facing = -e.facing
					}
				}

			case .Suspicious: // '?'
				e.ai_timer -= dt
				if e.kind != .Turret {
					dx := e.alert_pos.x - e.pos.x
					if math.abs(dx) > 18 {
						e.facing = 1 if dx > 0 else -1
						e.vel.x = e.facing * 95
					} else {
						e.vel.x = 0
					}
				}
				if e.ai_timer <= 0 {
					e.ai = .Patrol
				}

			case .Alert: // '!'
				if target == nil {
					e.ai_timer -= dt
					e.vel.x *= 0.85
					e.sniper_charge = 0
					if e.ai_timer <= 0 { e.ai = .Suspicious; e.ai_timer = 1.5 }
				} else {
					dx := target.pos.x - e.pos.x
					dy := target.pos.y - e.pos.y
					e.facing = 1 if dx >= 0 else -1
					e.aim_angle = math.atan2(dy, dx)

					switch e.kind {
					case .Mook:
						if math.abs(dx) > 210 {
							e.vel.x = e.facing * 115
						} else if math.abs(dx) < 95 {
							e.vel.x = -e.facing * 70
						} else {
							e.vel.x = 0
						}
						if e.fire_cd <= 0 && math.abs(dy) < 90 && has_line_of_sight(g, e.pos, target.pos) {
							switch g.world.biome {
							case .Jungle:
								e.fire_cd = 1.15; e.burst_left = 2
							case .Mountain:
								// Act 2 Arctic Trooper: tight 3-round burst!
								e.fire_cd = 1.25; e.burst_left = 3
							case .Refinery:
								// Act 3 Dock Bruiser: 3-pellet combat shotgun blast!
								e.fire_cd = 1.35
								e.fire_anim_t = 0.30
								for sp in -1 ..= 1 {
									ang := f32(sp) * 0.11 + rng_range(&g.rng_state, -0.02, 0.02)
									dir := Vec2{e.facing * math.cos(ang), math.sin(ang)}
									spawn_projectile(g, .Enemy_Bullet, -1, e.pos + {e.facing * 15, -2}, dir * 430, 14, 0.85)
								}
								spawn_light(g, e.pos + {e.facing * 15, -2}, 65, {255, 195, 70, 255}, 0.08)
								audio_play_at(g, e.pos, .Shotgun, 0.96, 0.78)
							case .Citadel:
								// Act 4 Cyber Commando: rapid crimson laser pulses!
								e.fire_cd = 1.10; e.burst_left = 3
							}
						}
						if e.burst_left > 0 && e.fire_cd < 1.05 {
							e.burst_left -= 1
							e.fire_cd = 1.15 if e.burst_left == 0 else 0.13
							e.fire_anim_t = 0.24
							if g.world.biome == .Citadel {
								spawn_projectile(g, .Enemy_Laser, -1, e.pos + {e.facing * 16, -2}, {e.facing * 560, rng_range(&g.rng_state, -14, 14)}, 16, 1.5)
								spawn_light(g, e.pos + {e.facing * 16, -2}, 55, {255, 45, 55, 255}, 0.07)
								audio_play_at(g, e.pos, .Sniper, 1.45, 0.65)
							} else {
								spawn_projectile(g, .Enemy_Bullet, -1, e.pos + {e.facing * 14, -2}, {e.facing * 440, rng_range(&g.rng_state, -22, 22)}, 12, 1.5)
								spawn_light(g, e.pos + {e.facing * 14, -2}, 45, {255, 180, 75, 255}, 0.06)
								audio_play_at(g, e.pos, .MG_Shot, 0.92, 0.72)
							}
						}

					case .Heavy:
						e.vel.x = e.facing * 52 if math.abs(dx) > (125 if g.world.biome == .Refinery else 150) else 0
						if e.fire_cd <= 0 && has_line_of_sight(g, e.pos, target.pos) {
							switch g.world.biome {
							case .Jungle:
								e.burst_left = 5; e.fire_cd = 1.75
							case .Mountain:
								// Act 2 Cryo Juggernaut: 3-shot chilling Cryo Bolt volley!
								e.burst_left = 3; e.fire_cd = 1.85
							case .Refinery:
								// Act 3 Pyro Flamer: roaring 6-jet flame stream!
								e.burst_left = 6; e.fire_cd = 1.55
							case .Citadel:
								// Act 4 Plasma Terminator: heavy 3-orb cover-smashing plasma volley!
								e.burst_left = 3; e.fire_cd = 1.80
							}
							audio_play_enemy_vo(g, e.pos, e.kind, .Heavy_Fire)
						}
						if e.burst_left > 0 && e.fire_cd < 1.65 {
							e.burst_left -= 1
							e.fire_anim_t = 0.28
							switch g.world.biome {
							case .Jungle:
								e.fire_cd = 1.75 if e.burst_left == 0 else 0.11
								ang := rng_range(&g.rng_state, -0.09, 0.09)
								dir := Vec2{e.facing * math.cos(ang), math.sin(ang)}
								spawn_projectile(g, .Enemy_Bullet, -1, e.pos + {e.facing * 18, 0}, dir * 480, 15, 1.6)
								spawn_light(g, e.pos + {e.facing * 18, 0}, 65, {255, 195, 70, 255}, 0.06)
								audio_play_at(g, e.pos, .MG_Shot, 0.78, 0.82)
							case .Mountain:
								e.fire_cd = 1.85 if e.burst_left == 0 else 0.18
								ang := rng_range(&g.rng_state, -0.07, 0.07)
								dir := Vec2{e.facing * math.cos(ang), math.sin(ang)}
								spawn_projectile(g, .Cryo_Bolt, -1, e.pos + {e.facing * 20, -2}, dir * 430, 18, 1.7)
								spawn_light(g, e.pos + {e.facing * 20, -2}, 70, {110, 230, 255, 255}, 0.09)
								audio_play_at(g, e.pos, .Shotgun, 1.35, 0.72)
							case .Refinery:
								e.fire_cd = 1.55 if e.burst_left == 0 else 0.08
								ang := rng_range(&g.rng_state, -0.14, 0.14)
								dir := Vec2{e.facing * math.cos(ang), math.sin(ang)}
								spawn_projectile(g, .Enemy_Flame, -1, e.pos + {e.facing * 22, -2}, dir * 320, 12, 0.65)
								spawn_light(g, e.pos + {e.facing * 22, -2}, 85, {255, 130, 30, 255}, 0.09)
								if e.burst_left % 2 == 0 {
									audio_play_at(g, e.pos, .Molotov_Smash, 1.25, 0.55)
								}
							case .Citadel:
								e.fire_cd = 1.80 if e.burst_left == 0 else 0.22
								ang := rng_range(&g.rng_state, -0.06, 0.06)
								dir := Vec2{e.facing * math.cos(ang), math.sin(ang)}
								spawn_projectile(g, .Enemy_Plasma, -1, e.pos + {e.facing * 20, -2}, dir * 450, 28, 1.8)
								spawn_light(g, e.pos + {e.facing * 20, -2}, 80, {105, 255, 95, 255}, 0.10)
								audio_play_at(g, e.pos, .Mini_Rocket, 1.28, 0.72)
							}
						}

					case .Kamikaze:
						// Charges headlong with biome-themed explosive!
						charge_spd: f32 = 225
						if g.world.biome == .Mountain { charge_spd = 265 } // Ski Sapper rocket skis!
						if g.world.biome == .Citadel  { charge_spd = 275 } // Lava Kamikaze Droid jetpack!
						e.vel.x = e.facing * charge_spd
						if e.on_ground && math.abs(dx) < 175 && dy < -18 {
							e.vel.y = -415 if (g.world.biome == .Mountain || g.world.biome == .Citadel) else -370
						}
						if rng_f32(&g.rng_state) < 0.40 {
							scol := rl.Color{130, 230, 255, 255} if g.world.biome == .Mountain else (rl.Color{255, 90, 40, 255} if g.world.biome == .Citadel else rl.Color{255, 220, 70, 255})
							spawn_particle(g, .Spark, e.pos + {0, -18}, {rng_range(&g.rng_state, -40, 40), -70}, 3.5, scol, 0.16)
						}
						if tdist < 32 {
							e.active = false
							rad: f32 = 112 if g.world.biome == .Citadel else 96
							create_explosion(g, e.pos, rad, 125, -1, true)
							if g.world.biome == .Refinery {
								tx, ty := world_to_tile(e.pos)
								for oy in -1 ..= 2 {
									for ox in -3 ..= 3 {
										world_ignite_tile(g, tx + i32(ox), ty + i32(oy), 7.5)
									}
								}
							}
							continue
						}

					case .Sniper:
						e.vel.x = 0
						// Act 4 Railgun Sniper can even lock & pierce through thin cover!
						can_lock := has_line_of_sight(g, e.pos + {0, -6}, target.pos) || (g.world.biome == .Citadel && tdist < 420)
						if can_lock {
							prev_charge := e.sniper_charge
							charge_spd: f32 = 1.10 if g.world.biome == .Refinery else 0.95
							e.sniper_charge += dt * charge_spd
							if prev_charge < 0.12 && e.sniper_charge >= 0.12 {
								audio_play_at(g, e.pos, .Sniper_Charge, 1.0, 0.82)
							}
							if e.sniper_charge >= 1.0 {
								e.sniper_charge = 0
								e.fire_cd = 1.6
								e.fire_anim_t = 0.30
								dir := Vec2{math.cos(e.aim_angle), math.sin(e.aim_angle)}
								if g.world.biome == .Citadel {
									pr := spawn_projectile(g, .Enemy_Railgun, -1, e.pos + dir * 18, dir * 1050, 48, 1.3)
									if pr != nil { pr.pierce = 2 }
									spawn_light(g, e.pos + dir * 18, 95, {245, 70, 255, 255}, 0.12)
								} else if g.world.biome == .Mountain {
									spawn_projectile(g, .Cryo_Bolt, -1, e.pos + dir * 16, dir * 840, 35, 1.3)
									spawn_light(g, e.pos + dir * 16, 80, {110, 230, 255, 255}, 0.10)
								} else {
									spawn_projectile(g, .Enemy_Bullet, -1, e.pos + dir * 16, dir * 920, 40, 1.2)
									spawn_light(g, e.pos + dir * 16, 75, {255, 70, 70, 255}, 0.1)
								}
								audio_play_at(g, e.pos, .Sniper, 0.90, 0.88)
							}
						} else {
							e.sniper_charge = max(0, e.sniper_charge - dt * 1.5)
						}

					case .Dog:
						if g.world.biome == .Refinery {
							// Act 3 FLYING SAWBLADE DRONE! Ignores gravity & swoops straight at the Bro!
							dir := Vec2{dx, dy - 6.0}
							dlen := max(1.0, math.hypot(dir.x, dir.y))
							swoop_spd: f32 = 215.0 if tdist > 95 else 270.0
							e.vel.x += (dir.x / dlen * swoop_spd - e.vel.x) * min(1.0, dt * 4.2)
							e.vel.y += (dir.y / dlen * swoop_spd - e.vel.y) * min(1.0, dt * 4.2)
							if tdist < 115 { e.fire_anim_t = 0.25 }
							if rng_f32(&g.rng_state) < 0.25 {
								spawn_particle(g, .Spark, e.pos + {-e.facing * 14, 0}, {-e.facing * 60, rng_range(&g.rng_state, -20, 20)}, 3.0, {255, 160, 45, 210}, 0.16)
							}
							if tdist < 26 {
								player_kill(g, target, -1, "SHREDDED BY SAWBLADE DRONE!")
							}
						} else {
							run_spd: f32 = 275 if g.world.biome == .Citadel else (260 if g.world.biome == .Mountain else 245)
							e.vel.x = e.facing * run_spd
							if e.on_ground && math.abs(dx) < 145 && e.fire_cd <= 0 {
								e.vel.y = -345 if g.world.biome == .Mountain else -320
								e.fire_cd = 0.95
								e.fire_anim_t = 0.36
								audio_play_at(g, e.pos, .Dog_Bark, 1.05, 0.85)
							}
							if g.world.biome == .Citadel && rng_f32(&g.rng_state) < 0.28 {
								spawn_particle(g, .Fire, e.pos + {e.facing * 10, -4}, {0, -40}, 4.5, {255, 95, 25, 210}, 0.15)
							}
							if tdist < 24 {
								msg := "MAULED BY DOG!"
								if g.world.biome == .Mountain { msg = "FROST-MAULED BY CYBER WOLF!" }
								if g.world.biome == .Citadel  { msg = "TORN APART BY HELLHOUND!" }
								player_kill(g, target, -1, msg)
							}
						}

					case .Turret:
						e.vel.x = 0
						if e.fire_cd <= 0 && has_line_of_sight(g, e.pos + {0, -4}, target.pos) {
							e.fire_anim_t = 0.28
							dir := Vec2{math.cos(e.aim_angle), math.sin(e.aim_angle)}
							switch g.world.biome {
							case .Jungle:
								e.fire_cd = 0.85
								spawn_projectile(g, .Enemy_Bullet, -1, e.pos + dir * 18, dir * 520, 15, 1.6)
								spawn_light(g, e.pos + dir * 18, 55, {255, 190, 60, 255}, 0.07)
							case .Mountain:
								// Act 2 Cryo Turret: twin freezing bolts!
								e.fire_cd = 1.05
								spawn_projectile(g, .Cryo_Bolt, -1, e.pos + dir * 18 + {0, -4}, dir * 480, 16, 1.6)
								spawn_projectile(g, .Cryo_Bolt, -1, e.pos + dir * 18 + {0,  4}, dir * 480, 16, 1.6)
								spawn_light(g, e.pos + dir * 18, 65, {115, 232, 255, 255}, 0.08)
							case .Refinery:
								// Act 3 Napalm Turret: twin incendiary flame shells!
								e.fire_cd = 1.00
								spawn_projectile(g, .Enemy_Flame, -1, e.pos + dir * 20, dir * 390, 14, 0.95)
								spawn_light(g, e.pos + dir * 20, 75, {255, 130, 35, 255}, 0.09)
							case .Citadel:
								// Act 4 Laser Mega-Turret: rapid twin crimson laser bolts!
								e.fire_cd = 0.72
								spawn_projectile(g, .Enemy_Laser, -1, e.pos + dir * 20, dir * 640, 18, 1.5)
								spawn_light(g, e.pos + dir * 20, 70, {255, 45, 60, 255}, 0.08)
							}
							spawn_vfx_burst(g, .Minigun_Flash, e.pos + dir * 24, 30, 40, 0.085, 1.0, e.aim_angle * rl.RAD2DEG, {}, true)
							audio_play_at(g, e.pos, .Turret_Fire, 1.0, 0.90)
						}
					}
				}

			case .Fire_Panic:
			}
		}

		// Gravity & tile collision (Act 3 Sawblade Drone hovers and flies smoothly!)
		if e.kind == .Dog && g.world.biome == .Refinery {
			if e.ai != .Alert {
				// Gentle hover patrol 44px above floor
				e.vel.y = math.sin(g.mission_timer * 3.8 + f32(e.id)) * 28.0
			}
			e.pos += e.vel * dt
			// Keep inside world and softly push out of solid blocks
			tx, ty := world_to_tile(e.pos)
			if world_is_solid(&g.world, tx, ty) {
				e.pos.y -= 32.0 * dt
				e.vel.y = -40.0
			}
			e.on_ground = false
		} else {
			e.vel.y = min(e.vel.y + GRAVITY * dt, MAX_FALL_SPEED)
			move_and_collide_actor(g, &e.pos, &e.vel, e.w, e.h, &e.on_ground, false, dt)
		}

		if e.pos.y > f32(g.world.h - 1) * TILE_SIZE {
			e.active = false
		}
	}
}

