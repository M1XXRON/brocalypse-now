package main

import "core:fmt"
import "core:math"
import rl "vendor:raylib"

// ============================================================================
// 6 HEROIC 2K HI-BIT BROS (144x144) WITH DYNAMIC MOTION & GROUNDING!
// ============================================================================
render_2k_players :: proc(g: ^Game_State) {
	for slot in 0 ..< MAX_PLAYERS {
		pl := &g.players[slot]
		if !pl.active || !pl.alive || pl.boarded_chopper { continue }

		spec := BRO_SPECS[pl.bro]
		p := pl.pos
		feet_y := p.y + pl.h * 0.5
		_ = spec

		// Snibro crisp crimson laser sight
		if pl.bro == .Snibro {
			ly := p.y + (2 if pl.crouching else -6)
			rl.DrawLineEx({p.x + pl.facing * 24, ly}, {p.x + pl.facing * 280, ly}, 1.5, {255, 42, 42, 130})
		}

		tint := rl.WHITE
		if pl.cryo_slow_timer > 0 {
			tint = {145, 228, 255, 255}
		}
		if pl.invuln_timer > 0 && (i32(pl.invuln_timer * 18) % 2 == 0) {
			tint.a = 165
		}

		anim_tex := g_sprites.bro_anims[pl.bro]
		if anim_tex.id != 0 {
			draw_grounding_shadow(g, p.x, feet_y, 28.0)

			// Pick crisp frame from 16-frame 2K Hi-Bit animation atlas!
			// 0-1 Idle, 2-7 Run(6f), 8 JumpRise, 9 JumpFall, 10 FunnyDoubleJump,
			// 11 Fire/Recoil, 12 Melee, 13 Special/Throw, 14 Crouch, 15 VictoryFlex/Taunt
			frame: i32 = 0
			base_sz: f32 = 63.0
			sx: f32 = 1.0
			sy: f32 = 1.0
			bob_y: f32 = 0.0
			off_x: f32 = 0.0
			rot: f32 = 0.0
			spin_center := false

			if pl.dash_timer > 0 {
				frame = 13 // Brode Phantom Dash bullet pose!
				sx = 1.12; sy = 0.92
				rot = pl.facing * 5.0
				// Speed afterimages behind dash!
				gsrc := anim_frame_src_rect(frame, pl.facing)
				for k in 1 ..= 2 {
					gp := p - pl.dash_dir * (f32(k) * 14.0)
					gdst := rl.Rectangle{gp.x, gp.y + pl.h * 0.5 + 1.5, base_sz * sx, base_sz * sy}
					rl.DrawTexturePro(anim_tex, gsrc, gdst, {base_sz * sx * 0.5, base_sz * sy * HIBIT_160_BOT_RATIO}, rot, {140, 235, 255, u8(130 - k * 45)})
				}
			} else if pl.djump_timer > 0 {
				// HILARIOUS SIGNATURE DOUBLE-JUMP STUNT + 360 CARTOON FLIP + AFTERIMAGE TRAIL!!
				frame = 10
				spin_center = true
				u := 1.0 - clamp(pl.djump_timer / 0.56, 0.0, 1.0)
				if u < 0.72 {
					sp := u / 0.72
					// Snappy ease-out cartoon front flip!
					eased := 1.0 - math.pow(1.0 - sp, 2.4)
					rot = pl.facing * eased * 360.0
					sx = 1.0 + math.sin(sp * math.PI) * 0.14
					sy = 1.0 - math.sin(sp * math.PI) * 0.10
				} else {
					wob := (u - 0.72) / 0.28
					rot = pl.facing * math.sin(wob * math.TAU * 1.5) * (1.0 - wob) * 16.0
					sx = 1.0 + (1.0 - wob) * 0.08
					sy = 1.0 - (1.0 - wob) * 0.06
				}
				// Comedic glowing flip ghosts!
				gsrc := anim_frame_src_rect(frame, pl.facing)
				for k in 1 ..= 2 {
					grot := rot - pl.facing * f32(k) * 34.0
					gdst := rl.Rectangle{p.x - pl.vel.x * 0.018 * f32(k), p.y - 6.0 - pl.vel.y * 0.018 * f32(k), base_sz * sx, base_sz * sy}
					rl.DrawTexturePro(anim_tex, gsrc, gdst, {base_sz * sx * 0.5, base_sz * sy * 0.5}, grot, {255, 232, 115, u8(125 - k * 42)})
				}
			} else if pl.taunt_timer > 0 {
				frame = 15 // Heroic Victory Flex / Taunt!
				bob_y = -math.abs(math.sin(pl.taunt_timer * 12.0)) * 3.5
				sx = 1.04; sy = 1.04
			} else if pl.melee_timer > 0 {
				frame = 12 // Dedicated Melee Strike!
				off_x += pl.facing * 4.0
				if pl.bro == .Ash {
					bob_y = math.sin(g.mission_timer * 65.0) * 1.2
					draw_vfx_sprite(.Chainsaw_Sparks, p + {pl.facing * 28, -2}, 36, 36, pl.facing, rng_range(&g.rng_state, -20, 20), {255, 235, 150, 235})
				}
			} else if pl.special_anim_t > 0 {
				frame = 13 // Dedicated Special / Throw pose!
			} else if pl.crouching {
				frame = 14 // Dedicated One-Knee Tactical Crouch!
				off_x = -pl.facing * pl.recoil * 2.2
			} else if !pl.on_ground {
				if pl.on_ladder || pl.on_wall != 0 {
					// Alternate climbing leg poses on walls & ladders!
					frame = 8 if (i32(pl.anim_t * 2.2) % 2 == 0) else 4
				} else if pl.vel.y < -40 {
					frame = 8 // Jump Rise!
				} else {
					frame = 9 // Jump Fall!
				}
				if pl.recoil > 0.35 {
					frame = 11 // Mid-air recoil punch!
					off_x = -pl.facing * pl.recoil * 2.5
				}
			} else if math.abs(pl.vel.x) > 15 {
				// Full 6-frame Metal Slug sprint cycle (frames 2..7)!
				run_idx := i32(math.floor(pl.anim_t * 1.9)) % 6
				if run_idx < 0 { run_idx += 6 }
				frame = 2 + run_idx
				off_x = -pl.facing * pl.recoil * 2.0
			} else if pl.recoil > 0.25 {
				frame = 11 // Dedicated Braced Fire / Recoil pose!
				off_x = -pl.facing * pl.recoil * 3.0
			} else {
				// Smooth 2-frame breathing idle (frames 0..1)
				frame = i32(math.floor(g.mission_timer * 2.6 + f32(pl.slot))) % 2
			}

			dw := base_sz * sx
			dh := base_sz * sy
			src := anim_frame_src_rect(frame, pl.facing)
			if spin_center {
				dst := rl.Rectangle{p.x + off_x, p.y - 6.0 + bob_y, dw, dh}
				rl.DrawTexturePro(anim_tex, src, dst, {dw * 0.5, dh * 0.5}, rot, tint)
			} else {
				dst := rl.Rectangle{p.x + off_x, feet_y + 1.5 + bob_y, dw, dh}
				origin := Vec2{dw * 0.5, dh * HIBIT_160_BOT_RATIO}
				rl.DrawTexturePro(anim_tex, src, dst, origin, rot, tint)
			}

			if pl.on_ground && bob_y > -1.5 {
				draw_turf_overlap(g, p.x, feet_y, 26.0)
			}
		} else if g_sprites.bro_models[pl.bro].id != 0 {
			tex := g_sprites.bro_models[pl.bro]
			draw_grounding_shadow(g, p.x, feet_y, 28.0)
			dw: f32 = 56.0
			dh: f32 = 56.0
			src := rl.Rectangle{0, 0, f32(tex.width) * pl.facing, f32(tex.height)}
			dst := rl.Rectangle{p.x, feet_y + 1.5, dw, dh}
			rl.DrawTexturePro(tex, src, dst, {dw * 0.5, dh * HIBIT_144_BOT_RATIO}, 0, tint)
			if pl.on_ground { draw_turf_overlap(g, p.x, feet_y, 26.0) }
		} else {
			// Legacy 22-frame fallback
			src := rl.Rectangle{0, f32(pl.bro) * BRO_FRAME_SZ, BRO_FRAME_SZ * pl.facing, BRO_FRAME_SZ}
			rl.DrawTexturePro(g_sprites.bros, src, {p.x + pl.facing * 10.0, p.y - 17.5, 72, 72}, {36, 36}, 0, tint)
		}

		// The Brode Katana Bullet-Deflect Forcefield Arc
		if pl.bro == .Brode && pl.melee_timer > 0 {
			rl.DrawCircleLines(i32(p.x + pl.facing * 14), i32(p.y - 4), 26, {135, 245, 255, 235})
		}

		// Co-op P1/P2/P3 overhead tactical chevron
		if g.mode == .Coop_Mission {
			mcol := rl.Color{90, 235, 255, 255} if u8(slot) == g.local_slot else rl.Color{255, 224, 72, 255}
			rl.DrawTriangle({p.x - 5, p.y - 48}, {p.x + 5, p.y - 48}, {p.x, p.y - 42}, mcol)
		}
	}
}

// ============================================================================
// 6 2K HI-BIT ENEMIES (144x144) WITH GROUNDING & 2K VFX ALERT ICONS!
// ============================================================================
render_2k_enemies :: proc(g: ^Game_State, vb: Render_View_Bounds) {
	for i in 0 ..< MAX_ENEMIES {
		e := &g.enemies[i]
		if !e.active { continue }
		cull_pad: f32 = 580.0 if (e.kind == .Sniper && e.sniper_charge > 0.05) else 120.0
		if !view_in_bounds(vb, e.pos, cull_pad) {
			g.perf_culled_objs += 1
			continue
		}
		g.perf_drawn_objs += 1
		p := e.pos
		feet_y := p.y + e.h * 0.5

		// Biome-themed Sniper telegraph laser + 2K VFX reticle!
		if e.kind == .Sniper && e.sniper_charge > 0.05 {
			dir := Vec2{math.cos(e.aim_angle), math.sin(e.aim_angle)}
			alpha := u8(90 + e.sniper_charge * 165)
			lcol := rl.Color{255, 36, 36, alpha}
			if g.world.biome == .Mountain { lcol = {95, 225, 255, alpha} }
			if g.world.biome == .Refinery { lcol = {255, 160, 42, alpha} }
			if g.world.biome == .Citadel  { lcol = {245, 70, 255, alpha} }
			rl.DrawLineEx(p + {0, -8}, p + dir * 560, 1.5 + e.sniper_charge * 2.0, lcol)
			draw_vfx_sprite(.Sniper_Laser_Lock, p + dir * 28.0, 24.0, 24.0, 1.0, g.mission_timer * 140.0, lcol)
		}

		tint := rl.Color{255, 140, 140, 255} if e.hit_flash > 0 else rl.WHITE
		anim_tex := g_sprites.biome_enemy_anims[g.world.biome][e.kind]
		if anim_tex.id == 0 { anim_tex = g_sprites.enemy_anims[e.kind] }

		if anim_tex.id != 0 {
			shadow_w: f32 = 28.0
			base_sz: f32 = 63.0
			is_flying_drone := (e.kind == .Dog && g.world.biome == .Refinery)
			switch e.kind {
			case .Heavy:  base_sz = 72.0; shadow_w = 34.0
			case .Dog:    base_sz = 58.0 if is_flying_drone else 54.0; shadow_w = 32.0
			case .Turret: base_sz = 62.0; shadow_w = 40.0
			case .Mook, .Kamikaze, .Sniper:
			}

			if !is_flying_drone {
				draw_grounding_shadow(g, p.x, feet_y, shadow_w)
			}

			// Pick crisp frame from 8-frame 2K Hi-Bit enemy animation atlas!
			frame: i32 = 0
			bob_y: f32 = 0.0
			if e.kind == .Turret {
				// Turret: 0 Idle, 1 AimUp, 2 AimDown, 3-4 TwinFireRecoil, 5 AlertLock, 6 Overheat, 7 HitStagger
				if e.hit_flash > 0 {
					frame = 7
				} else if e.fire_anim_t > 0 {
					frame = 3 if (i32(g.mission_timer * 24.0) % 2 == 0) else 4
				} else if e.on_fire_timer > 0 || e.hp < e.max_hp * 0.45 {
					frame = 6
				} else if e.ai == .Alert {
					rel_dy := math.sin(e.aim_angle)
					if rel_dy < -0.25 {
						frame = 1 // Aim Up!
					} else if rel_dy > 0.25 {
						frame = 2 // Aim Down!
					} else {
						frame = 5 // Alert Lock-On!
					}
				} else {
					frame = 0
				}
			} else {
				// Humanoids & Attack Dog: 0 Idle, 1-4 Run/Gallop, 5 Attack/Aim/Lunge, 6 FirePanic, 7 HitRecoil
				if e.hit_flash > 0 {
					frame = 7 // Instant Hit Recoil / Stagger!
				} else if e.ai == .Fire_Panic || e.on_fire_timer > 0 {
					// Hilarious Metal Slug Fire Panic! Alternate frame 6 with wild flailing bounce!
					frame = 6
					bob_y = -math.abs(math.sin(g.mission_timer * 15.0 + f32(e.id))) * 4.5
				} else if e.kind == .Sniper && e.sniper_charge > 0.08 {
					frame = 5 // Crouched Sniper Lock-On!
				} else if e.fire_anim_t > 0 || (e.kind == .Kamikaze && !e.on_ground) || (e.kind == .Dog && !e.on_ground) {
					frame = 5 // Fire / Lunge / Dive!
				} else if math.abs(e.vel.x) > 12 {
					spd_mult: f32 = 1.65 if (e.kind == .Dog || e.kind == .Kamikaze) else (0.95 if e.kind == .Heavy else 1.30)
					ridx := i32(math.floor(e.anim_t * spd_mult)) % 4
					if ridx < 0 { ridx += 4 }
					frame = 1 + ridx
				} else {
					frame = 0 // Alert Idle
				}
			}

			src := anim_frame_src_rect(frame, e.facing)
			if is_flying_drone {
				dst := rl.Rectangle{p.x, p.y - 6.0 + bob_y, base_sz, base_sz}
				rl.DrawTexturePro(anim_tex, src, dst, {base_sz * 0.5, base_sz * 0.5}, 0, tint)
			} else {
				dst := rl.Rectangle{p.x, feet_y + 1.5 + bob_y, base_sz, base_sz}
				origin := Vec2{base_sz * 0.5, base_sz * HIBIT_160_BOT_RATIO}
				rl.DrawTexturePro(anim_tex, src, dst, origin, 0, tint)

				if e.on_ground && bob_y > -1.5 {
					draw_turf_overlap(g, p.x, feet_y, shadow_w)
				}
			}

			// Fire-panic 2K flame ring!
			if e.ai == .Fire_Panic || e.on_fire_timer > 0 {
				draw_vfx_sprite(.Fire_Panic_Ring, p + {0, -4}, 44, 44, 1.0, g.mission_timer * 220.0, {255, 220, 150, 215})
			}
		} else if g_sprites.enemy_models[e.kind].id != 0 {
			tex := g_sprites.enemy_models[e.kind]
			draw_grounding_shadow(g, p.x, feet_y, 28.0)
			src := rl.Rectangle{0, 0, f32(tex.width) * e.facing, f32(tex.height)}
			rl.DrawTexturePro(tex, src, {p.x, feet_y + 1.5, 56, 56}, {28, 56 * HIBIT_144_BOT_RATIO}, 0, tint)
			if e.on_ground { draw_turf_overlap(g, p.x, feet_y, 28.0) }
		} else {
			src := rl.Rectangle{0, f32(e.kind) * ENEMY_FRAME_SZ, ENEMY_FRAME_SZ * e.facing, ENEMY_FRAME_SZ}
			rl.DrawTexturePro(g_sprites.enemies, src, {p.x + e.facing * 8.0, p.y - 17.5, 72, 72}, {36, 36}, 0, tint)
		}

		// Optional Tactical Enemy Health Bars (ALWAYS / DAMAGED ONLY / BOSS ONLY)
		if g.save.graphics.enemy_hp_bars != .Boss_Only && e.max_hp > 1 {
			show_hp := (g.save.graphics.enemy_hp_bars == .Always) || (e.hp < e.max_hp - 0.5)
			if show_hp {
				bw: f32 = 34.0 if (e.kind == .Heavy || e.kind == .Turret) else 26.0
				bh: f32 = 4.0
				bx := p.x - bw * 0.5
				by := feet_y - (58.0 if e.kind == .Heavy else (34.0 if e.kind == .Dog else 48.0))
				ratio := clamp(e.hp / max(e.max_hp, 1.0), 0.0, 1.0)
				rl.DrawRectangleRec({bx - 1, by - 1, bw + 2, bh + 2}, {10, 10, 14, 215})
				hcol := rl.Color{96, 240, 118, 255} if ratio > 0.55 else (rl.Color{255, 208, 62, 255} if ratio > 0.28 else rl.Color{255, 62, 54, 255})
				rl.DrawRectangleRec({bx, by, bw * ratio, bh}, hcol)
			}
		}

		// Crisp 2K VFX Alert '!' / Suspicious '?' Icons!
		icon_pos := Vec2{p.x, feet_y - 54.0}
		if e.kind == .Dog { icon_pos.y = feet_y - 36.0 }
		if g_sprites.vfx_atlas.id != 0 {
			bob := math.sin(g.mission_timer * 10.0 + f32(e.id)) * 2.0
			if e.ai == .Suspicious {
				draw_vfx_sprite(.Suspicion_Question, icon_pos + {0, bob}, 24, 24)
			} else if e.ai == .Alert {
				draw_vfx_sprite(.Alert_Exclaim, icon_pos + {0, bob}, 26, 26)
			} else if e.ai == .Fire_Panic {
				draw_vfx_sprite(.Alert_Exclaim, icon_pos + {0, bob}, 30, 30, 1.0, 0, {255, 165, 65, 255})
			}
		} else {
			iy := i32(icon_pos.y)
			if e.ai == .Suspicious      { rl.DrawText("?", i32(p.x - 4), iy, 18, {255, 228, 65, 255}) }
			else if e.ai == .Alert      { rl.DrawText("!", i32(p.x - 2), iy, 18, {255, 55, 52, 255}) }
			else if e.ai == .Fire_Panic { rl.DrawText("!!!", i32(p.x - 8), iy, 18, {255, 145, 32, 255}) }
		}
	}
}

// ============================================================================
// Bosses (2K Hi-Bit Ironclad Tank + Legacy Gunship & Omega-Mech)
// ============================================================================
render_2k_boss :: proc(g: ^Game_State) {
	b := &g.boss
	if !b.active || b.defeated { return }
	p := b.pos
	hull_tint := rl.Color{255, 165, 165, 255} if b.hit_flash > 0 else rl.WHITE

	switch b.kind {
	case .Ironclad_Tank:
		if g_sprites.tank_2k.id != 0 {
			feet_y := p.y + b.h * 0.5
			draw_grounding_shadow(g, p.x, feet_y, 148.0)
			sz: f32 = 164.0
			// Tank faces left toward the player
			src := rl.Rectangle{0, 0, -f32(g_sprites.tank_2k.width), f32(g_sprites.tank_2k.height)}
			rumble := math.sin(g.mission_timer * 32.0) * (1.2 if math.abs(b.vel.x) > 5 else 0.3)
			dst := rl.Rectangle{p.x, feet_y + 2.0 + rumble, sz, sz}
			rl.DrawTexturePro(g_sprites.tank_2k, src, dst, {sz * 0.5, sz * HIBIT_256_BOT_RATIO}, 0, hull_tint)
			draw_turf_overlap(g, p.x, feet_y, 140.0)
		} else {
			rl.DrawTexturePro(g_sprites.bosses, {0, 0, 384, 224}, {p.x, p.y - 12, 192, 112}, {96, 56}, 0, hull_tint)
		}

	case .Apocalypse_Gunship:
		if g_sprites.act3_gunship_2k.id != 0 {
			sz: f32 = 252.0
			src := rl.Rectangle{0, 0, -f32(g_sprites.act3_gunship_2k.width), f32(g_sprites.act3_gunship_2k.height)}
			hover := math.sin(g.mission_timer * 6.5) * 3.0
			tilt := clamp(math.cos(b.move_t * 0.85) * 6.0, -8.0, 8.0)
			rl.DrawTexturePro(g_sprites.act3_gunship_2k, src, {p.x, p.y + hover, sz, sz}, {sz * 0.5, sz * 0.5}, tilt, hull_tint)
			rspan := 110.0 * math.abs(math.cos(b.rotor_angle))
			rl.DrawRectangleRec({p.x - 12 - rspan, p.y + hover - 54, rspan * 2, 4.0}, {225, 234, 245, 205})
			// Jet thruster flame + destroyed pod smoke
			rl.DrawCircleGradient(p + {88, hover + 8}, 22.0, {255, 130, 35, 175}, {255, 130, 35, 0})
			if g_sprites.vfx_atlas.id != 0 {
				for pi in 0 ..< b.part_count {
					if !b.parts[pi].alive {
						pp := b.pos + b.parts[pi].offset
						draw_vfx_sprite(.Smoke_Plume, pp + {0, -6}, 44, 44, 1.0, 0, {175, 168, 175, 190})
					}
				}
			}
		} else {
			rl.DrawTexturePro(g_sprites.bosses, {0, 256, 512, 224}, {p.x, p.y, 256, 112}, {128, 56}, 0, hull_tint)
			rspan := 108.0 * math.abs(math.cos(b.rotor_angle))
			rl.DrawRectangleRec({p.x - 28, p.y - 58, 8, 12}, {42, 46, 54, 255})
			rl.DrawRectangleRec({p.x - 24 - rspan, p.y - 60, rspan * 2, 4}, {225, 232, 245, 225})
			tr := 12 + f32(i32(b.rotor_angle * 2) % 6)
			rl.DrawCircleLines(i32(p.x + 112), i32(p.y - 28), tr, {215, 222, 235, 200})
		}

	case .Omega_Mech:
		feet_y := p.y + b.h * 0.5
		draw_grounding_shadow(g, p.x, feet_y, 168.0)
		if g_sprites.act4_omega_mech_2k.id != 0 {
			sz: f32 = 228.0
			src := rl.Rectangle{0, 0, -f32(g_sprites.act4_omega_mech_2k.width), f32(g_sprites.act4_omega_mech_2k.height)}
			stomp := math.abs(math.sin(b.move_t * 3.8)) * 2.5
			rl.DrawTexturePro(g_sprites.act4_omega_mech_2k, src, {p.x, feet_y + 2.0 - stomp, sz, sz}, {sz * 0.5, sz * HIBIT_256_BOT_RATIO}, 0, hull_tint)
			if g_sprites.vfx_atlas.id != 0 {
				for pi in 0 ..< b.part_count {
					if !b.parts[pi].alive {
						pp := b.pos + b.parts[pi].offset
						draw_vfx_sprite(.Smoke_Plume, pp + {0, -8}, 46, 46, 1.0, 0, {180, 170, 175, 185})
					}
				}
			}
		} else {
			rl.DrawTexturePro(g_sprites.bosses, {0, 512, 384, 448}, {p.x, p.y - 20, 192, 224}, {96, 112}, 0, hull_tint)
		}
		if b.phase >= 2 && b.parts[2].alive && b.laser_charge > 0.1 {
			pp := b.pos + b.parts[2].offset
			dir := Vec2{math.cos(b.laser_angle), math.sin(b.laser_angle)}
			rl.DrawLineEx(pp, pp + dir * 720, 2.0 + b.laser_charge * 8.0, {90, 238, 255, u8(90 + b.laser_charge * 165)})
		}

	case .Avalanche_Mech:
		// Act 2 Lv.10 Final Boss: 256x256 2K Hi-Bit GLACIER DRILL-MECH "AVALANCHE"!
		feet_y := p.y + b.h * 0.5
		draw_grounding_shadow(g, p.x, feet_y, 168.0)
		tex := g_sprites.act2_avalanche_2k if g_sprites.act2_avalanche_2k.id != 0 else g_sprites.tank_2k
		if tex.id != 0 {
			sz: f32 = 216.0
			src := rl.Rectangle{0, 0, -f32(tex.width), f32(tex.height)}
			charging := (b.state_timer < 0 && b.state_timer > -1.45)
			rumble := math.sin(g.mission_timer * 42.0) * (2.2 if charging else 0.7)
			tint := rl.Color{195, 235, 255, 255} if charging else hull_tint
			rl.DrawTexturePro(tex, src, {p.x, feet_y + 2.0 + rumble, sz, sz}, {sz * 0.5, sz * HIBIT_256_BOT_RATIO}, 0, tint)
			draw_turf_overlap(g, p.x, feet_y, 152.0)
			if charging {
				rl.DrawCircleGradient(p + {-64, 18}, 32.0, {120, 225, 255, 195}, {120, 225, 255, 0})
			}
			if g_sprites.vfx_atlas.id != 0 {
				for pi in 0 ..< b.part_count {
					if !b.parts[pi].alive {
						pp := b.pos + b.parts[pi].offset
						draw_vfx_sprite(.Smoke_Plume, pp + {0, -8}, 42, 42, 1.0, 0, {185, 200, 220, 185})
					}
				}
			}
		}

	case .Flame_Barge:
		// Act 3 Lv.5 Mini-Boss: 256x256 2K Hi-Bit FLAME-BARGE DESTROYER!
		feet_y := p.y + b.h * 0.5
		draw_grounding_shadow(g, p.x, feet_y, 182.0)
		tex := g_sprites.act3_flame_barge_2k if g_sprites.act3_flame_barge_2k.id != 0 else g_sprites.tank_2k
		if tex.id != 0 {
			sz: f32 = 198.0
			src := rl.Rectangle{0, 0, -f32(tex.width), f32(tex.height)}
			surging := (b.state_timer < 0 && b.state_timer > -1.75)
			rumble := math.sin(g.mission_timer * 34.0) * (1.8 if surging else 0.6)
			tint := rl.Color{255, 205, 155, 255} if surging else hull_tint
			rl.DrawTexturePro(tex, src, {p.x, feet_y + 2.0 + rumble, sz, sz}, {sz * 0.5, sz * HIBIT_256_BOT_RATIO}, 0, tint)
			if surging {
				rl.DrawCircleGradient(p + {-74, 4}, 38.0, {255, 130, 35, 210}, {255, 130, 35, 0})
			}
			if g_sprites.vfx_atlas.id != 0 {
				for pi in 0 ..< b.part_count {
					if !b.parts[pi].alive {
						pp := b.pos + b.parts[pi].offset
						draw_vfx_sprite(.Smoke_Plume, pp + {0, -8}, 42, 42, 1.0, 0, {180, 172, 175, 185})
					}
				}
			}
		}

	case .Goliath_Railcannon:
		// Act 4 Lv.5 Mini-Boss: 256x256 2K Hi-Bit SIEGE RAIL-CANNON "GOLIATH"!
		feet_y := p.y + b.h * 0.5
		draw_grounding_shadow(g, p.x, feet_y, 186.0)
		tex := g_sprites.act4_goliath_2k if g_sprites.act4_goliath_2k.id != 0 else g_sprites.tank_2k
		if tex.id != 0 {
			sz: f32 = 204.0
			src := rl.Rectangle{0, 0, -f32(tex.width), f32(tex.height)}
			rumble := math.sin(g.mission_timer * 30.0) * (1.4 if b.laser_charge > 0.65 else 0.5)
			rl.DrawTexturePro(tex, src, {p.x, feet_y + 2.0 + rumble, sz, sz}, {sz * 0.5, sz * HIBIT_256_BOT_RATIO}, 0, hull_tint)
			if b.laser_charge > 0.12 {
				muzzle := b.pos + {-72, -26}
				dir := Vec2{math.cos(b.laser_angle), math.sin(b.laser_angle)}
				col := rl.Color{255, 58, 48, u8(90 + b.laser_charge * 165)} if b.laser_charge < 0.82 else rl.Color{255, 245, 165, 255}
				rl.DrawLineEx(muzzle, muzzle + dir * 740, 2.0 + b.laser_charge * 7.5, col)
				rl.DrawCircleGradient(muzzle, 16.0 + b.laser_charge * 22.0, col, {255, 40, 30, 0})
			}
			if g_sprites.vfx_atlas.id != 0 {
				for pi in 0 ..< b.part_count {
					if !b.parts[pi].alive {
						pp := b.pos + b.parts[pi].offset
						draw_vfx_sprite(.Smoke_Plume, pp + {0, -8}, 42, 42, 1.0, 0, {185, 165, 165, 185})
					}
				}
			}
		}

	case .Jungle_Guntruck:
		// Act 1 Lv.5 Mini-Boss: 256x256 2K Hi-Bit IRON BOAR ARMORED GUNTRUCK!
		feet_y := p.y + b.h * 0.5
		draw_grounding_shadow(g, p.x, feet_y, 164.0)
		if g_sprites.act1_guntruck_2k.id != 0 {
			sz: f32 = 184.0
			src := rl.Rectangle{0, 0, -f32(g_sprites.act1_guntruck_2k.width), f32(g_sprites.act1_guntruck_2k.height)}
			rumble := math.sin(g.mission_timer * 36.0) * (1.8 if math.abs(b.vel.x) > 120 else 0.7)
			charging := (b.state_timer < 0 && b.state_timer > -1.35)
			tint := rl.Color{255, 195, 160, 255} if charging else hull_tint
			rl.DrawTexturePro(g_sprites.act1_guntruck_2k, src, {p.x, feet_y + 2.0 + rumble, sz, sz}, {sz * 0.5, sz * HIBIT_256_BOT_RATIO}, 0, tint)
			draw_turf_overlap(g, p.x, feet_y, 152.0)
			if charging {
				// Blazing crimson ramming headlights!
				rl.DrawCircleGradient(p + {-62, -16}, 26.0, {255, 60, 40, 185}, {255, 60, 40, 0})
			}
			// Smoke from destroyed sub-modules
			for pi in 0 ..< b.part_count {
				if !b.parts[pi].alive && g_sprites.vfx_atlas.id != 0 {
					pp := b.pos + b.parts[pi].offset
					draw_vfx_sprite(.Smoke_Plume, pp + {0, -10}, 42, 42, 1.0, 0, {180, 175, 185, 175})
				}
			}
		}

	case .Viper_Chopper:
		// Act 1 Lv.10 Final Boss: 256x256 2K Hi-Bit VIPER HUEY WAR-CHOPPER!
		if g_sprites.act1_viper_chopper_2k.id != 0 {
			sz: f32 = 242.0
			src := rl.Rectangle{0, 0, -f32(g_sprites.act1_viper_chopper_2k.width), f32(g_sprites.act1_viper_chopper_2k.height)}
			tilt := clamp(b.vel.x * 0.032, -9.5, 9.5)
			hover := math.sin(g.mission_timer * 7.0) * 2.5
			rl.DrawTexturePro(g_sprites.act1_viper_chopper_2k, src, {p.x, p.y + hover, sz, sz}, {sz * 0.5, sz * 0.5}, tilt, hull_tint)
			// High-speed spinning top rotor blur + tail rotor glint!
			rspan := 96.0 * math.abs(math.cos(b.rotor_angle))
			rl.DrawRectangleRec({p.x - 10 - rspan, p.y + hover - 46, rspan * 2, 3.5}, {225, 234, 245, 200})
			tr := 12 + f32(i32(b.rotor_angle * 2.2) % 6)
			rl.DrawCircleLines(i32(p.x + 96), i32(p.y + hover - 26), tr, {225, 232, 245, 195})
			// Ground downwash swirl beneath hovering Viper Chopper!
			if g_sprites.vfx_atlas.id != 0 {
				wflip: f32 = 1.0 if (i32(g.mission_timer * 15.0) % 2 == 0) else -1.0
				draw_vfx_sprite(.Chopper_Rotor_Wind, {p.x, p.y + 130.0}, 135.0, 48.0, wflip, 0, {225, 236, 220, 125})
				for pi in 0 ..< b.part_count {
					if !b.parts[pi].alive {
						pp := b.pos + b.parts[pi].offset
						draw_vfx_sprite(.Smoke_Plume, pp + {0, -6}, 44, 44, 1.0, 0, {175, 168, 175, 190})
					}
				}
			}
		}

	case .None:
	}
}

// ============================================================================
// 256x256 Huey Shark-Mouth Evacuation Chopper + Rotor Wind VFX!
// ============================================================================
render_2k_chopper :: proc(g: ^Game_State) {
	c := &g.chopper
	if !c.active { return }
	p := c.pos

	// Ground rotor downwash swirl VFX beneath hovering chopper!
	if c.arrived && !c.departing && g_sprites.vfx_atlas.id != 0 {
		wind_x := p.x
		wind_y := g.world.evac_y + 10.0
		wflip: f32 = 1.0 if (i32(g.mission_timer * 14.0) % 2 == 0) else -1.0
		draw_vfx_sprite(.Chopper_Rotor_Wind, {wind_x, wind_y}, 110.0, 44.0, wflip, 0, {235, 242, 230, 175})
	}

	// 2K Hi-Bit Rope extraction ladder
	ll := c.ladder_len
	if ll > 4 {
		if g_sprites.projectiles_atlas.id != 0 {
			lsrc := grid4x2_src_rect(7, 96.0)
			seg_h: f32 = 24.0
			for y: f32 = 22; y < 22 + ll; y += seg_h {
				h := min(seg_h, 22 + ll - y)
				rl.DrawTexturePro(g_sprites.projectiles_atlas, lsrc, {p.x - 12, p.y + y, 24, h}, {0, 0}, 0, rl.WHITE)
			}
		} else {
			rl.DrawLineEx(p + {-8, 22}, p + {-8, 22 + ll}, 2.5, {210, 174, 108, 255})
			rl.DrawLineEx(p + { 8, 22}, p + { 8, 22 + ll}, 2.5, {210, 174, 108, 255})
			for y: f32 = 28; y < 22 + ll; y += 12 {
				rl.DrawLineEx(p + {-8, y}, p + {8, y}, 2.5, {238, 204, 134, 255})
			}
		}
		if c.arrived && !c.departing && i32(g.mission_timer * 6) % 2 == 0 {
			rl.DrawText("JUMP!", i32(p.x - 24), i32(p.y + ll + 24), 16, {95, 255, 135, 255})
		}
	}

	if g_sprites.chopper_2k.id != 0 {
		sz: f32 = 204.0
		facing: f32 = 1.0 if c.departing else -1.0
		tilt: f32 = 12.0 if c.departing else (-5.0 if !c.arrived else math.sin(g.mission_timer * 2.5) * 2.0)
		src := rl.Rectangle{0, 0, f32(g_sprites.chopper_2k.width) * facing, f32(g_sprites.chopper_2k.height)}
		rl.DrawTexturePro(g_sprites.chopper_2k, src, {p.x, p.y - 16.0, sz, sz}, {sz * 0.5, sz * 0.55}, tilt, rl.WHITE)

		// Spinning rotor blur streak on top of Huey mast
		rspan := 92.0 * math.abs(math.cos(c.rotor_angle))
		rl.DrawRectangleRec({p.x - rspan, p.y - 44.0, rspan * 2, 3.5}, {230, 238, 248, 210})
	} else {
		rl.DrawTexturePro(g_sprites.bosses, {608, 512, 384, 192}, {p.x + 16, p.y, 192, 96}, {96, 48}, 0, rl.WHITE)
		rspan := 86.0 * math.abs(math.cos(c.rotor_angle))
		rl.DrawRectangleRec({p.x - 8 - rspan, p.y - 38, rspan * 2, 4}, {235, 240, 250, 235})
	}
}

