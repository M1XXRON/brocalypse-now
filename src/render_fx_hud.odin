package main

import "core:fmt"
import "core:math"
import rl "vendor:raylib"

// ============================================================================
// Projectiles, 50-VFX Atlas Explosions & Particles
// ============================================================================
render_2k_projectiles :: proc(g: ^Game_State, vb: Render_View_Bounds) {
	has_vfx := g_sprites.vfx_atlas.id != 0
	for i in 0 ..< MAX_PROJS {
		pr := &g.projs[i]
		if !pr.active { continue }
		if !view_in_bounds(vb, pr.pos, 96.0) {
			g.perf_culled_objs += 1
			continue
		}
		g.perf_drawn_objs += 1
		p := pr.pos
		pp := pr.prev_pos
		deg := pr.angle * rl.RAD2DEG

		switch pr.kind {
		case .Bullet, .Heavy_Bullet, .Shotgun_Pellet:
			if has_vfx && pr.kind != .Shotgun_Pellet {
				draw_vfx_sprite(.Tracer_Bolt, p, 24, 14, 1.0, deg)
			} else {
				rl.DrawLineEx(pp, p, 3.0, {255, 224, 92, 255})
				rl.DrawRectangleRec({p.x - 3, p.y - 2, 6, 4}, rl.WHITE)
			}
		case .Sniper_Round:
			rl.DrawLineEx(pp, p, 4.5, {95, 238, 255, 255})
			if has_vfx {
				draw_vfx_sprite(.Tracer_Bolt, p, 32, 16, 1.0, deg, {150, 245, 255, 255})
			}
		case .Enemy_Bullet:
			if has_vfx {
				etint := rl.Color{110, 245, 255, 255} if pr.deflected else rl.Color{255, 115, 75, 255}
				draw_vfx_sprite(.Tracer_Bolt, p, 24, 14, 1.0, deg, etint)
			} else {
				col := rl.Color{110, 240, 255, 255} if pr.deflected else rl.Color{255, 86, 48, 255}
				rl.DrawLineEx(pp, p, 3.0, col)
				rl.DrawCircleV(p, 3.5, {255, 232, 165, 255})
			}
		case .Cryo_Bolt:
			rl.DrawLineEx(pp, p, 5.0, {105, 225, 255, 235})
			rl.DrawCircleV(p, 5.5, {210, 248, 255, 255})
			if has_vfx {
				draw_vfx_sprite(.Tracer_Bolt, p, 28, 16, 1.0, deg, {110, 235, 255, 255})
			}
		case .Enemy_Flame:
			rl.DrawCircleGradient(p, 12.0, {255, 225, 110, 240}, {255, 85, 20, 0})
		case .Enemy_Laser:
			rl.DrawLineEx(pp, p, 4.0, {255, 42, 56, 255})
			rl.DrawLineEx(pp, p, 2.0, {255, 220, 220, 255})
		case .Enemy_Plasma:
			rl.DrawCircleGradient(p, 12.0, {130, 255, 110, 250}, {35, 210, 60, 0})
			rl.DrawCircleV(p, 4.5, {225, 255, 220, 255})
		case .Enemy_Railgun:
			rl.DrawLineEx(pp, p, 6.0, {235, 65, 255, 255})
			rl.DrawLineEx(pp, p, 2.5, rl.WHITE)
			if has_vfx {
				draw_vfx_sprite(.Tracer_Bolt, p, 36, 18, 1.0, deg, {245, 115, 255, 255})
			}
		case .Rocket, .Homing_Rocket, .Boss_Missile, .Airstrike_Bomb:
			if has_vfx {
				tint := rl.WHITE if pr.owner_player >= 0 else rl.Color{255, 165, 150, 255}
				draw_vfx_sprite(.Homing_Rocket, p, 30, 22, 1.0, deg, tint)
			} else {
				col := rl.Color{225, 232, 242, 255} if pr.owner_player >= 0 else rl.Color{235, 62, 52, 255}
				rl.DrawRectanglePro({p.x, p.y, 16, 6}, {8, 3}, deg, col)
			}
		case .Enemy_Shell:
			if has_vfx {
				draw_vfx_sprite(.Tank_Shell, p, 32, 24, 1.0, deg)
			} else {
				rl.DrawRectanglePro({p.x, p.y, 16, 6}, {8, 3}, deg, {235, 62, 52, 255})
			}
		case .Grenade:
			if g_sprites.projectiles_atlas.id != 0 {
				rl.DrawTexturePro(g_sprites.projectiles_atlas, grid4x2_src_rect(0, 96.0), {p.x, p.y, 18, 18}, {9, 9}, deg, rl.WHITE)
			} else {
				rl.DrawCircleV(p, 5.5, {58, 96, 52, 255})
			}
		case .Sticky_Dynamite:
			blink := i32(pr.life * 16) % 2 == 0
			if g_sprites.projectiles_atlas.id != 0 {
				rl.DrawTexturePro(g_sprites.projectiles_atlas, grid4x2_src_rect(1, 96.0), {p.x, p.y, 24, 24}, {12, 12}, deg, rl.WHITE)
			} else {
				rl.DrawRectangleRec({p.x - 6, p.y - 4, 12, 7}, {226, 36, 36, 255})
			}
			if blink && has_vfx { draw_vfx_sprite(.Dynamite_Spark, p + {6, -6}, 18, 18) }
		case .Turkey_Bomb:
			if g_sprites.projectiles_atlas.id != 0 {
				tsrc := grid4x2_src_rect(2, 96.0)
				if pr.vel.x < -5 { tsrc.width = -tsrc.width }
				tint := rl.Color{255, 190, 190, 255} if (i32(pr.life * 12) % 2 == 0) else rl.WHITE
				rl.DrawTexturePro(g_sprites.projectiles_atlas, tsrc, {p.x, p.y, 28, 28}, {14, 14}, 0, tint)
			} else {
				rl.DrawRectangleRec({p.x - 8, p.y - 6, 16, 12}, {196, 122, 52, 255})
			}
		case .Molotov:
			if g_sprites.projectiles_atlas.id != 0 {
				rl.DrawTexturePro(g_sprites.projectiles_atlas, grid4x2_src_rect(3, 96.0), {p.x, p.y, 24, 24}, {12, 12}, deg, rl.WHITE)
			} else {
				rl.DrawRectangleRec({p.x - 4, p.y - 6, 8, 12}, {186, 114, 42, 255})
			}
		case .Throwing_Knife:
			if g_sprites.projectiles_atlas.id != 0 {
				rl.DrawTexturePro(g_sprites.projectiles_atlas, grid4x2_src_rect(4, 96.0), {p.x, p.y, 24, 24}, {12, 12}, deg, rl.WHITE)
			} else {
				rl.DrawRectanglePro({p.x, p.y, 14, 4}, {7, 2}, deg, {225, 242, 255, 255})
			}
		case .Airstrike_Flare:
			if has_vfx {
				draw_vfx_sprite(.Airstrike_Flare, p + {0, -10}, 34, 34)
			} else {
				rl.DrawRectangleRec({p.x - 6, p.y - 2, 12, 5}, {245, 42, 42, 255})
			}
		}
	}
}

render_2k_particles :: proc(g: ^Game_State, vb: Render_View_Bounds) {
	for i in 0 ..< MAX_PARTICLES {
		pt := &g.particles[i]
		if !pt.active { continue }
		if !view_in_bounds(vb, pt.pos, pt.size + 48.0) {
			g.perf_culled_objs += 1
			continue
		}
		g.perf_drawn_objs += 1
		t := clamp(pt.life / max(pt.max_life, 0.001), 0, 1)
		col := pt.color
		col.a = u8(f32(col.a) * t)
		sz := max(f32(2.0), pt.size * (0.45 + 0.55 * t))

		if pt.kind == .Shockwave {
			r := pt.size * (1.0 - t * 0.78)
			rl.DrawCircleLines(i32(pt.pos.x), i32(pt.pos.y), r, col)
		} else if pt.kind == .Shell_Casing && g_sprites.projectiles_atlas.id != 0 {
			rl.DrawTexturePro(g_sprites.projectiles_atlas, grid4x2_src_rect(5, 96.0), {pt.pos.x, pt.pos.y, 10, 10}, {5, 5}, pt.angle * rl.RAD2DEG, {255, 255, 255, col.a})
		} else if pt.kind == .Feather && g_sprites.projectiles_atlas.id != 0 {
			rl.DrawTexturePro(g_sprites.projectiles_atlas, grid4x2_src_rect(6, 96.0), {pt.pos.x, pt.pos.y, 16, 16}, {8, 8}, pt.angle * rl.RAD2DEG, {255, 255, 255, col.a})
		} else {
			rl.DrawRectanglePro({pt.pos.x, pt.pos.y, sz, sz}, {sz * 0.5, sz * 0.5}, pt.angle * rl.RAD2DEG, col)
		}
	}
}

render_2k_explosions :: proc(g: ^Game_State, vb: Render_View_Bounds) {
	for i in 0 ..< MAX_EXPLOSIONS {
		ex := &g.explosions[i]
		if !ex.active { continue }
		if !view_in_bounds(vb, ex.pos, 160.0 * ex.scale) {
			g.perf_culled_objs += 1
			continue
		}
		g.perf_drawn_objs += 1
		u := clamp(ex.timer / max(ex.duration, 0.01), 0.0, 1.0)

		if g_sprites.vfx_atlas.id != 0 {
			// Layered 2K Hi-Bit 3-stage blast: Flash Core -> Fireball/Nuke -> Rising Smoke Plume!
			base_dim := 112.0 * ex.scale
			if u < 0.30 {
				a := u8(clamp(1.0 - u / 0.30, 0, 1) * 255.0)
				d := base_dim * (0.72 + u * 1.4)
				draw_vfx_sprite(.C4_Blast_Core, ex.pos, d, d, 1.0, ex.angle, {255, 255, 255, a})
				draw_vfx_sprite(.Ground_Shockwave, ex.pos + {0, 12}, d * 1.15, d * 0.55, 1.0, 0, {255, 235, 190, a})
			}
			if u < 0.78 {
				main_vfx := Vfx_Id.Barrel_Fireball
				switch ex.variant {
				case 1: main_vfx = .C4_Blast_Core
				case 2: main_vfx = .Grenade_Shrapnel
				case 3: main_vfx = .Propane_Blast
				case 4: main_vfx = .Airstrike_Nuke
				}
				fade := 1.0 if u < 0.48 else clamp(1.0 - (u - 0.48) / 0.30, 0, 1)
				grow := 0.55 + math.sin(min(1.0, u * 1.8) * math.PI * 0.5) * 0.65
				d := base_dim * grow
				draw_vfx_sprite(main_vfx, ex.pos + {0, -u * 10.0}, d, d, 1.0, ex.angle * 0.5, {255, 255, 255, u8(fade * 255.0)})
			}
			if u > 0.32 {
				su := (u - 0.32) / 0.68
				sa := u8(clamp((1.0 - su) * 215.0, 0, 215))
				d := base_dim * (0.70 + su * 0.55)
				draw_vfx_sprite(.Smoke_Plume, ex.pos + {0, -su * 26.0}, d, d, 1.0, 0, {230, 225, 235, sa})
			}
		} else {
			frame := min(i32(EXPL_FRAMES - 1), i32(u * f32(EXPL_FRAMES)))
			src := rl.Rectangle{f32(frame) * EXPL_TEX_SZ, 0, EXPL_TEX_SZ, EXPL_TEX_SZ}
			dim := 118.0 * ex.scale
			rl.DrawTexturePro(g_sprites.explosions, src, {ex.pos.x, ex.pos.y, dim, dim}, {dim * 0.5, dim * 0.5}, 0, rl.WHITE)
		}
	}
}

render_2k_vfx_bursts :: proc(g: ^Game_State, additive_pass: bool, vb: Render_View_Bounds) {
	if g_sprites.vfx_atlas.id == 0 { return }
	for i in 0 ..< MAX_VFX_BURSTS {
		vb_it := &g.vfx_bursts[i]
		if !vb_it.active || vb_it.additive != additive_pass { continue }
		if !view_in_bounds(vb, vb_it.pos, max(vb_it.size, vb_it.end_size) + 48.0) {
			g.perf_culled_objs += 1
			continue
		}
		g.perf_drawn_objs += 1
		u := 1.0 - clamp(vb_it.life / max(vb_it.max_life, 0.001), 0.0, 1.0)
		sz := vb_it.size + (vb_it.end_size - vb_it.size) * u
		alpha := clamp(1.0 - u * u, 0.0, 1.0)
		col := vb_it.tint
		col.a = u8(f32(col.a) * alpha)
		draw_vfx_sprite(vb_it.vfx, vb_it.pos, sz, sz, vb_it.flip_x, vb_it.angle, col)
	}
}

// ============================================================================
// Gore Deluxe: 2K Hi-Bit Persistent Remains & Multi-Frame Corpse Burst Anims!
// ============================================================================
render_2k_gibs :: proc(g: ^Game_State, vb: Render_View_Bounds) {
	if g.save.gore_level == .Off_Streamer_Safe { return }
	if g_sprites.gore_gibs_atlas.id == 0 {
		for i in 0 ..< MAX_GIBS {
			gb := &g.gibs[i]
			if !gb.active { continue }
			if !view_in_bounds(vb, gb.pos, 48.0) { g.perf_culled_objs += 1; continue }
			g.perf_drawn_objs += 1
			rl.DrawRectanglePro({gb.pos.x, gb.pos.y, gb.size.x, gb.size.y}, {gb.size.x * 0.5, gb.size.y * 0.5}, gb.angle * rl.RAD2DEG, gb.color)
		}
		return
	}

	// Pass 1: Flat glossy blood puddles underneath all solid remains
	for i in 0 ..< MAX_GIBS {
		gb := &g.gibs[i]
		if !gb.active || gb.kind != .Blood_Puddle { continue }
		if !view_in_bounds(vb, gb.pos, 56.0) { g.perf_culled_objs += 1; continue }
		g.perf_drawn_objs += 1
		src := grid4x2_src_rect(i32(gb.kind), 96.0)
		if gb.flip_x < 0 { src.width = -src.width }
		rl.DrawTexturePro(g_sprites.gore_gibs_atlas, src, {gb.pos.x, gb.pos.y + 1.5, gb.size.x, gb.size.y}, {gb.size.x * 0.5, gb.size.y * 0.85}, 0, {255, 255, 255, 235})
	}

	// Pass 2: Detailed 2K Hi-Bit helmets, skulls, ribcages, boots, arms & meat chunks
	for i in 0 ..< MAX_GIBS {
		gb := &g.gibs[i]
		if !gb.active || gb.kind == .Blood_Puddle { continue }
		if !view_in_bounds(vb, gb.pos, 48.0) { g.perf_culled_objs += 1; continue }
		g.perf_drawn_objs += 1
		src := grid4x2_src_rect(i32(gb.kind), 96.0)
		if gb.flip_x < 0 { src.width = -src.width }
		if gb.settled {
			rl.DrawEllipse(i32(gb.pos.x), i32(gb.pos.y + 3.5), gb.size.x * 0.42, 2.2, {8, 6, 8, 125})
		}
		rl.DrawTexturePro(g_sprites.gore_gibs_atlas, src, {gb.pos.x, gb.pos.y, gb.size.x, gb.size.y}, {gb.size.x * 0.5, gb.size.y * 0.5}, gb.angle * rl.RAD2DEG, rl.WHITE)
	}
}

render_2k_death_anims :: proc(g: ^Game_State, vb: Render_View_Bounds) {
	if g.save.gore_level == .Off_Streamer_Safe { return }
	if g_sprites.gore_death_atlas.id == 0 { return }
	for i in 0 ..< MAX_DEATH_ANIMS {
		da := &g.death_anims[i]
		if !da.active { continue }
		if !view_in_bounds(vb, da.pos, 96.0 * da.scale) { g.perf_culled_objs += 1; continue }
		g.perf_drawn_objs += 1
		u := clamp(da.timer / max(da.duration, 0.01), 0.0, 1.0)

		frame_idx: i32 = 0
		alpha: f32 = 1.0
		grow: f32 = 1.0
		foot_grounded := true

		switch da.kind {
		case .Standard:
			// 4-frame full corpse burst: impact -> chest burst -> ribs flying -> red mist
			if u < 0.22      { frame_idx = 0 }
			else if u < 0.48 { frame_idx = 1; grow = 1.06 }
			else if u < 0.76 { frame_idx = 2; grow = 1.14 }
			else             { frame_idx = 3; grow = 1.24; alpha = clamp(1.0 - (u - 0.76) / 0.24, 0, 1); foot_grounded = false }
		case .Blast:
			// Instant violent blast: chest burst -> massive shatter -> dissipating mist
			if u < 0.30      { frame_idx = 1; grow = 1.12 }
			else if u < 0.68 { frame_idx = 2; grow = 1.25 }
			else             { frame_idx = 3; grow = 1.38; alpha = clamp(1.0 - (u - 0.68) / 0.32, 0, 1); foot_grounded = false }
		case .Blade:
			// Katana / Chainsaw bisect: diagonal slice -> blood arc -> mist
			if u < 0.38      { frame_idx = 4; grow = 1.05 }
			else if u < 0.74 { frame_idx = 5; grow = 1.20; foot_grounded = false }
			else             { frame_idx = 3; grow = 1.25; alpha = clamp(1.0 - (u - 0.74) / 0.26, 0, 1); foot_grounded = false }
		case .Fire:
			// Napalm / Fire: blazing skeleton -> smoldering charred ribcage & embers pile!
			if u < 0.48 {
				frame_idx = 6
				grow = 1.04
			} else {
				frame_idx = 7
				grow = 1.02
				alpha = 1.0 if u < 0.80 else clamp(1.0 - (u - 0.80) / 0.20, 0, 1)
			}
		}

		src := grid4x2_src_rect(frame_idx, 160.0)
		src.width *= da.facing
		sz := 66.0 * da.scale * grow
		oy := sz * 0.94 if foot_grounded else sz * 0.55
		dy := da.pos.y + 1.5 if foot_grounded else da.pos.y - 16.0
		tint := rl.Color{255, 255, 255, u8(clamp(alpha * 255.0, 0, 255))}
		rl.DrawTexturePro(g_sprites.gore_death_atlas, src, {da.pos.x, dy, sz, sz}, {sz * 0.5, oy}, 0, tint)
	}
}

render_2k_lights :: proc(g: ^Game_State, vb: Render_View_Bounds) {
	ultra_lights := (g.save.graphics.lighting == .Ultra)
	rad_mult: f32 = 1.22 if ultra_lights else 1.0
	alpha_mult: f32 = 1.15 if ultra_lights else 0.90
	for i in 0 ..< MAX_LIGHTS {
		l := &g.lights[i]
		if !l.active { continue }
		r := l.radius * 1.1 * rad_mult
		if !view_in_bounds(vb, l.pos, r + 24.0) { g.perf_culled_objs += 1; continue }
		g.perf_drawn_objs += 1
		t := clamp(l.life / max(l.max_life, 0.001), 0, 1)
		rr := l.radius * (0.75 + 0.35 * t) * rad_mult
		inner := rl.Color{l.color.r, l.color.g, l.color.b, u8(clamp(165.0 * t * alpha_mult, 0, 225))}
		outer := rl.Color{l.color.r, l.color.g, l.color.b, 0}
		rl.DrawCircleGradient(l.pos, rr, inner, outer)
	}
	if g.world.has_core_obj && !g.world.core_dead && view_in_bounds(vb, {g.world.objective_x, g.world.objective_y}, 150.0) {
		rl.DrawCircleGradient({g.world.objective_x, g.world.objective_y + 18}, 95 * rad_mult, {255, 70, 40, 125}, {255, 70, 40, 0})
	}
	if !ultra_lights {
		// In Standard Lighting, keep combat blast lights + core objective + visible searchlights
		for i in 0 ..< MAX_PROPS {
			pr := &g.props[i]
			if !pr.active || pr.kind != .Watch_Spotlight { continue }
			if !view_in_bounds(vb, pr.pos, 260.0) { continue }
			lamp := pr.pos + {8, -14}
			sweep := -0.45 + math.sin(g.mission_timer * 0.95 + f32(pr.id) * 1.3) * 0.34
			dir := Vec2{math.cos(sweep), math.sin(sweep)}
			perp := Vec2{-dir.y, dir.x}
			far := lamp + dir * 210.0
			rl.DrawTriangle(lamp, far + perp * 42, far - perp * 42, {255, 244, 185, 28})
		}
		return
	}

	// Milestone 2.5 — Atmospheric Additive World Lights (Frustum-Culled!)
	for i in 0 ..< MAX_PROPS {
		pr := &g.props[i]
		if !pr.active { continue }
		if !view_in_bounds(vb, pr.pos, 280.0) { continue }
		switch pr.kind {
		case .Watch_Spotlight:
			// Sweeping searchlight beam with soft multi-segment atmospheric falloff!
			lamp := pr.pos + {8, -14}
			sweep := -0.45 + math.sin(g.mission_timer * 0.95 + f32(pr.id) * 1.3) * 0.34
			dir := Vec2{math.cos(sweep), math.sin(sweep)}
			perp := Vec2{-dir.y, dir.x}
			for seg in 0 ..< 3 {
				l := f32(95 + seg * 72)
				hw := f32(18 + seg * 16)
				a := u8(34 - seg * 11)
				far := lamp + dir * l
				rl.DrawTriangle(lamp, far + perp * hw, far - perp * hw, {255, 244, 185, a})
			}
			rl.DrawCircleGradient(lamp, 24.0, {255, 248, 190, 155}, {255, 248, 190, 0})
		case .Campfire:
			flick := 0.88 + 0.14 * math.sin(g.mission_timer * 14.0 + f32(pr.id))
			rl.DrawCircleGradient(pr.pos + {0, -4}, 68.0 * flick, {255, 142, 42, 105}, {255, 110, 20, 0})
		case .Landmine:
			if i32(g.mission_timer * 4.5 + f32(pr.id)) % 2 == 0 {
				rl.DrawCircleGradient(pr.pos + {2, -4}, 14.0, {255, 35, 30, 180}, {255, 35, 30, 0})
			}
		case .Barrel_Red, .Propane_Blue, .Boulder, .Cage, .Checkpoint, .Crate, .Oil_Drum, .Sandbags, .Barbed_Wire, .Ammo_Stack, .Napalm_Can:
		}
	}
	for i in 0 ..< MAX_DECORS {
		d := &g.decors[i]
		if !d.active { continue }
		if d.kind != .Ceiling_Lamp && d.kind != .Rooftop_Dish { continue }
		if !view_in_bounds(vb, d.pos, 110.0) { continue }
		if d.kind == .Ceiling_Lamp {
			bulb := Vec2{d.pos.x, d.pos.y + d.h * 0.72}
			flick := 0.92 + 0.08 * math.sin(g.mission_timer * 11.0 + d.pos.x * 0.1)
			rl.DrawCircleGradient(bulb, 62.0 * flick, {255, 224, 130, 88}, {255, 200, 90, 0})
		} else if d.kind == .Rooftop_Dish {
			if i32(g.mission_timer * 2.6 + d.pos.x * 0.03) % 2 == 0 {
				rl.DrawCircleGradient({d.pos.x + 12 * d.flip_x, d.pos.y - d.h * 0.84}, 16.0, {255, 42, 36, 175}, {255, 42, 36, 0})
			}
		}
	}
}

render_floating_texts_screen :: proc(g: ^Game_State, cam: rl.Camera2D, sh: f32) {
	if g.save.graphics.callouts == .Off { return }
	ui_s := max(1.0, sh / 900.0) * graphics_hud_scale_mult(g.save.graphics.hud_scale)
	for i in 0 ..< MAX_FLOAT_TEXT {
		ft := &g.float_texts[i]
		if !ft.active { continue }
		if g.save.graphics.callouts == .Minimal && ft.scale < 1.15 { continue }
		t := clamp(ft.life / max(ft.max_life, 0.001), 0, 1)
		col := ft.color
		col.a = u8(255.0 * t)
		sp := rl.GetWorldToScreen2D(ft.pos, cam)
		cstr := cstring(&ft.text[0])
		fsize := i32(18 * ft.scale * ui_s)
		ui_draw_text_centered(cstr, i32(sp.x), i32(sp.y), fsize, col, .Display)
	}
}

// ============================================================================
// 2K Scaled Tactical Arcade HUD with 2K Hi-Bit Hero Portraits!
// ============================================================================
render_hud :: proc(g: ^Game_State, sw, sh: f32) {
	lp := &g.players[g.local_slot]
	spec := BRO_SPECS[lp.bro]
	s := clamp(max(0.82, sh / 960.0) * graphics_hud_scale_mult(g.save.graphics.hud_scale), 0.70, 1.55)
	sc :: proc(v, s: f32) -> i32 { return i32(v * s) }

	// Top-left Retro Metal Tactical Frame
	rl.DrawRectangle(sc(16, s), sc(16, s), sc(420, s), sc(124, s), {16, 14, 24, 228})
	rl.DrawRectangleLinesEx({16 * s, 16 * s, 420 * s, 124 * s}, 3.0 * s, {52, 56, 74, 255})
	rl.DrawRectangleLinesEx({20 * s, 20 * s, 412 * s, 116 * s}, 2.0 * s, spec.bandana_color)

	// High-Res 2K Hi-Bit Bro Portrait
	rl.DrawRectangle(sc(28, s), sc(28, s), sc(98, s), sc(100, s), {28, 26, 42, 255})
	rl.DrawRectangleLinesEx({28 * s, 28 * s, 98 * s, 100 * s}, 2.0, {96, 102, 122, 255})
	if g_sprites.bro_models[lp.bro].id != 0 {
		tex := g_sprites.bro_models[lp.bro]
		// Upper torso + head close-up portrait from the 144x144 Hi-Bit model
		rl.DrawTexturePro(tex, {16, 2, 108, 108}, {30 * s, 30 * s, 94 * s, 96 * s}, {0, 0}, 0, rl.WHITE)
	} else if g_sprites.loaded {
		p_src := rl.Rectangle{16, f32(lp.bro) * BRO_FRAME_SZ + 14, 88, 90}
		rl.DrawTexturePro(g_sprites.bros, p_src, {30 * s, 30 * s, 94 * s, 96 * s}, {0, 0}, 0, rl.WHITE)
	}

	ui_draw_text(fmt.ctprintf("%s", spec.name), sc(138, s), sc(24, s), sc(24, s), {255, 232, 82, 255}, .Display)
	ui_draw_text(fmt.ctprintf("%s // %s", spec.weapon_name, spec.melee_name), sc(138, s), sc(54, s), sc(13, s), {208, 218, 232, 255}, .UI)

	ui_draw_text("SPEC:", sc(138, s), sc(76, s), sc(14, s), {175, 195, 220, 255}, .Pixel)
	for k in 0 ..< lp.max_special {
		bx := sc(200 + f32(k) * 26, s)
		active := k < lp.special_ammo
		rl.DrawRectangle(bx, sc(77, s), sc(20, s), sc(17, s), {255, 196, 44, 255} if active else {42, 44, 58, 255})
		if active {
			rl.DrawRectangle(bx, sc(77, s), sc(20, s), sc(4, s), {255, 242, 145, 255})
			rl.DrawRectangle(bx, sc(90, s), sc(20, s), sc(4, s), {192, 112, 22, 255})
		}
	}
	ui_draw_text(fmt.ctprintf("LIVES: %d   KILLS: %d", g.lives, g.stats.enemies_killed), sc(138, s), sc(102, s), sc(16, s), {255, 118, 92, 255}, .Pixel)

	// Top-right Operation & Speedrun Timer Frame
	def := MISSIONS[g.mission_idx]
	rw := 396 * s
	rl.DrawRectangle(i32(sw - rw - 16 * s), sc(16, s), i32(rw), sc(88, s), {16, 14, 24, 228})
	rl.DrawRectangleLinesEx({sw - rw - 16 * s, 16 * s, rw, 88 * s}, 3.0 * s, {52, 56, 74, 255})
	rl.DrawRectangleLinesEx({sw - rw - 12 * s, 20 * s, rw - 8 * s, 80 * s}, 2.0 * s, {242, 188, 54, 255})
	ui_draw_text(fmt.ctprintf("%s", def.code_name), i32(sw - rw), sc(26, s), sc(17, s), {255, 228, 78, 255}, .Display)
	mins := i32(g.mission_timer) / 60
	secs := g.mission_timer - f32(mins * 60)
	diff_tag := "RECRUIT" if g.save.difficulty == .Recruit else ("HARDCORE" if g.save.difficulty == .Hardcore else "CLASSIC")
	ui_draw_text(fmt.ctprintf("TIME: %02d:%05.2f  |  %s", mins, secs, diff_tag), i32(sw - rw), sc(54, s), sc(14, s), {212, 222, 236, 255}, .UI)
	ui_draw_text(fmt.ctprintf("SEED: %d  |  [F11] FULL  [F6] CRT", g.current_seed), i32(sw - rw), sc(76, s), sc(11, s), {145, 165, 190, 220}, .UI)

	// Boss Health Bar at Top-Center
	if g.boss.active && g.boss.engaged && !g.boss.defeated {
		bw := 580 * s
		bx := (sw - bw) * 0.5
		rl.DrawRectangle(i32(bx - 10 * s), sc(18, s), i32(bw + 20 * s), sc(58, s), {16, 14, 24, 238})
		rl.DrawRectangleLinesEx({bx - 10 * s, 18 * s, bw + 20 * s, 58 * s}, 2.5 * s, {255, 62, 52, 255})
		ui_draw_text(fmt.ctprintf("%s  [PHASE %d]", boss_name(g.boss.kind), g.boss.phase), i32(bx + 2), sc(22, s), sc(17, s), {255, 224, 82, 255}, .Display)
		ratio := clamp(g.boss.hp / max(g.boss.max_hp, 1), 0, 1)
		rl.DrawRectangle(i32(bx), sc(48, s), i32(bw), sc(18, s), {46, 18, 24, 255})
		rl.DrawRectangle(i32(bx), sc(48, s), i32(bw * ratio), sc(18, s), {236, 42, 42, 255})
		rl.DrawRectangle(i32(bx), sc(48, s), i32(bw * ratio), sc(5, s), {255, 138, 96, 255})
	}

	// Co-op Off-Screen Teammate Direction Arrows
	if g.mode == .Coop_Mission {
		for slot in 0 ..< MAX_PLAYERS {
			ally := &g.players[slot]
			if !ally.active || u8(slot) == g.local_slot { continue }
			diff := ally.pos - g.cam.pos
			if math.abs(diff.x) > 460 || math.abs(diff.y) > 260 {
				ang := math.atan2(diff.y, diff.x)
				ix := clamp(sw * 0.5 + math.cos(ang) * (sw * 0.44), 60, sw - 60)
				iy := clamp(sh * 0.5 + math.sin(ang) * (sh * 0.42), 115, sh - 60)
				col := rl.Color{90, 255, 145, 235} if ally.alive else rl.Color{255, 70, 70, 235}
				rl.DrawRectangle(i32(ix - 22 * s), i32(iy - 18 * s), sc(44, s), sc(36, s), {16, 14, 24, 230})
				rl.DrawRectangleLinesEx({ix - 22 * s, iy - 18 * s, 44 * s, 36 * s}, 2.0, col)
				ui_draw_text_centered(fmt.ctprintf("P%d", slot + 1), i32(ix), i32(iy - 10 * s), sc(17, s), col, .Pixel)
			}
		}
		if g.stats.ff_kills > 0 {
			ui_draw_text(fmt.ctprintf("FRIENDLY FIRE KILLS: %d", g.stats.ff_kills), sc(20, s), i32(sh - 44 * s), sc(17, s), {255, 85, 90, 255}, .Pixel)
		}
	}

	// Cinematic 80s Action Banner
	if g.banner_timer > 0 && g.banner_len > 0 {
		alpha := u8(min(1.0, g.banner_timer * 2.0) * 255.0)
		cstr := cstring(&g.banner_text[0])
		fsize := sc(42, s)
		by := i32(sh * 0.22)
		rl.DrawRectangle(0, by - sc(12, s), i32(sw), sc(68, s), {12, 10, 20, u8(f32(alpha) * 0.78)})
		rl.DrawRectangle(0, by - sc(12, s), i32(sw), 3, {g.banner_color.r, g.banner_color.g, g.banner_color.b, alpha})
		rl.DrawRectangle(0, by + sc(54, s), i32(sw), 3, {g.banner_color.r, g.banner_color.g, g.banner_color.b, alpha})
		ui_draw_text_centered(cstr, i32(sw * 0.5), by - sc(2, s), fsize, {g.banner_color.r, g.banner_color.g, g.banner_color.b, alpha}, .Display)
	}
}
