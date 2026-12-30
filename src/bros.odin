package main

import "core:math"
import rl "vendor:raylib"

// ============================================================================
// 6 Bros — Movement, Wall Climbing, Ledge Mantling, Weapons, Specials & Melee
// ============================================================================

pick_random_bro :: proc(g: ^Game_State) -> Bro_Kind {
	return Bro_Kind(rng_int(&g.rng_state, 0, i32(BRO_COUNT - 1)))
}

pick_different_bro :: proc(g: ^Game_State, cur: Bro_Kind) -> Bro_Kind {
	for _ in 0 ..< 8 {
		cand := pick_random_bro(g)
		if cand != cur { return cand }
	}
	return Bro_Kind((int(cur) + 1) % int(BRO_COUNT))
}

player_apply_bro :: proc(pl: ^Player, bro: Bro_Kind) {
	pl.bro = bro
	spec := BRO_SPECS[bro]
	pl.max_special = spec.max_special
	pl.special_ammo = spec.max_special
	pl.fire_cd = 0.08
	pl.melee_timer = 0
	pl.dash_timer = 0
}

revive_player_at :: proc(g: ^Game_State, pl: ^Player, pos: Vec2, bro: Bro_Kind) {
	pl.pos = pos
	pl.net_target_pos = pos
	pl.vel = {0, -80}
	pl.w = 18
	pl.h = 28
	pl.facing = 1
	pl.alive = true
	pl.respawn_timer = 0
	pl.invuln_timer = 1.6
	pl.on_ground = false
	pl.on_ladder = false
	pl.on_wall = 0
	pl.air_jumps_left = 1
	pl.djump_timer = 0
	pl.on_fire_timer = 0
	pl.cryo_slow_timer = 0
	pl.boarded_chopper = false
	player_apply_bro(pl, bro)
	for i in 0 ..< len(pl.bandana) {
		pl.bandana[i] = pos + {0, -10}
	}
}

player_kill :: proc(g: ^Game_State, pl: ^Player, attacker: i8, reason: string = "BRO DOWN!", death_kind: Death_Kind = .Standard) {
	if !pl.alive || pl.boarded_chopper { return }
	if g.debug.god_mode && pl.slot == g.local_slot { return }
	if pl.invuln_timer > 0 { return }

	pl.alive = false
	pl.deaths += 1
	pl.respawn_timer = 1.35
	g.stats.total_deaths += 1

	// Track Friendly Fire!
	is_ff := attacker >= 0 && int(attacker) < MAX_PLAYERS && u8(attacker) != pl.slot
	if is_ff {
		g.players[attacker].ff_kills += 1
		g.stats.ff_kills += 1
		g.save.total_ff_kills += 1
		achievement_unlock(g, .Friendly_Fire_MVP)
		spawn_float_text(g, pl.pos + {0, -34}, "FRIENDLY FIRE!!", {255, 70, 90, 255}, 1.35)
		set_banner(g, "FRIENDLY FIRE! WATCH YOUR AIM!", {255, 75, 75, 255}, 1.8)
	} else {
		spawn_float_text(g, pl.pos + {0, -28}, reason, {255, 95, 80, 255}, 1.15)
	}

	audio_play(.Hit_Flesh, 0.82, 1.0)
	audio_play_bro_death(pl.bro, is_ff)
	add_camera_shake(g, 11.0)
	g.hitstop_timer = 0.045
	world_splatter_blood(g, pl.pos, 48)
	spawn_death_anim(g, pl.pos + {0, pl.h * 0.5}, pl.facing, death_kind, 1.05, true)
	spawn_blood_gibs(g, pl.pos, pl.vel * 0.4 + {0, -160}, BRO_SPECS[pl.bro].outfit_color, true, death_kind)
}

players_update :: proc(g: ^Game_State, dt: f32) {
	alive_count := 0
	active_count := 0
	boarded_count := 0

	for slot in 0 ..< MAX_PLAYERS {
		pl := &g.players[slot]
		if !pl.active { continue }
		active_count += 1

		if pl.boarded_chopper {
			boarded_count += 1
			alive_count += 1
			pl.pos = g.chopper.pos + {f32(slot - 1) * 10, 14}
			continue
		}

		if !pl.alive {
			pl.respawn_timer -= dt
			if pl.respawn_timer <= 0 && g.lives > 0 {
				g.lives -= 1
				revive_player_at(g, pl, g.world.checkpoint, pick_different_bro(g, pl.bro))
				spec := BRO_SPECS[pl.bro]
				spawn_float_text(g, pl.pos + {0, -36}, spec.name, {255, 235, 80, 255}, 1.2)
				if pl.slot == g.local_slot {
					set_banner(g, spec.name, {255, 225, 75, 255}, 1.4)
					audio_play_bro_rescue(pl.bro, false)
				}
			}
			continue
		}

		alive_count += 1
		player_update_single(g, pl, dt)
	}

	// Check mission failure (all players dead & no lives left)
	if active_count > 0 && alive_count == 0 && g.lives <= 0 && g.screen == .Playing {
		g.screen = .Mission_Failed
		set_banner(g, "ALL BROS DOWN!", {255, 55, 55, 255}, 4.0)
		audio_play_vo(.Ann_All_Bros_Down, .Announcer_Critical)
	}
	// Check if everyone alive boarded the chopper!
	if g.chopper.arrived && boarded_count > 0 && boarded_count >= alive_count && !g.chopper.departing {
		g.chopper.departing = true
		g.chopper.depart_timer = 1.9
		g.slowmo_timer = 1.5
		g.time_scale = 0.42
		audio_set_music_track(.Victory)
		audio_play_vo(.Ann_Mission_Accomplished, .Announcer_Critical)
		set_banner(g, "MISSION ACCOMPLISHED!", {255, 235, 75, 255}, 3.5)
	}
}

player_update_single :: proc(g: ^Game_State, pl: ^Player, dt: f32) {
	inp := pl.input
	spec := BRO_SPECS[pl.bro]

	if pl.invuln_timer > 0 { pl.invuln_timer = max(0, pl.invuln_timer - dt) }
	if pl.fire_cd > 0      { pl.fire_cd = max(0, pl.fire_cd - dt) }
	if pl.melee_cd > 0     { pl.melee_cd = max(0, pl.melee_cd - dt) }
	if pl.melee_timer > 0    { pl.melee_timer = max(0, pl.melee_timer - dt) }
	if pl.special_anim_t > 0 { pl.special_anim_t = max(0, pl.special_anim_t - dt) }
	if pl.taunt_timer > 0    { pl.taunt_timer = max(0, pl.taunt_timer - dt) }
	if pl.djump_timer > 0    { pl.djump_timer = max(0, pl.djump_timer - dt) }
	if pl.cryo_slow_timer > 0 {
		pl.cryo_slow_timer = max(0, pl.cryo_slow_timer - dt)
		if rng_f32(&g.rng_state) < 0.28 {
			spawn_particle(g, .Spark, pl.pos + {rng_range(&g.rng_state, -9, 9), rng_range(&g.rng_state, -12, 10)}, {rng_range(&g.rng_state, -20, 20), 25}, 3.5, {140, 230, 255, 220}, 0.25)
		}
	}
	if pl.recoil > 0         { pl.recoil = max(0, pl.recoil - dt * 11.0) }
	pl.crouching = pl.on_ground && !pl.on_ladder && inp.move_y > 0 && math.abs(pl.vel.x) < 40

	// Burning player hazard!
	if pl.on_fire_timer > 0 {
		pl.on_fire_timer -= dt
		if rng_f32(&g.rng_state) < 0.4 {
			spawn_particle(g, .Fire, pl.pos + {rng_range(&g.rng_state, -8, 8), -8}, {0, -80}, 8, {255, 130, 30, 255}, 0.25)
		}
		if pl.on_fire_timer <= 0 {
			player_kill(g, pl, -1, "CRISPY BRO!", .Fire)
			return
		}
	}

	if inp.taunt_pressed && pl.taunt_timer <= 0 {
		pl.taunt_timer = 0.8
		spawn_float_text(g, pl.pos + {0, -34}, "FREEDOM!!", {255, 225, 65, 255}, 1.15)
		spawn_vfx_burst(g, .Freedom_Rescue_Aura, pl.pos + {0, -6}, 46, 86, 0.42, 1.0, 0, {0, -14}, true)
		audio_play_bro_taunt(pl.bro)
	}

	// Facing (strictly horizontal arcade run-and-gun aiming)
	if inp.move_x != 0 && pl.dash_timer <= 0 {
		pl.facing = f32(inp.move_x)
	}

	// The Brode Phantom Dash!
	if pl.dash_timer > 0 {
		pl.dash_timer -= dt
		pl.vel = pl.dash_dir * 760.0
		pl.invuln_timer = max(pl.invuln_timer, 0.14)
		spawn_particle(g, .Spark, pl.pos, -pl.dash_dir * 80 + {rng_range(&g.rng_state, -40, 40), rng_range(&g.rng_state, -40, 40)},
			5, {200, 240, 255, 255}, 0.18)

		// Slice through enemies, props, and destructible walls on the way!
		front := pl.pos + pl.dash_dir * 18
		tx, ty := world_to_tile(front)
		world_damage_tile(g, tx, ty, 38, i8(pl.slot), false)
		world_damage_tile(g, tx, ty - 1, 38, i8(pl.slot), false)
		melee_hit_check(g, pl, pl.pos + pl.dash_dir * 10, 36, 95, true)

		pl.pos += pl.vel * dt
		// Invisible screen-edge boundaries (no ugly steel walls!)
		pl.pos.x = clamp(pl.pos.x, pl.w * 0.5 + 4.0, f32(g.world.w) * TILE_SIZE - pl.w * 0.5 - 4.0)
		pl.pos.y = clamp(pl.pos.y, TILE_SIZE, f32(g.world.h - 2) * TILE_SIZE)
		update_bandana(pl, dt)
		return
	}

	// Check ladder overlap
	ctx, cty := world_to_tile(pl.pos)
	near_ladder := world_is_ladder(&g.world, ctx, cty) || world_is_ladder(&g.world, ctx, cty + 1)
	if near_ladder && inp.move_y != 0 {
		pl.on_ladder = true
	}
	if !near_ladder {
		pl.on_ladder = false
	}

	// Jump buffering & coyote time
	if inp.jump_pressed {
		pl.jump_buffer = 0.12
	} else if pl.jump_buffer > 0 {
		pl.jump_buffer -= dt
	}

	if pl.on_ground {
		pl.coyote_timer = 0.10
		pl.air_jumps_left = 1
		pl.djump_timer = 0
	} else if pl.coyote_timer > 0 {
		pl.coyote_timer -= dt
	}

	if pl.on_ladder {
		pl.air_jumps_left = 1
		pl.djump_timer = 0
		pl.vel.x = f32(inp.move_x) * (spec.move_speed * 0.65)
		pl.vel.y = f32(inp.move_y) * 195.0
		if pl.jump_buffer > 0 {
			pl.on_ladder = false
			pl.vel.y = -410
			pl.jump_buffer = 0
		}
	} else {
		// Horizontal movement (slowed to 52% while chilled by Act 2 Cryo enemies!)
		spd_mult: f32 = 0.52 if pl.cryo_slow_timer > 0 else 1.0
		target_vx := f32(inp.move_x) * spec.move_speed * spd_mult
		accel: f32 = 2400.0 if pl.on_ground else 1500.0
		if pl.vel.x < target_vx {
			pl.vel.x = min(target_vx, pl.vel.x + accel * dt)
		} else if pl.vel.x > target_vx {
			pl.vel.x = max(target_vx, pl.vel.x - accel * dt)
		}

		// Wall detection (classic arcade wall climb & wall jump!)
		pl.on_wall = 0
		if !pl.on_ground {
			lx, ly := world_to_tile(pl.pos + {-pl.w * 0.5 - 3, 0})
			rx, ry := world_to_tile(pl.pos + { pl.w * 0.5 + 3, 0})
			if world_is_solid(&g.world, lx, ly) && inp.move_x < 0 { pl.on_wall = -1 }
			if world_is_solid(&g.world, rx, ry) && inp.move_x > 0 { pl.on_wall =  1 }
		}

		// Wall climb / slide
		if pl.on_wall != 0 {
			pl.air_jumps_left = 1
			pl.djump_timer = 0
			if inp.move_y < 0 {
				// Climb up vertical wall to escape craters!
				pl.vel.y = -175.0
			} else if pl.vel.y > 95.0 {
				pl.vel.y = 95.0
			}
			// Auto ledge-mantle when reaching the top of a wall!
			wall_tx := i32(math.floor((pl.pos.x + f32(pl.on_wall) * (pl.w * 0.5 + 4)) / TILE_SIZE))
			head_ty := i32(math.floor((pl.pos.y - pl.h * 0.5) / TILE_SIZE))
			if !world_is_solid(&g.world, wall_tx, head_ty) && world_is_solid(&g.world, wall_tx, head_ty + 1) && (inp.move_y < 0 || inp.jump_held) {
				pl.vel.y = -280
				pl.pos.y -= 6
			}
		}

		// Gravity
		pl.vel.y = min(pl.vel.y + GRAVITY * dt, MAX_FALL_SPEED)

		// Jump (ground / coyote / wall jump / hilarious double jump / drop through bridge)
		if pl.jump_buffer > 0 {
			if pl.on_ground && inp.move_y > 0 {
				// Drop down through bridge!
				ftx, fty := world_to_tile(pl.pos + {0, pl.h * 0.5 + 2})
				if world_is_bridge(&g.world, ftx, fty) {
					pl.pos.y += 6
					pl.on_ground = false
					pl.jump_buffer = 0
				}
			}
			if pl.jump_buffer > 0 {
				if pl.coyote_timer > 0 {
					pl.vel.y = -455.0
					pl.on_ground = false
					pl.coyote_timer = 0
					pl.jump_buffer = 0
					spawn_vfx_burst(g, .Landing_Dust, pl.pos + {0, pl.h * 0.5}, 22, 42, 0.22, pl.facing, 0, {0, -10}, false)
				} else if pl.on_wall != 0 {
					// Crisp wall jump!
					pl.vel.y = -435.0
					pl.vel.x = -f32(pl.on_wall) * 290.0
					pl.facing = -f32(pl.on_wall)
					pl.air_jumps_left = 1
					pl.djump_timer = 0
					pl.jump_buffer = 0
				} else if pl.air_jumps_left > 0 {
					// HILARIOUS MID-AIR DOUBLE JUMP!
					pl.air_jumps_left -= 1
					pl.vel.y = -430.0
					if inp.move_x != 0 {
						pl.vel.x = f32(inp.move_x) * max(math.abs(pl.vel.x), spec.move_speed * 0.92)
					}
					pl.djump_timer = 0.56
					pl.jump_buffer = 0
					// Comedic puff ring + flying stars + snappy double-jump sound!
					feet := pl.pos + {0, pl.h * 0.5}
					spawn_vfx_burst(g, .Landing_Dust, feet, 32, 64, 0.30, pl.facing, 0, {0, 12}, false)
					spawn_vfx_burst(g, .Hitstop_Starburst, feet, 18, 44, 0.24, pl.facing, rng_range(&g.rng_state, -25, 25), {0, 6}, true)
					for _ in 0 ..< 6 {
						spawn_particle(g, .Spark, feet, {rng_range(&g.rng_state, -135, 135), rng_range(&g.rng_state, 20, 110)},
							4.5, {255, 232, 86, 255}, 0.26)
					}
					audio_play_at(g, pl.pos, .Katana, 1.72, 0.65)
					audio_play_at(g, pl.pos, .Menu_Move, 1.55, 0.72)
					quips := [6]string{"YEEHAW!", "BOING!", "WOO-HOO!", "FLIPPIN' FREE!", "AIR BRO!", "WHOA!!"}
					q := quips[rng_int(&g.rng_state, 0, 5)]
					spawn_float_text(g, pl.pos + {0, -28}, q, {255, 234, 96, 255}, 0.72)
				}
			}
		}

		// Variable jump height cut
		if !inp.jump_held && pl.vel.y < -170 {
			pl.vel.y *= 0.72
		}
	}

	// Move & collide against destructible tile world
	move_and_collide_actor(g, &pl.pos, &pl.vel, pl.w, pl.h, &pl.on_ground, inp.move_y > 0, dt)
	if pl.on_ground {
		pl.air_jumps_left = 1
		pl.djump_timer = 0
	}

	// Hazard check: fell off bottom of map or touched spikes
	if pl.pos.y > f32(g.world.h - 1) * TILE_SIZE {
		player_kill(g, pl, -1, "FELL INTO ABYSS!")
		return
	}
	stx, sty := world_to_tile(pl.pos + {0, pl.h * 0.4})
	if world_get_tile(&g.world, stx, sty) == .Spikes {
		player_kill(g, pl, -1, "IMPALED!")
		return
	}

	// Weapons & Abilities
	if inp.fire_held && pl.fire_cd <= 0 {
		player_primary_fire(g, pl)
	}
	if inp.special_pressed && pl.special_ammo > 0 {
		player_special_fire(g, pl)
	}
	if inp.melee_pressed && pl.melee_cd <= 0 {
		player_melee(g, pl)
	}

	// Sustained chainsaw hitbox while Ash's melee is active
	if pl.bro == .Ash && pl.melee_timer > 0 {
		tip := pl.pos + {pl.facing * 24, 0}
		tx, ty := world_to_tile(tip)
		world_damage_tile(g, tx, ty, 85 * dt, i8(pl.slot), false)
		melee_hit_check(g, pl, tip, 28, 120 * dt * 5.0, false)
		if rng_f32(&g.rng_state) < 0.45 {
			spawn_particle(g, .Spark, tip, {-pl.facing * rng_range(&g.rng_state, 60, 160), rng_range(&g.rng_state, -90, 20)},
				3.5, {255, 220, 90, 255}, 0.16)
		}
	}

	// Board Evacuation Chopper ladder!
	if g.chopper.arrived && !g.chopper.departing {
		ladder_top := g.chopper.pos + {0, 18}
		ladder_bot := ladder_top + {0, g.chopper.ladder_len}
		if math.abs(pl.pos.x - ladder_top.x) < 30 && pl.pos.y >= ladder_top.y - 10 && pl.pos.y <= ladder_bot.y + 18 {
			pl.boarded_chopper = true
			spawn_float_text(g, pl.pos + {0, -32}, "BOARDED!", {90, 255, 130, 255}, 1.2)
			audio_play(.Checkpoint, 1.1)
		}
	}

	// Animation cycle
	if pl.on_ground && math.abs(pl.vel.x) > 15 {
		pl.anim_t += dt * (math.abs(pl.vel.x) / 36.0)
	} else if pl.on_ladder && math.abs(pl.vel.y) > 10 {
		pl.anim_t += dt * 7.0
	} else {
		pl.anim_t += dt * 1.5
	}

	update_bandana(pl, dt)
}

update_bandana :: proc(pl: ^Player, dt: f32) {
	anchor := pl.pos + {-pl.facing * 4, -10}
	pl.bandana[0] = anchor
	seg_len: f32 = 4.2
	for i in 1 ..< len(pl.bandana) {
		// Trailing wind behind facing direction + mild flutter
		wind := Vec2{-pl.facing * 55.0 - pl.vel.x * 0.25, 35.0 + math.sin(pl.anim_t * 3.0 + f32(i) * 0.9) * 32.0}
		pl.bandana[i] += wind * dt
		diff := pl.bandana[i] - pl.bandana[i - 1]
		d := math.hypot(diff.x, diff.y)
		if d > 0.001 {
			pl.bandana[i] = pl.bandana[i - 1] + diff * (seg_len / d)
		}
	}
}

player_primary_fire :: proc(g: ^Game_State, pl: ^Player) {
	spec := BRO_SPECS[pl.bro]
	pl.fire_cd = spec.fire_rate
	pl.recoil = 1.0
	pl.fire_shot_count += 1
	critters_panic_in_radius(g, pl.pos, 320.0)
	muzzle := pl.pos + {pl.facing * 20, 4 if pl.crouching else -2}

	switch pl.bro {
	case .Rambro:
		// Heavy M60 machine gun with slight heroic spread + brass shell casings!
		spread := rng_range(&g.rng_state, -0.065, 0.065)
		dir := Vec2{pl.facing * math.cos(spread), math.sin(spread)}
		spawn_projectile(g, .Bullet, i8(pl.slot), muzzle, dir * 790, 14, 1.1)
		spawn_light(g, muzzle, 56, {255, 220, 110, 255}, 0.06)
		spawn_vfx_burst(g, .M60_Muzzle, muzzle + {pl.facing * 8, 0}, 28, 34, 0.075, pl.facing, rng_range(&g.rng_state, -8, 8), {}, true)
		spawn_particle(g, .Muzzle, muzzle, {pl.facing * 40, 0}, 9, {255, 240, 140, 255}, 0.05)
		spawn_particle(g, .Shell_Casing, pl.pos + {pl.facing * 4, -5},
			{-pl.facing * rng_range(&g.rng_state, 65, 130), rng_range(&g.rng_state, -160, -90)},
			3.5, {245, 200, 75, 255}, 0.6)
		pl.vel.x -= pl.facing * 18
		audio_play(.MG_Shot, rng_range(&g.rng_state, 0.94, 1.06))
		alert_enemies_in_radius(g, pl.pos, 320)

	case .Commando:
		// M202 Bazooka — huge explosion + recoil kickback!
		spawn_projectile(g, .Rocket, i8(pl.slot), muzzle, {pl.facing * 520, 0}, 95, 2.2)
		spawn_light(g, muzzle, 90, {255, 170, 60, 255}, 0.10)
		spawn_vfx_burst(g, .Bazooka_Backblast, pl.pos + {-pl.facing * 20, -4}, 40, 58, 0.22, -pl.facing, 0, {-pl.facing * 50, 0})
		// Backblast smoke!
		for _ in 0 ..< 6 {
			spawn_particle(g, .Smoke, pl.pos + {-pl.facing * 14, -2},
				{-pl.facing * rng_range(&g.rng_state, 80, 180), rng_range(&g.rng_state, -40, 40)},
				rng_range(&g.rng_state, 8, 14), {180, 180, 185, 200}, 0.4)
		}
		pl.vel.x -= pl.facing * 120
		add_camera_shake(g, 6.0)
		audio_play(.Bazooka, 1.0)
		alert_enemies_in_radius(g, pl.pos, 420)

	case .Brode:
		// Fast Katana Slash that DEFLECTS enemy bullets back at enemies!!
		pl.melee_timer = 0.16
		pl.melee_dur = 0.16
		slash_pos := pl.pos + {pl.facing * 24, -2}
		spawn_vfx_burst(g, .Katana_Slash, slash_pos, 48, 66, 0.16, pl.facing, rng_range(&g.rng_state, -10, 10), {pl.facing * 30, 0}, true)
		audio_play(.Katana, rng_range(&g.rng_state, 0.95, 1.12))
		melee_hit_check(g, pl, slash_pos, 38, 45, true)
		// Deflect enemy projectiles in arc!
		deflected_any := false
		for i in 0 ..< MAX_PROJS {
			pr := &g.projs[i]
			if !pr.active { continue }
			if pr.owner_player == -1 && math.hypot(pr.pos.x - slash_pos.x, pr.pos.y - slash_pos.y) < 44 {
				pr.owner_player = i8(pl.slot)
				pr.deflected = true
				pr.vel = {-pr.vel.x * 1.45, -pr.vel.y * 1.2}
				pr.damage = max(pr.damage * 2.5, 45)
				pr.life = 1.6
				deflected_any = true
				spawn_light(g, pr.pos, 75, {140, 230, 255, 255}, 0.12)
				for _ in 0 ..< 8 {
					spawn_particle(g, .Spark, pr.pos, {rng_range(&g.rng_state, -240, 240), rng_range(&g.rng_state, -240, 240)},
						4, {180, 245, 255, 255}, 0.25)
				}
			}
		}
		if deflected_any {
			g.hitstop_timer = 0.04
			audio_play(.Katana_Deflect, 1.0)
			achievement_unlock(g, .Katana_Master)
			spawn_vfx_burst(g, .Bullet_Deflect, slash_pos, 44, 72, 0.20, pl.facing, 0, {}, true)
			spawn_float_text(g, slash_pos + {0, -24}, "DEFLECT!", {130, 240, 255, 255}, 1.05)
		}

	case .MacBrover:
		// Toss Sticky Dynamite (sticks to walls, enemies, and co-op buddies!)
		pl.special_anim_t = 0.22
		spawn_projectile(g, .Sticky_Dynamite, i8(pl.slot), muzzle, {pl.facing * 390, -210}, 95, 1.55)
		audio_play(.Grenade_Bounce, 1.15)

	case .Ash:
		// Boomstick Heavy Shotgun — 7 pellets ripping terrain & crowds!
		for _ in 0 ..< 7 {
			ang := rng_range(&g.rng_state, -0.22, 0.22)
			spd := rng_range(&g.rng_state, 640, 780)
			dir := Vec2{pl.facing * math.cos(ang), math.sin(ang)}
			spawn_projectile(g, .Shotgun_Pellet, i8(pl.slot), muzzle, dir * spd, 14, 0.34)
		}
		spawn_light(g, muzzle, 95, {255, 200, 90, 255}, 0.09)
		spawn_vfx_burst(g, .Shotgun_Cone, muzzle + {pl.facing * 12, 0}, 38, 56, 0.12, pl.facing, 0, {pl.facing * 45, 0}, true)
		pl.vel.x -= pl.facing * 135
		add_camera_shake(g, 5.5)
		audio_play(.Shotgun, 1.0)
		alert_enemies_in_radius(g, pl.pos, 380)

	case .Snibro:
		// Armor-Piercing Sniper Rifle (pierces 4 enemies + thin walls!)
		pr := spawn_projectile(g, .Sniper_Round, i8(pl.slot), muzzle, {pl.facing * 1450, 0}, 85, 0.9)
		if pr != nil {
			pr.pierce = 5
		}
		spawn_light(g, muzzle, 85, {120, 230, 255, 255}, 0.08)
		spawn_vfx_burst(g, .Sniper_Flash, muzzle + {pl.facing * 12, 0}, 42, 60, 0.12, pl.facing, 0, {}, true)
		pl.vel.x -= pl.facing * 85
		add_camera_shake(g, 4.5)
		audio_play(.Sniper, 1.0)
		alert_enemies_in_radius(g, pl.pos, 460)
	}
}

player_special_fire :: proc(g: ^Game_State, pl: ^Player) {
	pl.special_ammo -= 1
	pl.special_anim_t = 0.28
	muzzle := pl.pos + {pl.facing * 16, -6}

	switch pl.bro {
	case .Rambro:
		// Frag Grenade
		spawn_projectile(g, .Grenade, i8(pl.slot), muzzle, {pl.facing * 350, -240}, 115, 1.45)
		audio_play(.Grenade_Bounce, 1.0)
		audio_play_bro_special(pl.bro)

	case .Commando:
		// 4-Rocket Homing Mini-Rocket Barrage!
		for k in 0 ..< 4 {
			ang := -0.55 + f32(k) * 0.32
			vel := Vec2{pl.facing * math.cos(ang) * 320, math.sin(ang) * 320 - 110}
			spawn_projectile(g, .Homing_Rocket, i8(pl.slot), muzzle, vel, 72, 3.0)
		}
		add_camera_shake(g, 7.0)
		audio_play(.Mini_Rocket, 1.0)
		audio_play_bro_special(pl.bro)

	case .Brode:
		// Phantom Dash-Slash through enemies and walls!
		pl.dash_timer = 0.16
		dy := f32(pl.input.move_y) * 0.45
		d := Vec2{pl.facing, dy}
		l := math.hypot(d.x, d.y)
		pl.dash_dir = d * (1.0 / max(l, 0.001))
		audio_play(.Katana, 0.85)
		audio_play_bro_special(pl.bro)
		spawn_vfx_burst(g, .Phantom_Dash, pl.pos + {pl.facing * 14, -4}, 54, 78, 0.22, pl.facing, 0, pl.dash_dir * 160, true)
		spawn_light(g, pl.pos, 110, {160, 235, 255, 255}, 0.18)

	case .MacBrover:
		// Bomb Turkey Decoy! Lures nearby enemies then explodes into feathers!
		spawn_projectile(g, .Turkey_Bomb, i8(pl.slot), muzzle, {pl.facing * 240, -200}, 135, 3.4)
		spawn_float_text(g, muzzle + {0, -20}, "GOBBLE BOOM!", {255, 195, 75, 255}, 1.0)
		audio_play(.Turkey_Gobble, 1.0)
		audio_play_bro_special(pl.bro)

	case .Ash:
		// Napalm Molotov Cocktail!
		spawn_projectile(g, .Molotov, i8(pl.slot), muzzle, {pl.facing * 360, -240}, 65, 2.2)
		audio_play(.Grenade_Bounce, 0.9)
		audio_play_bro_special(pl.bro)

	case .Snibro:
		// Orbital Airstrike Smoke Flare!
		spawn_projectile(g, .Airstrike_Flare, i8(pl.slot), muzzle, {pl.facing * 310, -210}, 10, 1.25)
		spawn_float_text(g, pl.pos + {0, -34}, "AIRSTRIKE INBOUND!", {255, 90, 75, 255}, 1.15)
		audio_play(.Siren, 0.9, 0.55)
		audio_play_bro_special(pl.bro)
	}
}

player_melee :: proc(g: ^Game_State, pl: ^Player) {
	tip := pl.pos + {pl.facing * 22, -2}

	switch pl.bro {
	case .Rambro, .Snibro:
		pl.melee_timer = 0.18
		pl.melee_dur = 0.18
		pl.melee_cd = 0.25
		spawn_vfx_burst(g, .Knife_Swipe, tip, 34, 48, 0.15, pl.facing, 0, {pl.facing * 25, 0}, true)
		audio_play(.Knife_Throw, 1.0)
		melee_hit_check(g, pl, tip, 30, 48, true)

	case .Commando:
		// Bayonet lunge!
		pl.melee_timer = 0.20
		pl.melee_dur = 0.20
		pl.melee_cd = 0.32
		pl.vel.x += pl.facing * 220
		spawn_vfx_burst(g, .Knife_Swipe, tip + {pl.facing * 8, 0}, 40, 54, 0.16, pl.facing, 0, {pl.facing * 50, 0}, true)
		audio_play(.Katana, 0.95)
		melee_hit_check(g, pl, tip + {pl.facing * 8, 0}, 34, 60, true)

	case .Brode:
		// Throwing Knife!
		pl.melee_timer = 0.16
		pl.melee_dur = 0.16
		pl.melee_cd = 0.22
		spawn_projectile(g, .Throwing_Knife, i8(pl.slot), tip, {pl.facing * 720, -25}, 38, 1.2)
		audio_play(.Knife_Throw, 1.05)

	case .MacBrover:
		// Barrel Toss — launch any nearby explosive prop flying!
		pl.melee_timer = 0.20
		pl.melee_dur = 0.20
		pl.melee_cd = 0.30
		tossed := false
		for i in 0 ..< MAX_PROPS {
			p := &g.props[i]
			if !p.active { continue }
			if (p.kind == .Barrel_Red || p.kind == .Propane_Blue || p.kind == .Oil_Drum || p.kind == .Boulder || p.kind == .Ammo_Stack || p.kind == .Napalm_Can) &&
				math.hypot(p.pos.x - pl.pos.x, p.pos.y - pl.pos.y) < 48 {
				p.vel = {pl.facing * 480, -240}
				p.ignited = true
				p.fuse = 0.9
				tossed = true
				spawn_float_text(g, p.pos + {0, -22}, "TOSS!", {255, 220, 80, 255}, 0.95)
				audio_play(.Bazooka, 0.72, 0.75)
				break
			}
		}
		if !tossed {
			audio_play(.Knife_Throw, 0.85)
			melee_hit_check(g, pl, tip, 32, 42, true)
		}

	case .Ash:
		// Rev Chainsaw! (Seamless loop driven automatically in audio_sync_game_state)
		pl.melee_timer = 0.42
		pl.melee_dur = 0.42
		pl.melee_cd = 0.45
	}
}

melee_hit_check :: proc(g: ^Game_State, pl: ^Player, center: Vec2, radius: f32, dmg: f32, chip_tile: bool) {
	if chip_tile {
		tx, ty := world_to_tile(center)
		world_damage_tile(g, tx, ty, dmg * 0.45, i8(pl.slot), false)
	}

	// Hit enemies, critters & destructible clutter!
	critters_panic_in_radius(g, center, 180.0)
	for di in 0 ..< MAX_DECORS {
		d := &g.decors[di]
		if !d.active || !d.destructible || decor_is_backwall(d.kind) { continue }
		c := decor_center(d)
		if math.hypot(c.x - center.x, c.y - center.y) <= radius + min(d.w, d.h) * 0.35 {
			decor_damage(g, d, dmg * 0.9, pl.facing * 180, false)
		}
	}
	for ci in 0 ..< MAX_CRITTERS {
		c := &g.critters[ci]
		if !c.active { continue }
		if math.hypot(c.pos.x - center.x, (c.pos.y - 10) - center.y) <= radius + 10 {
			critter_damage(g, c, dmg, {pl.facing * 240, -150})
		}
	}
	for i in 0 ..< MAX_ENEMIES {
		e := &g.enemies[i]
		if !e.active { continue }
		if math.hypot(e.pos.x - center.x, e.pos.y - center.y) <= radius + 12 {
			enemy_damage(g, e, dmg, i8(pl.slot), {pl.facing * 260, -140}, .Blade)
		}
	}

	// Hit props (cages, crates, barrels!)
	for i in 0 ..< MAX_PROPS {
		p := &g.props[i]
		if !p.active { continue }
		if math.hypot(p.pos.x - center.x, p.pos.y - center.y) <= radius + 14 {
			prop_damage(g, p, dmg, i8(pl.slot))
		}
	}

	// Hit boss
	if g.boss.active && !g.boss.defeated {
		boss_damage_area(g, center, radius, dmg, i8(pl.slot))
	}

	// Hit mission core
	if g.world.has_core_obj && !g.world.core_dead {
		if math.hypot(g.world.objective_x - center.x, g.world.objective_y - center.y) <= radius + 28 {
			damage_mission_core(g, dmg)
		}
	}

	// FULL FRIENDLY FIRE on melee in Co-op!
	if g.mode == .Coop_Mission {
		for slot in 0 ..< MAX_PLAYERS {
			other := &g.players[slot]
			if !other.active || !other.alive || other.slot == pl.slot { continue }
			if math.hypot(other.pos.x - center.x, other.pos.y - center.y) <= radius {
				player_kill(g, other, i8(pl.slot), "FRIENDLY SLICE!", .Blade)
			}
		}
	}
}

// ============================================================================
// Shared Tile-Grid Axis-Separated Collision Solver (used by Bros & Enemies)
// ============================================================================
move_and_collide_actor :: proc(g: ^Game_State, pos: ^Vec2, vel: ^Vec2, w, h: f32, on_ground: ^bool, drop_through: bool, dt: f32) {
	hw := w * 0.5
	hh := h * 0.5

	// Horizontal step + invisible world-edge walls (feels like arcade screen boundaries!)
	pos.x += vel.x * dt
	min_x := hw + 4.0
	max_x := f32(g.world.w) * TILE_SIZE - hw - 4.0
	if pos.x < min_x {
		pos.x = min_x
		vel.x = 0
	} else if pos.x > max_x {
		pos.x = max_x
		vel.x = 0
	}

	min_ty := i32(math.floor((pos.y - hh + 2) / TILE_SIZE))
	max_ty := i32(math.floor((pos.y + hh - 2) / TILE_SIZE))

	if vel.x > 0 {
		rx := i32(math.floor((pos.x + hw) / TILE_SIZE))
		for ty := min_ty; ty <= max_ty; ty += 1 {
			if world_is_solid(&g.world, rx, ty) {
				pos.x = f32(rx) * TILE_SIZE - hw - 0.01
				vel.x = 0
				break
			}
		}
	} else if vel.x < 0 {
		lx := i32(math.floor((pos.x - hw) / TILE_SIZE))
		for ty := min_ty; ty <= max_ty; ty += 1 {
			if world_is_solid(&g.world, lx, ty) {
				pos.x = f32(lx + 1) * TILE_SIZE + hw + 0.01
				vel.x = 0
				break
			}
		}
	}

	// Vertical step
	prev_bottom := pos.y + hh
	pos.y += vel.y * dt
	on_ground^ = false

	min_tx := i32(math.floor((pos.x - hw + 2) / TILE_SIZE))
	max_tx := i32(math.floor((pos.x + hw - 2) / TILE_SIZE))

	if vel.y >= 0 {
		by := i32(math.floor((pos.y + hh) / TILE_SIZE))
		for tx := min_tx; tx <= max_tx; tx += 1 {
			if world_is_solid(&g.world, tx, by) {
				pos.y = f32(by) * TILE_SIZE - hh - 0.01
				vel.y = 0
				on_ground^ = true
				break
			}
			// One-way bridge check
			if !drop_through && world_is_bridge(&g.world, tx, by) {
				tile_top := f32(by) * TILE_SIZE
				if prev_bottom <= tile_top + 6.0 {
					pos.y = tile_top - hh - 0.01
					vel.y = 0
					on_ground^ = true
					break
				}
			}
		}
	} else if vel.y < 0 {
		ty := i32(math.floor((pos.y - hh) / TILE_SIZE))
		for tx := min_tx; tx <= max_tx; tx += 1 {
			if world_is_solid(&g.world, tx, ty) {
				pos.y = f32(ty + 1) * TILE_SIZE + hh + 0.01
				vel.y = 0
				break
			}
		}
	}
}
