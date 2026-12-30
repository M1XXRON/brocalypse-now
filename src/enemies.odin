package main

import "core:math"
import rl "vendor:raylib"

// ============================================================================
// Enemies (6 types + ? / ! / Fire Panic AI), 3 Multi-Phase Bosses,
// and Classic Broforce Exploding Bridge + Evacuation Chopper Loop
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

// ============================================================================
// 3 Multi-Phase Bosses: Ironclad Tank, Apocalypse Gunship, Omega-Mech Raid Boss
// ============================================================================

boss_spawn :: proc(g: ^Game_State, kind: Boss_Kind, pos: Vec2) {
	b := &g.boss
	b^ = Boss{
		active   = true,
		kind     = kind,
		pos      = pos,
		home_pos = pos,
		facing   = -1,
		phase    = 1,
	}

	switch kind {
	case .None:
		b.active = false
	case .Ironclad_Tank:
		b.w, b.h = 112, 64
		b.hp, b.max_hp = 520, 520
		b.part_count = 2
		b.parts[0] = Boss_Part{alive = true, offset = {-10, -34}, w = 48, h = 24, hp = 180, max_hp = 180, name = "MAIN TURRET"}
		b.parts[1] = Boss_Part{alive = true, offset = {-42,  -6}, w = 26, h = 20, hp = 120, max_hp = 120, name = "COAX MG"}
	case .Apocalypse_Gunship:
		b.w, b.h = 164, 68
		b.hp, b.max_hp = 820, 820
		b.part_count = 2
		b.parts[0] = Boss_Part{alive = true, offset = {-46, 20}, w = 34, h = 24, hp = 240, max_hp = 240, name = "MINIGUN POD"}
		b.parts[1] = Boss_Part{alive = true, offset = { 34, 20}, w = 34, h = 24, hp = 240, max_hp = 240, name = "ROCKET POD"}
	case .Omega_Mech:
		// Co-op Raid Boss tuned for 2–3 Bros!
		b.w, b.h = 124, 152
		b.hp, b.max_hp = 1550, 1550
		b.part_count = 3
		b.parts[0] = Boss_Part{alive = true, offset = {-54, -40}, w = 38, h = 34, hp = 360, max_hp = 360, name = "ROCKET SHOULDER"}
		b.parts[1] = Boss_Part{alive = true, offset = { 54, -18}, w = 38, h = 34, hp = 360, max_hp = 360, name = "GATLING ARM"}
		b.parts[2] = Boss_Part{alive = true, offset = {  0, -28}, w = 36, h = 36, hp = 500, max_hp = 500, name = "PLASMA CORE"}
	case .Jungle_Guntruck:
		// Act 1 Lv.5 Mini-Boss: IRON BOAR ARMORED GUNTRUCK!
		b.w, b.h = 132, 72
		b.hp, b.max_hp = 540, 540
		b.part_count = 2
		b.parts[0] = Boss_Part{alive = true, offset = { -4, -36}, w = 44, h = 24, hp = 175, max_hp = 175, name = "TWIN MG TURRET"}
		b.parts[1] = Boss_Part{alive = true, offset = { 46, -34}, w = 34, h = 26, hp = 165, max_hp = 165, name = "REAR MORTAR"}
		b.state_timer = 3.2
	case .Viper_Chopper:
		// Act 1 Lv.10 Final Boss: VIPER HUEY WAR-CHOPPER!
		b.w, b.h = 178, 76
		b.hp, b.max_hp = 780, 780
		b.part_count = 2
		b.parts[0] = Boss_Part{alive = true, offset = {-68, 22}, w = 34, h = 22, hp = 210, max_hp = 210, name = "CHIN MINIGUN"}
		b.parts[1] = Boss_Part{alive = true, offset = { 16, 20}, w = 42, h = 26, hp = 225, max_hp = 225, name = "VIPER ROCKET POD"}
		b.attack_cd = 3.5
	case .Avalanche_Mech:
		// Act 2 Lv.10 Final Boss: GLACIER DRILL-MECH "AVALANCHE"!
		b.w, b.h = 136, 144
		b.hp, b.max_hp = 980, 980
		b.part_count = 3
		b.parts[0] = Boss_Part{alive = true, offset = {-48, -36}, w = 42, h = 32, hp = 240, max_hp = 240, name = "CRYO MORTAR POD"}
		b.parts[1] = Boss_Part{alive = true, offset = {-54,  18}, w = 44, h = 34, hp = 250, max_hp = 250, name = "ROTARY DRILL ARM"}
		b.parts[2] = Boss_Part{alive = true, offset = {  6, -18}, w = 36, h = 34, hp = 300, max_hp = 300, name = "FROST CORE"}
		b.state_timer = 3.8
		b.attack_cd = 4.0
	case .Flame_Barge:
		// Act 3 Lv.5 Mini-Boss: FLAME-BARGE DESTROYER!
		b.w, b.h = 152, 74
		b.hp, b.max_hp = 680, 680
		b.part_count = 2
		b.parts[0] = Boss_Part{alive = true, offset = {-46, -24}, w = 44, h = 26, hp = 210, max_hp = 210, name = "DECK MINIGUN"}
		b.parts[1] = Boss_Part{alive = true, offset = { 34, -34}, w = 42, h = 28, hp = 215, max_hp = 215, name = "NAPALM MORTAR"}
		b.state_timer = 3.4
		b.attack_cd = 4.4
	case .Goliath_Railcannon:
		// Act 4 Lv.5 Mini-Boss: SIEGE RAIL-CANNON "GOLIATH"!
		b.w, b.h = 156, 86
		b.hp, b.max_hp = 860, 860
		b.part_count = 2
		b.parts[0] = Boss_Part{alive = true, offset = {-14, -44}, w = 46, h = 28, hp = 250, max_hp = 250, name = "FLAK TURRET"}
		b.parts[1] = Boss_Part{alive = true, offset = { 36, -18}, w = 42, h = 32, hp = 270, max_hp = 270, name = "RAIL CAPACITOR"}
		b.state_timer = 2.6
		b.attack_cd = 4.8
	}

	if b.active {
		b_mult: f32 = 1.0
		switch g.save.difficulty {
		case .Recruit:     b_mult = 0.78
		case .Classic_Bro: b_mult = 1.0
		case .Hardcore:    b_mult = 1.32
		}
		if b_mult != 1.0 {
			b.hp = math.round(b.hp * b_mult)
			b.max_hp = b.hp
			for pi in 0 ..< b.part_count {
				b.parts[pi].hp = math.round(b.parts[pi].hp * b_mult)
				b.parts[pi].max_hp = b.parts[pi].hp
			}
		}
	}
}

boss_name :: proc(kind: Boss_Kind) -> string {
	switch kind {
	case .Ironclad_Tank:      return "IRONCLAD TANK MK-IV"
	case .Apocalypse_Gunship: return "APOCALYPSE GUNSHIP MK-II"
	case .Omega_Mech:         return "OMEGA-MECH DREADNOUGHT"
	case .Jungle_Guntruck:    return "IRON BOAR GUNTRUCK"
	case .Viper_Chopper:      return "VIPER HUEY WAR-CHOPPER"
	case .Avalanche_Mech:     return "GLACIER DRILL-MECH AVALANCHE"
	case .Flame_Barge:        return "FLAME-BARGE DESTROYER"
	case .Goliath_Railcannon: return "SIEGE RAIL-CANNON GOLIATH"
	case .None:               return ""
	}
	return ""
}

boss_damage_area :: proc(g: ^Game_State, pos: Vec2, radius, dmg: f32, attacker: i8) {
	b := &g.boss
	if !b.active || b.defeated { return }

	// Check destructible sub-parts first!
	for pi in 0 ..< b.part_count {
		pt := &b.parts[pi]
		if !pt.alive { continue }
		pp := b.pos + pt.offset
		if math.hypot(pp.x - pos.x, pp.y - pos.y) <= radius + max(pt.w, pt.h) * 0.55 {
			pt.hp -= dmg
			pt.hit_flash = 0.12
			b.hp -= dmg * 0.65
			if pt.hp <= 0 {
				pt.alive = false
				create_explosion(g, pp, 68, 40, attacker, false)
				spawn_float_text(g, pp + {0, -20}, "MODULE DESTROYED!", {255, 220, 65, 255}, 1.15)
			}
		}
	}

	// Hull hit
	if math.abs(pos.x - b.pos.x) < b.w * 0.55 + radius && math.abs(pos.y - b.pos.y) < b.h * 0.55 + radius {
		b.hp -= dmg
		b.hit_flash = 0.1
		boss_check_death(g, attacker)
	}
}

boss_hit_projectile :: proc(g: ^Game_State, pr: ^Projectile) -> bool {
	b := &g.boss
	if !b.active || b.defeated { return false }

	for pi in 0 ..< b.part_count {
		pt := &b.parts[pi]
		if !pt.alive { continue }
		pp := b.pos + pt.offset
		if math.abs(pr.pos.x - pp.x) < pt.w * 0.5 + pr.radius && math.abs(pr.pos.y - pp.y) < pt.h * 0.5 + pr.radius {
			pt.hp -= pr.damage
			pt.hit_flash = 0.1
			b.hp -= pr.damage * 0.75
			spawn_particle(g, .Spark, pr.pos, -pr.vel * 0.1, 4, {255, 220, 90, 255}, 0.18)
			audio_play_at(g, pr.pos, .Hit_Steel_Ricochet, 0.95, 0.65)
			if pt.hp <= 0 {
				pt.alive = false
				create_explosion(g, pp, 64, 30, pr.owner_player, false)
				spawn_float_text(g, pp + {0, -20}, "MODULE BROKEN!", {255, 220, 75, 255}, 1.1)
			}
			boss_check_death(g, pr.owner_player)
			return true
		}
	}

	if math.abs(pr.pos.x - b.pos.x) < b.w * 0.5 + pr.radius && math.abs(pr.pos.y - b.pos.y) < b.h * 0.5 + pr.radius {
		b.hp -= pr.damage
		b.hit_flash = 0.09
		spawn_particle(g, .Spark, pr.pos, -pr.vel * 0.1, 4, {255, 210, 80, 255}, 0.16)
		audio_play_at(g, pr.pos, .Hit_Steel_Ricochet, 0.88, 0.65)
		boss_check_death(g, pr.owner_player)
		return true
	}
	return false
}

boss_check_death :: proc(g: ^Game_State, attacker: i8) {
	b := &g.boss
	if b.hp <= 0 && !b.defeated {
		b.hp = 0
		b.defeated = true
		b.active = false
		g.slowmo_timer = 0.9
		g.time_scale = 0.35
		// Chain of massive cinematic explosions!
		for k in 0 ..< 5 {
			off := Vec2{rng_range(&g.rng_state, -b.w * 0.4, b.w * 0.4), rng_range(&g.rng_state, -b.h * 0.4, b.h * 0.4)}
			create_explosion(g, b.pos + off, 125, 90, attacker, true)
		}
		achievement_check_boss_kill(g, b.kind)
		audio_play_boss_destroyed()
		summon_evac_chopper(g)
	}
}

boss_update :: proc(g: ^Game_State, dt: f32) {
	b := &g.boss
	if !b.active || b.defeated { return }

	if b.hit_flash > 0 { b.hit_flash = max(0, b.hit_flash - dt) }
	for pi in 0 ..< b.part_count {
		if b.parts[pi].hit_flash > 0 { b.parts[pi].hit_flash = max(0, b.parts[pi].hit_flash - dt) }
	}

	// Grounded bosses ALWAYS obey crater gravity!
	if b.kind == .Ironclad_Tank || b.kind == .Jungle_Guntruck || b.kind == .Omega_Mech ||
		b.kind == .Avalanche_Mech || b.kind == .Flame_Barge || b.kind == .Goliath_Railcannon {
		boss_apply_gravity(g, b, dt)
	}

	target, dist := find_nearest_alive_player(g, b.pos, 900)
	if !b.engaged {
		if target != nil && dist < 560 {
			b.engaged = true
			audio_play(.Siren, 1.0)
			audio_play_boss_engage(b.kind)
			set_banner(g, boss_name(b.kind), {255, 75, 65, 255}, 2.6)
		}
		return
	}

	b.move_t += dt
	b.attack_cd = max(0, b.attack_cd - dt)
	hp_ratio := b.hp / max(b.max_hp, 1)
	b.phase = 3 if hp_ratio < 0.33 else (2 if hp_ratio < 0.66 else 1)

	if target == nil { return }

	switch b.kind {
	case .Ironclad_Tank:
		// Rolls menacingly across the arena floor (clamped inside world edges)
		desired_x := b.home_pos.x - 160 + math.sin(b.move_t * 0.75) * 180
		b.vel.x = clamp((desired_x - b.pos.x) * 2.0, -95, 95)
		b.pos.x = clamp(b.pos.x + b.vel.x * dt, b.w * 0.5 + 8.0, f32(g.world.w) * TILE_SIZE - b.w * 0.5 - 8.0)

		// Main Turret fires heavy arcing artillery shells
		if b.parts[0].alive {
			b.parts[0].fire_cd -= dt
			if b.parts[0].fire_cd <= 0 {
				b.parts[0].fire_cd = 2.4 if b.phase == 1 else 1.55
				pp := b.pos + b.parts[0].offset + {-22, 0}
				dir := target.pos - pp
				d := max(math.hypot(dir.x, dir.y), 1)
				vel := dir * (410 / d) + {0, -90}
				spawn_projectile(g, .Enemy_Shell, -1, pp, vel, 65, 2.4)
				spawn_light(g, pp, 90, {255, 190, 60, 255}, 0.14)
				audio_play(.Bazooka, 0.85)
			}
		}
		// Coax MG sweeps bursts
		if b.parts[1].alive {
			b.parts[1].fire_cd -= dt
			if b.parts[1].fire_cd <= 0 {
				b.parts[1].fire_cd = 0.24 if b.phase >= 2 else 0.38
				pp := b.pos + b.parts[1].offset
				dir := target.pos - pp
				d := max(math.hypot(dir.x, dir.y), 1)
				spawn_projectile(g, .Enemy_Bullet, -1, pp, dir * (460 / d), 15, 1.8)
				audio_play_at(g, pp, .Turret_Fire, 0.92, 0.82)
			}
		}
		// Hull fallback cannon if both parts broken
		if !b.parts[0].alive && !b.parts[1].alive && b.attack_cd <= 0 {
			b.attack_cd = 1.6
			spawn_projectile(g, .Enemy_Shell, -1, b.pos + {-40, -10}, {-360, -120}, 65, 2.2)
			audio_play(.Bazooka, 0.8)
		}

	case .Apocalypse_Gunship:
		b.rotor_angle += dt * 28.0
		// Sweeps across sky in figure-8 patrol!
		tx := b.home_pos.x - 140 + math.sin(b.move_t * 0.85) * 230
		ty := b.home_pos.y + math.sin(b.move_t * 1.7) * 58
		b.pos.x += (tx - b.pos.x) * min(1, dt * 2.2)
		b.pos.y += (ty - b.pos.y) * min(1, dt * 2.6)

		// Minigun Pod
		if b.parts[0].alive {
			b.parts[0].fire_cd -= dt
			if b.parts[0].fire_cd <= 0 {
				b.parts[0].fire_cd = 0.22 if b.phase >= 2 else 0.34
				pp := b.pos + b.parts[0].offset
				dir := target.pos - pp
				d := max(math.hypot(dir.x, dir.y), 1)
				spawn_projectile(g, .Enemy_Bullet, -1, pp, dir * (510 / d), 15, 2.0)
				audio_play_at(g, pp, .Turret_Fire, 1.05, 0.82)
			}
		}
		// Rocket Pod
		if b.parts[1].alive {
			b.parts[1].fire_cd -= dt
			if b.parts[1].fire_cd <= 0 {
				b.parts[1].fire_cd = 2.6 if b.phase == 1 else 1.65
				pp := b.pos + b.parts[1].offset
				count := 2 if b.phase == 1 else 3
				for k in 0 ..< count {
					dir := (target.pos + {f32(k - 1) * 55, 0}) - pp
					d := max(math.hypot(dir.x, dir.y), 1)
					spawn_projectile(g, .Boss_Missile, -1, pp, dir * (390 / d), 70, 2.6)
				}
				audio_play_at(g, pp, .Mini_Rocket, 0.92, 0.95)
			}
		}
		// Phase 2+ paratrooper drops!
		if b.attack_cd <= 0 {
			b.attack_cd = 6.0 if b.phase == 2 else 4.2
			if b.phase >= 2 {
				e := spawn_enemy(g, .Mook if rng_f32(&g.rng_state) > 0.35 else .Kamikaze, b.pos + {0, 34})
				if e != nil { enemy_alert(g, e, target.pos) }
			}
		}

	case .Omega_Mech:
		// Towering Co-op Raid Boss!
		tx := b.home_pos.x - 110 + math.sin(b.move_t * 0.55) * 145
		b.pos.x = clamp(b.pos.x + (tx - b.pos.x) * min(1, dt * 1.6), b.w * 0.5 + 8.0, f32(g.world.w) * TILE_SIZE - b.w * 0.5 - 8.0)

		// Shoulder Rocket Pod
		if b.parts[0].alive {
			b.parts[0].fire_cd -= dt
			if b.parts[0].fire_cd <= 0 {
				b.parts[0].fire_cd = 2.2 if b.phase == 1 else 1.35
				pp := b.pos + b.parts[0].offset
				for k in -1 ..= 1 {
					dir := (target.pos + {f32(k) * 70, 0}) - pp
					d := max(math.hypot(dir.x, dir.y), 1)
					spawn_projectile(g, .Boss_Missile, -1, pp, dir * (410 / d), 75, 2.8)
				}
				audio_play_at(g, pp, .Mini_Rocket, 0.88, 0.95)
			}
		}
		// Gatling Arm
		if b.parts[1].alive {
			b.parts[1].fire_cd -= dt
			if b.parts[1].fire_cd <= 0 {
				b.parts[1].fire_cd = 0.16 if b.phase >= 2 else 0.25
				pp := b.pos + b.parts[1].offset
				dir := target.pos - pp
				d := max(math.hypot(dir.x, dir.y), 1)
				spawn_projectile(g, .Enemy_Bullet, -1, pp, dir * (530 / d), 16, 2.0)
				audio_play_at(g, pp, .Turret_Fire, 0.86, 0.85)
			}
		}
		// Sweeping Plasma Core Laser in Phase 2+!
		if b.phase >= 2 && b.parts[2].alive {
			b.laser_charge += dt * (0.48 if b.phase == 2 else 0.72)
			pp := b.pos + b.parts[2].offset
			b.laser_angle = math.atan2(target.pos.y - pp.y, target.pos.x - pp.x)
			if b.laser_charge >= 1.0 {
				b.laser_charge = 0
				dir := Vec2{math.cos(b.laser_angle), math.sin(b.laser_angle)}
				for s in 0 ..< 6 {
					spawn_projectile(g, .Boss_Missile, -1, pp + dir * f32(s) * 14, dir * 560, 80, 1.8)
				}
				add_camera_shake(g, 10.0)
				audio_play(.Exp_Heavy, 0.95)
			}
		}
		// Periodic Kamikaze minions for 3-player chaos!
		if b.attack_cd <= 0 {
			b.attack_cd = 5.0
			e := spawn_enemy(g, .Kamikaze, b.pos + {-65, 35})
			if e != nil { enemy_alert(g, e, target.pos) }
		}

	case .Jungle_Guntruck:
		// Act 1 Lv.5 Mini-Boss: Armored APC with Spiked Plow Charge, Twin MG Turret, Rear Mortar & Troop Drops!
		b.state_timer -= dt
		charging := (b.state_timer < 0 && b.state_timer > -1.35)
		if b.state_timer <= -1.35 {
			b.state_timer = 4.6 if b.phase == 1 else (3.6 if b.phase == 2 else 2.8)
		}

		min_x := max(g.world.boss_arena_x + 74.0, b.w * 0.5 + 16.0)
		max_x := min(b.home_pos.x + 84.0, f32(g.world.w) * TILE_SIZE - b.w * 0.5 - 16.0)
		if charging {
			// Aggressive ramming charge with spiked plow!
			spd: f32 = 220.0 if b.phase == 1 else 275.0
			b.vel.x = -spd
			if rng_f32(&g.rng_state) < 12.0 * dt {
				spawn_particle(g, .Smoke, b.pos + {40, 26}, {90, -40}, 9, {150, 140, 125, 175}, 0.35)
			}
			// Knock back / crush player on ram impact!
			if math.abs(target.pos.x - (b.pos.x - b.w * 0.45)) < 26 && math.abs(target.pos.y - b.pos.y) < 34 {
				if target.invuln_timer <= 0 {
					player_kill(g, target, -1, "RAMMED BY IRON BOAR!", .Blast)
				}
			}
		} else {
			desired_x := b.home_pos.x - 110 + math.sin(b.move_t * 0.9) * 145
			b.vel.x = clamp((desired_x - b.pos.x) * 2.1, -110, 110)
		}
		b.pos.x = clamp(b.pos.x + b.vel.x * dt, min_x, max_x)

		// Part 0: Twin Heavy MG Turret bursts
		if b.parts[0].alive {
			b.parts[0].fire_cd -= dt
			if b.parts[0].fire_cd <= 0 {
				b.parts[0].fire_cd = 0.28 if b.phase == 1 else 0.19
				pp := b.pos + b.parts[0].offset + {-22, 0}
				dir := target.pos - pp
				d := max(math.hypot(dir.x, dir.y), 1)
				spawn_projectile(g, .Enemy_Bullet, -1, pp, dir * (485 / d), 14, 1.8)
				spawn_vfx_burst(g, .Minigun_Flash, pp, 24, 30, 0.08, -1, 0, {}, true)
				audio_play_at(g, pp, .Turret_Fire, 0.96, 0.80)
			}
		}
		// Part 1: High-arcing Rear Mortar Bombardment!
		if b.parts[1].alive {
			b.parts[1].fire_cd -= dt
			if b.parts[1].fire_cd <= 0 {
				b.parts[1].fire_cd = 2.6 if b.phase == 1 else 1.75
				pp := b.pos + b.parts[1].offset + {-6, -12}
				shells := 1 if b.phase == 1 else 2
				for s in 0 ..< shells {
					lead_x := target.pos.x + f32(s) * 65.0 - 25.0
					vx := clamp((lead_x - pp.x) * 0.95, -420, -110)
					spawn_projectile(g, .Enemy_Shell, -1, pp, {vx, -365 - f32(s) * 45}, 62, 2.8)
				}
				spawn_light(g, pp, 85, {255, 195, 70, 255}, 0.14)
				audio_play(.Bazooka, 0.88)
			}
		}
		// Rear troop bay reinforcement drop (Phase 2+ or fallback attack)
		if b.attack_cd <= 0 {
			b.attack_cd = 5.8 if b.phase == 2 else 4.2
			if b.phase >= 2 {
				ekind := Enemy_Kind.Mook if rng_f32(&g.rng_state) < 0.65 else Enemy_Kind.Dog
				e := spawn_enemy(g, ekind, b.pos + {58, 8})
				if e != nil { enemy_alert(g, e, target.pos) }
			} else if !b.parts[0].alive && !b.parts[1].alive {
				spawn_projectile(g, .Enemy_Shell, -1, b.pos + {-48, -12}, {-350, -135}, 60, 2.2)
				audio_play(.Bazooka, 0.85)
			}
		}

	case .Viper_Chopper:
		// Act 1 Lv.10 Final Boss: VIPER HUEY WAR-CHOPPER (Strafing Runs, Chin Minigun, Rocket Barrage & Paratroopers!)
		b.rotor_angle += dt * 32.0
		prev_x := b.pos.x
		tx := b.home_pos.x - 135 + math.sin(b.move_t * 0.92) * 235
		ty := b.home_pos.y + math.sin(b.move_t * 1.85) * 56
		if b.phase == 3 {
			// Lower aggressive strafing altitude in Phase 3!
			ty += 22.0
		}
		b.pos.x += (tx - b.pos.x) * min(1, dt * 2.5)
		b.pos.y += (ty - b.pos.y) * min(1, dt * 2.8)
		b.vel.x = (b.pos.x - prev_x) / max(dt, 0.001)

		// Part 0: 6-Barrel Chin Minigun Sweeps
		if b.parts[0].alive {
			b.parts[0].fire_cd -= dt
			if b.parts[0].fire_cd <= 0 {
				b.parts[0].fire_cd = 0.24 if b.phase == 1 else 0.16
				pp := b.pos + b.parts[0].offset
				dir := target.pos - pp
				d := max(math.hypot(dir.x, dir.y), 1)
				spread := rng_range(&g.rng_state, -0.08, 0.08)
				v := Vec2{
					(dir.x / d) * math.cos(spread) - (dir.y / d) * math.sin(spread),
					(dir.x / d) * math.sin(spread) + (dir.y / d) * math.cos(spread),
				}
				spawn_projectile(g, .Enemy_Bullet, -1, pp, v * 525, 14, 2.0)
				spawn_vfx_burst(g, .Minigun_Flash, pp + {-10, 0}, 28, 36, 0.075, -1, 0, {}, true)
				audio_play_at(g, pp, .Turret_Fire, 1.08, 0.80)
			}
		}
		// Part 1: Viper Rocket Pod Volleys
		if b.parts[1].alive {
			b.parts[1].fire_cd -= dt
			if b.parts[1].fire_cd <= 0 {
				b.parts[1].fire_cd = 2.5 if b.phase == 1 else (1.85 if b.phase == 2 else 1.45)
				pp := b.pos + b.parts[1].offset
				cnt := 2 if b.phase == 1 else (3 if b.phase == 2 else 4)
				for k in 0 ..< cnt {
					off := (f32(k) - f32(cnt - 1) * 0.5) * 62.0
					dir := (target.pos + {off, 0}) - pp
					d := max(math.hypot(dir.x, dir.y), 1)
					spawn_projectile(g, .Boss_Missile, -1, pp, dir * (405 / d), 68, 2.6)
				}
				audio_play_at(g, pp, .Mini_Rocket, 0.96, 0.95)
			}
		}
		// Open Troop Bay Paratrooper Drops + Phase 3 Napalm Bombs!
		if b.attack_cd <= 0 {
			b.attack_cd = 5.4 if b.phase == 1 else (4.4 if b.phase == 2 else 3.4)
			if b.phase == 3 && rng_f32(&g.rng_state) < 0.5 {
				// Napalm strike pass!
				spawn_projectile(g, .Enemy_Shell, -1, b.pos + {0, 32}, {b.vel.x * 0.25, 110}, 58, 2.4)
				audio_play(.Bazooka, 0.82)
			} else {
				ekind := Enemy_Kind.Mook
				if b.phase >= 2 && rng_f32(&g.rng_state) < 0.4 { ekind = .Kamikaze }
				e := spawn_enemy(g, ekind, b.pos + {-8, 30})
				if e != nil { enemy_alert(g, e, target.pos) }
			}
		}

	case .Avalanche_Mech:
		// Act 2 Lv.10 Final Boss: GLACIER DRILL-MECH "AVALANCHE"!
		// Armored alpine walker with seismic drill-charge, cryo-mortar salvos & frost autocannon!
		b.state_timer -= dt
		drill_charging := (b.state_timer < 0 && b.state_timer > -1.45)
		if b.state_timer <= -1.45 {
			b.state_timer = 4.8 if b.phase == 1 else (3.6 if b.phase == 2 else 2.9)
		}
		min_x := max(g.world.boss_arena_x + 76.0, b.w * 0.5 + 16.0)
		max_x := min(b.home_pos.x + 88.0, f32(g.world.w) * TILE_SIZE - b.w * 0.5 - 16.0)
		if drill_charging && b.parts[1].alive {
			spd: f32 = 215.0 if b.phase == 1 else 265.0
			b.vel.x = -spd
			if rng_f32(&g.rng_state) < 16.0 * dt {
				spawn_particle(g, .Debris, b.pos + {-56, 48}, {rng_range(&g.rng_state, 40, 140), rng_range(&g.rng_state, -190, -60)}, 6, {210, 236, 255, 240}, 0.45)
			}
			// Drill rips through front ground tiles & shreds nearby Bros!
			if rng_f32(&g.rng_state) < 4.5 * dt {
				dtx, dty := world_to_tile(b.pos + {-68, 42})
				world_damage_tile(g, dtx, dty, 28, -1, false)
			}
			if math.abs(target.pos.x - (b.pos.x - b.w * 0.45)) < 32 && math.abs(target.pos.y - b.pos.y) < 58 {
				if target.invuln_timer <= 0 {
					player_kill(g, target, -1, "SHREDDED BY AVALANCHE!", .Blade)
				}
			}
		} else {
			desired_x := b.home_pos.x - 105 + math.sin(b.move_t * 0.72) * 140
			b.vel.x = clamp((desired_x - b.pos.x) * 1.9, -100, 100)
		}
		b.pos.x = clamp(b.pos.x + b.vel.x * dt, min_x, max_x)

		// Part 0: Shoulder Cryo-Mortar Salvos
		if b.parts[0].alive {
			b.parts[0].fire_cd -= dt
			if b.parts[0].fire_cd <= 0 {
				b.parts[0].fire_cd = 2.5 if b.phase == 1 else (1.85 if b.phase == 2 else 1.45)
				pp := b.pos + b.parts[0].offset
				shells := 2 if b.phase == 1 else 3
				for s in 0 ..< shells {
					lead_x := target.pos.x + (f32(s) - f32(shells - 1) * 0.5) * 72.0
					vx := clamp((lead_x - pp.x) * 0.92, -430, -90)
					spawn_projectile(g, .Enemy_Shell, -1, pp, {vx, -360 - f32(s) * 35}, 64, 2.8)
				}
				spawn_light(g, pp, 90, {135, 225, 255, 255}, 0.14)
				audio_play(.Bazooka, 0.90)
			}
		}
		// Part 2: Frost Core Chest Autocannon + Phase 2+ Shockwave Burst!
		if b.parts[2].alive {
			b.parts[2].fire_cd -= dt
			if b.parts[2].fire_cd <= 0 {
				b.parts[2].fire_cd = 0.28 if b.phase == 1 else 0.18
				pp := b.pos + b.parts[2].offset + {-18, 0}
				dir := target.pos - pp
				d := max(math.hypot(dir.x, dir.y), 1)
				spawn_projectile(g, .Enemy_Bullet, -1, pp, dir * (510 / d), 15, 2.0)
				spawn_vfx_burst(g, .Minigun_Flash, pp, 24, 32, 0.08, -1, 0, {}, true)
				audio_play_at(g, pp, .Turret_Fire, 0.92, 0.82)
			}
		}
		// Seismic Ground-Slam Missile Wave + Alpine Troopers
		if b.attack_cd <= 0 {
			b.attack_cd = 5.4 if b.phase == 1 else (4.2 if b.phase == 2 else 3.3)
			add_camera_shake(g, 8.5)
			spawn_vfx_burst(g, .Ground_Shockwave, {b.pos.x, b.pos.y + b.h * 0.45}, 95, 165, 0.35, 1, 0, {}, true)
			if b.phase >= 2 {
				ekind := Enemy_Kind.Heavy if rng_f32(&g.rng_state) < 0.35 else Enemy_Kind.Mook
				e := spawn_enemy(g, ekind, b.pos + {54, 16})
				if e != nil { enemy_alert(g, e, target.pos) }
			} else {
				dir := target.pos - (b.pos + {-32, -20})
				d := max(math.hypot(dir.x, dir.y), 1)
				spawn_projectile(g, .Boss_Missile, -1, b.pos + {-32, -20}, dir * (405 / d), 70, 2.5)
				audio_play_at(g, b.pos, .Mini_Rocket, 0.90, 0.95)
			}
		}

	case .Flame_Barge:
		// Act 3 Lv.5 Mini-Boss: FLAME-BARGE DESTROYER!
		// Armored refinery war-crawler with napalm prow flamethrower, deck minigun & mortar tower!
		b.state_timer -= dt
		flame_surge := (b.state_timer < 0 && b.state_timer > -1.75)
		if b.state_timer <= -1.75 {
			b.state_timer = 4.4 if b.phase == 1 else (3.4 if b.phase == 2 else 2.6)
		}
		min_x := max(g.world.boss_arena_x + 82.0, b.w * 0.5 + 16.0)
		max_x := min(b.home_pos.x + 82.0, f32(g.world.w) * TILE_SIZE - b.w * 0.5 - 16.0)
		if flame_surge {
			b.vel.x = -155.0 if b.phase == 1 else -195.0
			// Blazing napalm flamethrower jet from armored prow!
			if rng_f32(&g.rng_state) < 18.0 * dt {
				prow := b.pos + {-b.w * 0.48, 4}
				spawn_particle(g, .Fire, prow, {rng_range(&g.rng_state, -310, -160), rng_range(&g.rng_state, -55, 35)}, rng_range(&g.rng_state, 10, 18), {255, 130, 32, 240}, 0.36)
				spawn_light(g, prow + {-48, 0}, 95, {255, 135, 35, 255}, 0.08)
				// Ignite floor tiles ahead
				ftx, fty := world_to_tile(prow + {rng_range(&g.rng_state, -95, -24), 26})
				if world_is_solid(&g.world, ftx, fty) {
					g.world.tiles[fty][ftx].fire_timer = max(g.world.tiles[fty][ftx].fire_timer, 4.0)
					world_mark_tile_fx_active(&g.world, ftx, fty)
				}
			}
			// Burn Bros caught in the prow flame cone!
			if target.pos.x < b.pos.x - 45 && target.pos.x > b.pos.x - 195 && math.abs(target.pos.y - b.pos.y) < 42 {
				if target.invuln_timer <= 0 {
					player_kill(g, target, -1, "ROASTED BY FLAME-BARGE!", .Fire)
				}
			}
		} else {
			desired_x := b.home_pos.x - 110 + math.sin(b.move_t * 0.78) * 145
			b.vel.x = clamp((desired_x - b.pos.x) * 2.0, -105, 105)
		}
		b.pos.x = clamp(b.pos.x + b.vel.x * dt, min_x, max_x)

		// Part 0: Deck Rotary Minigun
		if b.parts[0].alive {
			b.parts[0].fire_cd -= dt
			if b.parts[0].fire_cd <= 0 {
				b.parts[0].fire_cd = 0.25 if b.phase == 1 else 0.16
				pp := b.pos + b.parts[0].offset + {-18, 0}
				dir := target.pos - pp
				d := max(math.hypot(dir.x, dir.y), 1)
				spawn_projectile(g, .Enemy_Bullet, -1, pp, dir * (505 / d), 15, 1.9)
				spawn_vfx_burst(g, .Minigun_Flash, pp, 24, 30, 0.08, -1, 0, {}, true)
				audio_play_at(g, pp, .Turret_Fire, 0.94, 0.80)
			}
		}
		// Part 1: Twin Napalm Mortar Tower
		if b.parts[1].alive {
			b.parts[1].fire_cd -= dt
			if b.parts[1].fire_cd <= 0 {
				b.parts[1].fire_cd = 2.4 if b.phase == 1 else 1.6
				pp := b.pos + b.parts[1].offset + {-6, -12}
				cnt := 2 if b.phase >= 2 else 1
				for s in 0 ..< cnt {
					lead_x := target.pos.x + f32(s) * 70.0 - 25.0
					vx := clamp((lead_x - pp.x) * 0.95, -430, -100)
					spawn_projectile(g, .Enemy_Shell, -1, pp, {vx, -370 - f32(s) * 40}, 65, 2.8)
				}
				spawn_light(g, pp, 90, {255, 155, 45, 255}, 0.14)
				audio_play(.Bazooka, 0.88)
			}
		}
		if b.attack_cd <= 0 {
			b.attack_cd = 5.4 if b.phase == 2 else 4.0
			if b.phase >= 2 {
				ekind := Enemy_Kind.Kamikaze if rng_f32(&g.rng_state) < 0.45 else Enemy_Kind.Mook
				e := spawn_enemy(g, ekind, b.pos + {62, 6})
				if e != nil { enemy_alert(g, e, target.pos) }
			} else if !b.parts[0].alive && !b.parts[1].alive {
				spawn_projectile(g, .Enemy_Shell, -1, b.pos + {-50, -12}, {-360, -140}, 62, 2.2)
				audio_play(.Bazooka, 0.85)
			}
		}

	case .Goliath_Railcannon:
		// Act 4 Lv.5 Mini-Boss: SIEGE RAIL-CANNON "GOLIATH"!
		// Volcanic armored railgun crawler with laser-sighted hypervelocity rail blasts & flak turret!
		desired_x := b.home_pos.x - 95 + math.sin(b.move_t * 0.58) * 125
		b.vel.x = clamp((desired_x - b.pos.x) * 1.7, -85, 85)
		min_x := max(g.world.boss_arena_x + 86.0, b.w * 0.5 + 16.0)
		max_x := min(b.home_pos.x + 84.0, f32(g.world.w) * TILE_SIZE - b.w * 0.5 - 16.0)
		b.pos.x = clamp(b.pos.x + b.vel.x * dt, min_x, max_x)

		// Main Hypervelocity Railgun Charge & Devastating Blast!
		rail_rate: f32 = 0.42 if b.phase == 1 else (0.58 if b.phase == 2 else 0.76)
		if !b.parts[1].alive { rail_rate *= 0.65 } // Destroying Rail Capacitor slows charge!
		b.laser_charge += dt * rail_rate
		muzzle := b.pos + {-72, -26}
		// Lock onto player until 82% charge so player can dodge the final shot!
		if b.laser_charge < 0.82 {
			b.laser_angle = math.atan2(target.pos.y - muzzle.y, target.pos.x - muzzle.x)
		}
		if b.laser_charge >= 1.0 {
			b.laser_charge = 0
			dir := Vec2{math.cos(b.laser_angle), math.sin(b.laser_angle)}
			slugs := 3 if b.phase == 1 else (5 if b.phase == 2 else 6)
			for s in 0 ..< slugs {
				spawn_projectile(g, .Boss_Missile, -1, muzzle + dir * f32(s) * 16.0, dir * 640.0, 82, 1.8)
			}
			spawn_light(g, muzzle, 140, {255, 75, 65, 255}, 0.20)
			spawn_vfx_burst(g, .Plasma_Core_Burst, muzzle, 44, 78, 0.22, -1, 0, {}, true)
			add_camera_shake(g, 11.5)
			audio_play(.Exp_Heavy, 0.96)
		}

		// Part 0: Top AA Flak Turret
		if b.parts[0].alive {
			b.parts[0].fire_cd -= dt
			if b.parts[0].fire_cd <= 0 {
				b.parts[0].fire_cd = 0.26 if b.phase == 1 else 0.17
				pp := b.pos + b.parts[0].offset + {-14, 0}
				dir := target.pos - pp
				d := max(math.hypot(dir.x, dir.y), 1)
				spawn_projectile(g, .Enemy_Bullet, -1, pp, dir * (540 / d), 16, 2.0)
				spawn_vfx_burst(g, .Minigun_Flash, pp, 24, 32, 0.08, -1, 0, {}, true)
				audio_play_at(g, pp, .Turret_Fire, 0.88, 0.82)
			}
		}
		// Part 1: Plasma Capacitor Volley + Citadel Guard Drops
		if b.attack_cd <= 0 {
			b.attack_cd = 5.2 if b.phase == 1 else (4.0 if b.phase == 2 else 3.2)
			if b.parts[1].alive {
				pp := b.pos + b.parts[1].offset
				for s in -1 ..= 1 {
					spawn_projectile(g, .Enemy_Shell, -1, pp, {-260 - f32(s) * 65, -370}, 68, 2.6)
				}
				audio_play(.Bazooka, 0.92)
			}
			if b.phase >= 2 {
				ekind := Enemy_Kind.Kamikaze if rng_f32(&g.rng_state) < 0.5 else Enemy_Kind.Heavy
				e := spawn_enemy(g, ekind, b.pos + {64, 12})
				if e != nil { enemy_alert(g, e, target.pos) }
			}
		}

	case .None:
	}
}

@(private="file")
boss_apply_gravity :: proc(g: ^Game_State, b: ^Boss, dt: f32) {
	hh := b.h * 0.5
	hw := b.w * 0.42
	b.vel.y = min(b.vel.y + GRAVITY * dt, MAX_FALL_SPEED)
	b.pos.y += b.vel.y * dt

	min_tx := i32(math.floor((b.pos.x - hw) / TILE_SIZE))
	max_tx := i32(math.floor((b.pos.x + hw) / TILE_SIZE))
	by := i32(math.floor((b.pos.y + hh) / TILE_SIZE))

	landed := false
	for tx := min_tx; tx <= max_tx; tx += 1 {
		if world_is_solid(&g.world, tx, by) {
			landed = true
			break
		}
	}
	if landed {
		if b.vel.y > 220 {
			add_camera_shake(g, 9.0)
			audio_play_at(g, b.pos, .Prop_Boulder_Crash, 0.85, 0.9)
		}
		b.pos.y = f32(by) * TILE_SIZE - hh - 0.01
		b.vel.y = 0
	}
	if b.pos.y > f32(g.world.h - 1) * TILE_SIZE {
		b.hp = 0
		boss_check_death(g, -1)
	}
}

// ============================================================================
// Evacuation Helicopter & Exploding Bridge Finale!
// ============================================================================
summon_evac_chopper :: proc(g: ^Game_State) {
	if g.chopper.summoned { return }
	g.chopper.active = true
	g.chopper.summoned = true
	audio_play(.Siren, 1.0)
	audio_play_vo(.Ann_Chopper_Inbound, .Announcer_Critical)
	set_banner(g, "GO! GO! GO! GET TO THE CHOPPER!", {255, 225, 65, 255}, 3.6)
}

chopper_update :: proc(g: ^Game_State, dt: f32) {
	c := &g.chopper
	if !c.active { return }

	c.rotor_angle += dt * 32.0

	if !c.arrived {
		diff := c.target_pos - c.pos
		d := math.hypot(diff.x, diff.y)
		if d < 8 {
			c.pos = c.target_pos
			c.arrived = true
		} else {
			c.pos += diff * min(1.0, dt * 2.4)
		}
	} else if !c.departing {
		// Hover & drop rope ladder!
		c.pos.y = c.target_pos.y + math.sin(g.mission_timer * 3.0) * 6.0
		c.ladder_len = min(145.0, c.ladder_len + dt * 260.0)

		// Exploding bridge cascade once any player reaches the bridge!
		bridge_start_x := f32(c.bridge_start_tx) * TILE_SIZE - 24
		triggered := false
		for slot in 0 ..< MAX_PLAYERS {
			pl := &g.players[slot]
			if pl.active && pl.alive && pl.pos.x >= bridge_start_x {
				triggered = true
				break
			}
		}
		if triggered && c.bridge_explode_tx <= c.bridge_end_tx {
			c.bridge_explode_t -= dt
			if c.bridge_explode_t <= 0 {
				c.bridge_explode_t = 0.28
				epos := tile_to_center(c.bridge_explode_tx, c.bridge_y)
				create_explosion(g, epos + {0, 12}, 52, 85, -1, true)
				c.bridge_explode_tx += 1
			}
		}
	} else {
		// Depart into the sunset with giant explosions below!
		c.pos.x += 260 * dt
		c.pos.y -= 175 * dt
		c.depart_timer -= dt
		if rng_f32(&g.rng_state) < 0.25 {
			bg := Vec2{g.world.evac_x - rng_range(&g.rng_state, 60, 420), g.world.evac_y + rng_range(&g.rng_state, -40, 20)}
			create_explosion(g, bg, 95, 10, -1, true)
		}
		if c.depart_timer <= 0 {
			g.time_scale = 1.0
			record_mission_victory(g)
			if g.mode == .Solo_Campaign && g.mission_idx == SOLO_LEVEL_COUNT - 1 {
				// Beating the Final Boss (4-10 OMEGA-MECH DREADNOUGHT) triggers the Grand Campaign Epilogue!
				story_cutscene_start(g, SOLO_LEVEL_COUNT, .Mission_Complete)
			} else {
				g.screen = .Mission_Complete
			}
		}
	}
}
