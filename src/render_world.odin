package main

import "core:math"
import rl "vendor:raylib"

// ============================================================================
// 2K Fullscreen Parallax Sky & Multi-Layer Biome Backgrounds
// ============================================================================
@(private="file")
draw_parallax_layer :: proc(tex: rl.Texture2D, sw, sh, scroll_x, y_off: f32, tint: rl.Color = rl.WHITE) {
	if tex.id == 0 { return }
	aspect := f32(tex.width) / f32(max(tex.height, 1))
	tile_h := sh
	tile_w := tile_h * aspect
	ox := math.mod(-scroll_x, tile_w)
	if ox > 0 { ox -= tile_w }
	src := rl.Rectangle{0, 0, f32(tex.width), f32(tex.height)}
	for x := ox; x < sw; x += tile_w {
		rl.DrawTexturePro(tex, src, {math.floor(x), y_off, math.ceil(tile_w) + 1.0, tile_h}, {0, 0}, 0, tint)
	}
}

render_2k_parallax :: proc(g: ^Game_State, sw, sh: f32) {
	// Authentic 3-Layer 2K Hi-Bit Parallax for ALL 4 Biomes (Jungle, Mountain, Refinery, Citadel)!
	bart := g_sprites.biomes[g.world.biome]
	if bart.bg_sky.id != 0 {
		cam_x := g.cam.pos.x
		cam_y_shift := clamp((g.cam.pos.y - 540.0) * 0.06, -32.0, 32.0)
		switch g.save.graphics.parallax {
		case .Static:
			draw_parallax_layer(bart.bg_sky, sw, sh, 0, 0)
		case .Simplified:
			draw_parallax_layer(bart.bg_sky, sw, sh, cam_x * 0.04, 0)
			draw_parallax_layer(bart.bg_mid, sw, sh, cam_x * 0.16, -cam_y_shift * 0.45)
		case .Full:
			draw_parallax_layer(bart.bg_sky,  sw, sh, cam_x * 0.04, 0)
			draw_parallax_layer(bart.bg_mid,  sw, sh, cam_x * 0.16, -cam_y_shift * 0.45)
			draw_parallax_layer(bart.bg_near, sw, sh, cam_x * 0.34, -cam_y_shift * 0.90 + sh * 0.02)
		}
		if g.world.night_tint {
			// Atmospheric twilight / night ambush veil so searchlights & fires pop!
			rl.DrawRectangle(0, 0, i32(sw), i32(sh), {14, 20, 52, 138})
		}
		return
	}

	// Biomes 2-4 procedural Hi-Bit fallback parallax
	bands: [5]rl.Color
	hill1, hill2, hill3, sun_col, sun_rim: rl.Color

	switch g.world.biome {
	case .Jungle:
		bands   = {{20, 26, 52, 255}, {44, 40, 74, 255}, {116, 54, 66, 255}, {204, 92, 52, 255}, {244, 154, 72, 255}}
		hill1   = {52, 58, 66, 255}
		hill2   = {34, 46, 46, 255}
		hill3   = {20, 32, 30, 255}
		sun_col = {255, 228, 122, 255}
		sun_rim = {255, 134, 48, 255}
	case .Mountain:
		bands   = {{18, 28, 52, 255}, {34, 52, 86, 255}, {62, 88, 124, 255}, {104, 136, 170, 255}, {158, 184, 212, 255}}
		hill1   = {64, 76, 98, 255}
		hill2   = {44, 54, 74, 255}
		hill3   = {28, 34, 50, 255}
		sun_col = {244, 250, 255, 255}
		sun_rim = {152, 200, 246, 255}
	case .Refinery:
		bands   = {{10, 8, 20, 255}, {20, 14, 34, 255}, {38, 22, 48, 255}, {66, 28, 52, 255}, {98, 44, 48, 255}}
		hill1   = {34, 26, 46, 255}
		hill2   = {22, 18, 34, 255}
		hill3   = {14, 12, 24, 255}
		sun_col = {224, 236, 255, 255}
		sun_rim = {114, 128, 180, 255}
	case .Citadel:
		bands   = {{22, 8, 16, 255}, {48, 14, 24, 255}, {86, 22, 28, 255}, {132, 34, 30, 255}, {182, 58, 36, 255}}
		hill1   = {52, 20, 28, 255}
		hill2   = {32, 14, 22, 255}
		hill3   = {18, 8, 14, 255}
		sun_col = {255, 114, 62, 255}
		sun_rim = {212, 38, 34, 255}
	}

	band_h := sh / 5.0
	px_step := max(i32(4), i32(sh / 240.0))
	for i in 0 ..< 5 {
		y0 := i32(f32(i) * band_h)
		rl.DrawRectangle(0, y0, i32(sw), i32(band_h + 4), bands[i])
		if i > 0 {
			for x := i32(0); x < i32(sw); x += px_step * 2 {
				rl.DrawRectangle(x, y0, px_step, px_step, bands[i - 1])
				rl.DrawRectangle(x + px_step, y0 - px_step, px_step, px_step, bands[i])
			}
		}
	}

	sun_r := sh * 0.115
	sx := sw * 0.76 - g.cam.pos.x * 0.03
	sy := sh * 0.23
	rl.DrawCircleGradient({sx, sy}, sun_r * 1.9, {sun_rim.r, sun_rim.g, sun_rim.b, 140}, {sun_rim.r, sun_rim.g, sun_rim.b, 0})
	rl.DrawCircle(i32(sx), i32(sy), sun_r, sun_col)
	for k in 0 ..< 5 {
		slice_y := i32(sy + sun_r * 0.18 + f32(k) * sun_r * 0.17)
		slice_h := i32(sun_r * (0.04 + f32(k) * 0.015))
		rl.DrawRectangle(i32(sx - sun_r * 1.1), slice_y, i32(sun_r * 2.2), slice_h, bands[3])
	}

	if g.world.biome == .Refinery || g.world.biome == .Citadel {
		for s in 0 ..< 65 {
			px := i32(f32((s * 173 + 29) % 1000) / 1000.0 * sw)
			py := i32(f32((s * 83 + 17) % 1000) / 1000.0 * (sh * 0.45))
			bright := (i32(g.mission_timer * 3) + i32(s)) % 4 == 0
			sz := i32(3 if bright else 2)
			rl.DrawRectangle(px, py, sz, sz, {248, 248, 255, 225} if bright else {165, 175, 215, 150})
		}
	}

	par1 := -g.cam.pos.x * 0.12
	span1 := sw * 0.22
	for i in -1 ..< 9 {
		x := math.mod(f32(i) * span1 + par1, sw + span1 * 2) - span1
		h := sh * (0.24 + 0.11 * math.sin(f32(i) * 1.9 + f32(g.world.biome)))
		rl.DrawTriangle({x - span1 * 0.8, sh}, {x + span1 * 0.8, sh}, {x, sh - h - sh * 0.18}, hill1)
	}

	par2 := -g.cam.pos.x * 0.26
	span2 := sw * 0.14
	for i in -1 ..< 13 {
		x := i32(math.mod(f32(i) * span2 + par2, sw + span2 * 2) - span2)
		base_y := i32(sh * 0.82)
		rl.DrawRectangle(x - i32(span2 * 0.55), base_y, i32(span2 * 1.15), i32(sh * 0.22), hill2)

		switch g.world.biome {
		case .Jungle:
			th := i32(sh * 0.14)
			rl.DrawRectangle(x, base_y - th, 10, th + 10, hill3)
			rl.DrawRectangle(x - 38, base_y - th - 12, 86, 12, hill3)
		case .Mountain:
			if i % 2 == 0 {
				th := i32(sh * 0.17)
				rl.DrawRectangle(x, base_y - th, 44, th + 10, hill3)
				rl.DrawRectangle(x - 10, base_y - th - 18, 64, 22, hill3)
				if i32(g.mission_timer * 2 + f32(i)) % 2 == 0 {
					rl.DrawRectangle(x + 18, base_y - th - 28, 8, 8, {255, 65, 55, 255})
				}
			}
		case .Refinery:
			th := i32(sh * 0.22)
			rl.DrawRectangle(x, base_y - th, 36, th + 10, hill3)
			rl.DrawRectangle(x - 6, base_y - th, 48, 10, {56, 50, 68, 255})
			fh := i32(18 + (i32(g.mission_timer * 10 + f32(i * 3)) % 18))
			rl.DrawRectangle(x + 8, base_y - th - fh, 20, fh, {255, 135, 35, 240})
			rl.DrawRectangle(x + 14, base_y - th - fh / 2, 8, fh / 2, {255, 244, 155, 255})
		case .Citadel:
			th := i32(sh * 0.24)
			rl.DrawRectangle(x - 28, base_y - th, 88, th + 10, hill3)
			rl.DrawRectangle(x - 34, base_y - th - 20, 22, 22, hill3)
			rl.DrawRectangle(x + 5, base_y - th - 20, 22, 22, hill3)
			rl.DrawRectangle(x + 44, base_y - th - 20, 22, 22, hill3)
			rl.DrawRectangle(x + 8, base_y - th + 38, 16, 28, {235, 58, 42, 225})
		}
	}
}

// ============================================================================
// Seamless 3-Variant Jungle Terrain + Material-Edge Transitions + Cracks/Blood
// ============================================================================
render_2k_tiles :: proc(g: ^Game_State, cam: rl.Camera2D, sw, sh: f32) {
	half_w := sw * 0.5 / cam.zoom + TILE_SIZE * 2
	half_h := sh * 0.5 / cam.zoom + TILE_SIZE * 2
	min_tx := max(i32(0), i32(math.floor((cam.target.x - half_w) / TILE_SIZE)))
	max_tx := min(g.world.w - 1, i32(math.ceil((cam.target.x + half_w) / TILE_SIZE)))
	min_ty := max(i32(0), i32(math.floor((cam.target.y - half_h) / TILE_SIZE)))
	max_ty := min(g.world.h - 1, i32(math.ceil((cam.target.y + half_h) / TILE_SIZE)))

	bart := g_sprites.biomes[g.world.biome]
	use_biome_2k := (bart.earth_3x2.id != 0 && bart.tiles_row.id != 0)
	tileset_tex := bart.tiles_row if use_biome_2k else g_sprites.tilesets
	biome_y: f32 = 0.0 if use_biome_2k else f32(g.world.biome) * TILE_TEX_SZ

	draw_tile_col :: proc(tex: rl.Texture2D, col_idx: i32, row_y, dx, dy: f32, tint: rl.Color = rl.WHITE) {
		if tex.id == 0 { return }
		src := rl.Rectangle{f32(col_idx) * TILE_TEX_SZ, row_y, TILE_TEX_SZ, TILE_TEX_SZ}
		dst := rl.Rectangle{dx, dy, TILE_SIZE, TILE_SIZE}
		rl.DrawTexturePro(tex, src, dst, {0, 0}, 0, tint)
	}

	for ty := min_ty; ty <= max_ty; ty += 1 {
		for tx := min_tx; tx <= max_tx; tx += 1 {
			t := &g.world.tiles[ty][tx]
			if t.kind == .Empty { continue }

			dx := f32(tx) * TILE_SIZE
			dy := f32(ty) * TILE_SIZE

			switch t.kind {
			case .Dirt:
				sky_open   := world_has_sky_above(&g.world, tx, ty)
				up_open    := !world_is_solid(&g.world, tx, ty - 1)
				down_open  := !world_is_solid(&g.world, tx, ty + 1)
				left_open  := !world_is_solid(&g.world, tx - 1, ty)
				right_open := !world_is_solid(&g.world, tx + 1, ty)

				if use_biome_2k {
					// Surface crust ONLY grows under open sky (never inside underground tunnels/caves!)
					row_y: f32 = 0.0 if sky_open else 64.0
					vx: i32 = ((tx % 3) + 3) % 3 if sky_open else (((tx + (ty % 3)) % 3) + 3) % 3
					src := rl.Rectangle{f32(vx) * 64.0, row_y, 64.0, 64.0}
					rl.DrawTexturePro(bart.earth_3x2, src, {dx, dy, TILE_SIZE, TILE_SIZE}, {0, 0}, 0, rl.WHITE)

					// Subtle organic bevel shadows on exposed tunnel floors, cliffs & overhangs
					if up_open && !sky_open { rl.DrawRectangleRec({dx, dy, TILE_SIZE, 2.5}, {36, 26, 18, 120}) }
					if left_open  { rl.DrawRectangleRec({dx, dy, 2.5, TILE_SIZE}, {18, 12, 8, 120}) }
					if right_open { rl.DrawRectangleRec({dx + TILE_SIZE - 2.5, dy, 2.5, TILE_SIZE}, {18, 12, 8, 120}) }
					if down_open  { rl.DrawRectangleRec({dx, dy + TILE_SIZE - 3.0, TILE_SIZE, 3.0}, {16, 10, 8, 145}) }
				} else {
					col: i32 = 0
					if sky_open        { col = 1 }
					else if down_open  { col = 4 }
					else if left_open  { col = 2 }
					else if right_open { col = 3 }
					tint := rl.Color{242, 240, 246, 255} if (t.variant % 2 == 1) else rl.WHITE
					draw_tile_col(tileset_tex, col, biome_y, dx, dy, tint)
				}

			case .Wood:
				draw_tile_col(tileset_tex, 5, biome_y, dx, dy)
			case .Bridge:
				sy: f32 = math.sin(g.mission_timer * 48.0) * 2.5 if t.collapse_t > 0 else 0
				draw_tile_col(tileset_tex, 6, biome_y, dx, dy + sy)
			case .Brick:
				draw_tile_col(tileset_tex, 7, biome_y, dx, dy)
			case .Steel:
				// Smooth Earth-to-Steel material transition lip on helipad & arena floor!
				if use_biome_2k && bart.steel_trans.id != 0 {
					left_dirt  := world_get_tile(&g.world, tx - 1, ty) == .Dirt
					right_dirt := world_get_tile(&g.world, tx + 1, ty) == .Dirt
					if left_dirt && !right_dirt {
						rl.DrawTexturePro(bart.steel_trans, {0, 0, 64, 64}, {dx, dy, TILE_SIZE, TILE_SIZE}, {0, 0}, 0, rl.WHITE)
					} else if right_dirt && !left_dirt {
						rl.DrawTexturePro(bart.steel_trans, {0, 0, -64, 64}, {dx, dy, TILE_SIZE, TILE_SIZE}, {0, 0}, 0, rl.WHITE)
					} else {
						draw_tile_col(tileset_tex, 8, biome_y, dx, dy)
					}
				} else {
					draw_tile_col(tileset_tex, 8, biome_y, dx, dy)
				}
			case .Ladder:
				draw_tile_col(tileset_tex, 9, biome_y, dx, dy)
			case .Spikes:
				draw_tile_col(tileset_tex, 10, biome_y, dx, dy)
			case .Empty:
			}

			// 2K Hi-Bit Terrain Damage Cracks
			if t.kind != .Steel && t.kind != .Ladder && t.hp < t.max_hp * 0.85 {
				dmg_r := 1.0 - (t.hp / max(t.max_hp, 1))
				if g_sprites.terrain_decals_atlas.id != 0 {
					c_idx: i32 = 5 if dmg_r > 0.45 else 4
					src := grid4x2_src_rect(c_idx, 96.0)
					if ((tx + ty) % 2) == 1 { src.width = -src.width }
					rl.DrawTexturePro(g_sprites.terrain_decals_atlas, src, {dx, dy, TILE_SIZE, TILE_SIZE}, {0, 0}, 0, {255, 255, 255, 225})
				} else {
					draw_tile_col(tileset_tex, 12 if dmg_r > 0.45 else 11, biome_y, dx, dy)
				}
			}

			// Organic 2K Hi-Bit Blood Splatters (replaces legacy spiky blood strip!)
			if t.blood_amt > 0.05 && g.save.gore_level != .Off_Streamer_Safe {
				a := u8(min(242.0, 105.0 + t.blood_amt * 140.0))
				btint := rl.Color{255, 255, 255, a}
				if g_sprites.terrain_decals_atlas.id != 0 {
					if (t.blood_mask & 1) != 0 {
						bvar := ((tx * 7 + ty * 13) % 3 + 3) % 3
						src := grid4x2_src_rect(bvar, 96.0)
						if ((tx * 3 + ty) % 2) == 1 { src.width = -src.width }
						rl.DrawTexturePro(g_sprites.terrain_decals_atlas, src, {dx - 2, dy - 3, TILE_SIZE + 4, TILE_SIZE + 4}, {0, 0}, 0, btint)
					}
					if (t.blood_mask & 4) != 0 {
						src := grid4x2_src_rect(3, 96.0)
						rl.DrawTexturePro(g_sprites.terrain_decals_atlas, src, {dx - 2, dy, TILE_SIZE, TILE_SIZE}, {0, 0}, 0, btint)
					}
					if (t.blood_mask & 8) != 0 {
						src := grid4x2_src_rect(3, 96.0)
						src.width = -src.width
						rl.DrawTexturePro(g_sprites.terrain_decals_atlas, src, {dx + 2, dy, TILE_SIZE, TILE_SIZE}, {0, 0}, 0, btint)
					}
				} else {
					if (t.blood_mask & 1) != 0 { draw_tile_col(tileset_tex, 13, biome_y, dx, dy, btint) }
					if (t.blood_mask & 4) != 0 { draw_tile_col(tileset_tex, 14, biome_y, dx, dy, btint) }
					if (t.blood_mask & 8) != 0 { draw_tile_col(tileset_tex, 15, biome_y, dx, dy, btint) }
				}
			}

			// Burning timber flames from 50-VFX atlas!
			if t.fire_timer > 0 {
				if g_sprites.vfx_atlas.id != 0 {
					flick: f32 = 1.0 if ((i32(g.mission_timer * 10.0) + tx) % 2 == 0) else -1.0
					fscale := 26.0 + math.sin(g.mission_timer * 18.0 + f32(tx)) * 4.0
					draw_vfx_sprite(.Timber_Flame, {dx + TILE_SIZE * 0.5, dy - 6.0}, fscale, fscale, flick, 0, {255, 240, 210, 235})
				} else {
					fl := f32(i32(g.mission_timer * 18 + f32(tx * 3)) % 3) * 1.5
					rl.DrawRectangleRec({dx, dy - 3 - fl, TILE_SIZE, 3 + fl}, {255, 168, 36, 235})
				}
			}
		}
	}
}

// ============================================================================
// Mission Core Objective — 256x256 Flat-Base Jungle Radar Core
// ============================================================================
render_2k_mission_core :: proc(g: ^Game_State) {
	if !g.world.has_core_obj || g.world.core_dead { return }
	p := Vec2{g.world.objective_x, g.world.objective_y}

	if g_sprites.radar_core_2k.id != 0 {
		// Core center is at (arena_y - 2) tile center -> exact floor surface is at p.y + 48.0!
		ground_y := p.y + TILE_SIZE * 1.5
		draw_grounding_shadow(g, p.x, ground_y, 102.0)

		sz: f32 = 114.0
		src := rl.Rectangle{0, 0, f32(g_sprites.radar_core_2k.width), f32(g_sprites.radar_core_2k.height)}
		dst := rl.Rectangle{p.x, ground_y + 1.5, sz, sz}
		origin := Vec2{sz * 0.5, sz * HIBIT_256_BOT_RATIO}
		rl.DrawTexturePro(g_sprites.radar_core_2k, src, dst, origin, 0, rl.WHITE)
		draw_turf_overlap(g, p.x, ground_y, 98.0)

		// Pulsing crimson beacon glow on antenna top
		pulse := 0.55 + 0.45 * math.sin(g.mission_timer * 6.0)
		rl.DrawCircleGradient({p.x + 18, ground_y - 84}, 14.0 * pulse + 6.0, {255, 45, 35, 190}, {255, 45, 35, 0})

		ratio := clamp(g.world.core_hp / max(g.world.core_max_hp, 1), 0, 1)
		rl.DrawRectangleRec({p.x - 42, ground_y - 118, 84, 8}, {16, 14, 24, 230})
		rl.DrawRectangleRec({p.x - 40, ground_y - 116, 80 * ratio, 4}, {255, 62, 48, 255})
	} else {
		rl.DrawTexturePro(g_sprites.bosses, {608, 736, 160, 192}, {p.x, p.y - 12, 80, 96}, {40, 48}, 0, rl.WHITE)
		ratio := clamp(g.world.core_hp / max(g.world.core_max_hp, 1), 0, 1)
		rl.DrawRectangleRec({p.x - 36, p.y - 68, 72, 8}, {16, 14, 24, 230})
		rl.DrawRectangleRec({p.x - 34, p.y - 66, 68 * ratio, 4}, {255, 62, 48, 255})
	}
}

// ============================================================================
// 7 Interactive 2K Hi-Bit Props (Flat 0-deg 2D Bases + Grounding!)
// ============================================================================
render_2k_props :: proc(g: ^Game_State, vb: Render_View_Bounds) {
	for i in 0 ..< MAX_PROPS {
		pr := &g.props[i]
		if !pr.active { continue }
		if !view_in_bounds(vb, pr.pos, 84.0) {
			g.perf_culled_objs += 1
			continue
		}
		g.perf_drawn_objs += 1
		p := pr.pos
		feet_y := p.y + pr.h * 0.5
		tex := g_sprites.prop_models[pr.kind]

		if tex.id != 0 {
			src := rl.Rectangle{0, 0, f32(tex.width), f32(tex.height)}
			switch pr.kind {
			case .Barrel_Red, .Oil_Drum:
				sz: f32 = 38.0
				draw_grounding_shadow(g, p.x, feet_y, 24.0)
				rl.DrawTexturePro(tex, src, {p.x, feet_y + 1.0, sz, sz}, {sz * 0.5, sz * HIBIT_144_BOT_RATIO}, 0, rl.WHITE)
				draw_turf_overlap(g, p.x, feet_y, 24.0)

			case .Propane_Blue:
				sz: f32 = 36.0
				if pr.ignited {
					rl.DrawTexturePro(tex, src, {p.x, p.y, sz, sz}, {sz * 0.5, sz * 0.5}, pr.angle * rl.RAD2DEG, rl.WHITE)
				} else {
					draw_grounding_shadow(g, p.x, feet_y, 20.0)
					rl.DrawTexturePro(tex, src, {p.x, feet_y + 1.0, sz, sz}, {sz * 0.5, sz * HIBIT_144_BOT_RATIO}, 0, rl.WHITE)
					draw_turf_overlap(g, p.x, feet_y, 20.0)
				}

			case .Boulder:
				sz: f32 = 38.0
				if !pr.falling { draw_grounding_shadow(g, p.x, feet_y, 32.0) }
				rl.DrawTexturePro(tex, src, {p.x, p.y, sz, sz}, {sz * 0.5, sz * 0.5}, pr.angle * rl.RAD2DEG, rl.WHITE)
				if !pr.falling { draw_turf_overlap(g, p.x, feet_y, 30.0) }

			case .Crate:
				sz: f32 = 42.0
				draw_grounding_shadow(g, p.x, feet_y, 34.0)
				rl.DrawTexturePro(tex, src, {p.x, feet_y + 1.0, sz, sz}, {sz * 0.5, sz * HIBIT_144_BOT_RATIO}, 0, rl.WHITE)
				draw_turf_overlap(g, p.x, feet_y, 34.0)

			case .Cage:
				// 09_pow_cage_144.png already contains the detailed captive Bro inside flat 2D bars!
				sz: f32 = 54.0
				shake_x := math.sin(g.mission_timer * 14.0 + f32(pr.id)) * 0.7 if (i32(g.mission_timer * 2.0 + f32(pr.id)) % 3 == 0) else 0
				draw_grounding_shadow(g, p.x, feet_y, 40.0)
				rl.DrawTexturePro(tex, src, {p.x + shake_x, feet_y + 1.0, sz, sz}, {sz * 0.5, sz * HIBIT_144_BOT_RATIO}, 0, rl.WHITE)
				draw_turf_overlap(g, p.x, feet_y, 40.0)

			case .Checkpoint:
				sz: f32 = 64.0
				draw_grounding_shadow(g, p.x, feet_y, 26.0)
				tint := rl.WHITE if pr.activated else rl.Color{148, 154, 168, 255}
				rl.DrawTexturePro(tex, src, {p.x, feet_y + 1.0, sz, sz}, {sz * 0.5, sz * HIBIT_144_BOT_RATIO}, 0, tint)
				draw_turf_overlap(g, p.x, feet_y, 24.0)
				if pr.activated && pr.flag_raise < 0.99 {
					draw_vfx_sprite(.Freedom_Rescue_Aura, {p.x, feet_y - 36.0}, 52.0, 52.0, 1.0, 0, {255, 240, 180, 200})
				}
			case .Sandbags, .Barbed_Wire, .Landmine, .Ammo_Stack, .Napalm_Can, .Watch_Spotlight, .Campfire:
			}
			continue
		}

		// Milestone 2.5 — 7 New 2K Hi-Bit Tactical & Interactive Props!
		if pr.kind >= .Sandbags && pr.kind <= .Campfire {
			tex_atlas := g_sprites.world_interior if pr.kind == .Campfire else g_sprites.world_tactical
			if tex_atlas.id != 0 {
				cell_idx: i32 = 0
				sz: f32 = 46.0
				shad_w: f32 = 36.0
				switch pr.kind {
				case .Sandbags:        cell_idx = 0; sz = 52.0; shad_w = 46.0
				case .Barbed_Wire:     cell_idx = 1; sz = 50.0; shad_w = 42.0
				case .Landmine:        cell_idx = 2; sz = 24.0; shad_w = 18.0
				case .Ammo_Stack:      cell_idx = 3; sz = 48.0; shad_w = 38.0
				case .Napalm_Can:      cell_idx = 4; sz = 40.0; shad_w = 30.0
				case .Watch_Spotlight: cell_idx = 5; sz = 50.0; shad_w = 30.0
				case .Campfire:        cell_idx = 6; sz = 52.0; shad_w = 38.0
				case .Barrel_Red, .Propane_Blue, .Boulder, .Cage, .Checkpoint, .Crate, .Oil_Drum:
				}
				src := grid4x2_src_rect(cell_idx, 160.0)
				draw_grounding_shadow(g, p.x, feet_y, shad_w)
				tint := rl.WHITE
				if pr.kind == .Sandbags && pr.hp < 45 {
					tint = {225, 212, 198, 255}
				}
				rl.DrawTexturePro(tex_atlas, src, {p.x, feet_y + 1.0, sz, sz}, {sz * 0.5, sz * HIBIT_160_BOT_RATIO}, 0, tint)
				draw_turf_overlap(g, p.x, feet_y, shad_w * 0.88)
				continue
			}
		}

		// Legacy sheet fallback
		src := rl.Rectangle{f32(pr.kind) * PROP_TEX_SZ, 0, PROP_TEX_SZ, PROP_TEX_SZ}
		rl.DrawTexturePro(g_sprites.props, src, {p.x, p.y, 44, 44}, {22, 22}, pr.angle * rl.RAD2DEG, rl.WHITE)
	}
}

// ============================================================================
// Milestone 2.5 — 3-Layer 2K Hi-Bit World Dressing, Buildings & Village Critters
// ============================================================================
render_2k_decors :: proc(g: ^Game_State, layer: Decor_Layer, vb: Render_View_Bounds) {
	for i in 0 ..< MAX_DECORS {
		d := &g.decors[i]
		if !d.active || d.layer != layer { continue }
		if !view_in_bounds(vb, d.pos, max(d.w, d.h) + 64.0) {
			g.perf_culled_objs += 1
			continue
		}
		g.perf_drawn_objs += 1

		tex: rl.Texture2D
		cell_idx: i32 = 0
		cell_sz: f32 = 160.0
		bot_ratio: f32 = HIBIT_160_BOT_RATIO

		bart := g_sprites.biomes[g.world.biome]
		bldg_tex := bart.buildings if bart.buildings.id != 0 else g_sprites.world_buildings
		flora_tex := bart.flora if bart.flora.id != 0 else g_sprites.world_flora

		switch d.kind {
		case .Military_Tent ..= .Wall_Bamboo:
			tex = bldg_tex
			cell_idx = i32(d.kind) - i32(Decor_Kind.Military_Tent)
			cell_sz = 256.0
			bot_ratio = HIBIT_256_BOT_RATIO
		case .Danger_Sign:
			tex = g_sprites.world_tactical
			cell_idx = 6
			cell_sz = 160.0
		case .Camo_Net:
			tex = g_sprites.world_tactical
			cell_idx = 7
			cell_sz = 160.0
		case .Radio_Desk ..= .Supply_Stack:
			tex = g_sprites.world_interior
			cell_idx = i32(d.kind) - i32(Decor_Kind.Radio_Desk)
			cell_sz = 160.0
		case .Enemy_Banner:
			tex = g_sprites.world_interior
			cell_idx = 5
			cell_sz = 160.0
		case .Rooftop_Dish:
			tex = g_sprites.world_interior
			cell_idx = 7
			cell_sz = 160.0
		case .Palm_Tall ..= .Front_Foliage:
			tex = flora_tex
			cell_idx = i32(d.kind) - i32(Decor_Kind.Palm_Tall)
			cell_sz = 192.0
			bot_ratio = 0.979
		}
		if tex.id == 0 { continue }

		src := grid4x2_src_rect(cell_idx, cell_sz)
		src.width *= d.flip_x

		// 3-Layer Cinematic Readability Tint:
		// Back layer slightly cooled/dimmed so players, enemies & bullets pop forward!
		tint := rl.WHITE
		if layer == .Back {
			if decor_is_backwall(d.kind) {
				tint = {168, 174, 184, 245}
			} else {
				tint = {206, 214, 224, 255}
			}
		} else if layer == .Front {
			tint = {232, 244, 236, 196}
		}
		if d.hit_flash > 0 {
			tint = {255, 220, 190, tint.a}
		} else if d.fire_timer > 0 {
			tint = {255, 190, 145, tint.a}
		}

		if decor_is_backwall(d.kind) {
			// Seamless interior architectural wall filling inside bunker/HQ/barracks/hut!
			dst := rl.Rectangle{d.pos.x - d.w * 0.5, d.pos.y - d.h * 0.5, d.w, d.h}
			rl.DrawTexturePro(tex, src, dst, {0, 0}, 0, tint)
			// Subtle interior ambient occlusion border along ceiling & walls
			rl.DrawRectangleRec({dst.x, dst.y, dst.width, 6}, {10, 12, 16, 110})
			continue
		}

		// Gentle ambient wind sway + blast impulse sway
		wind_amp: f32 = 0.0
		switch d.kind {
		case .Palm_Tall, .Palm_Lean:             wind_amp = 1.6
		case .Bamboo_Grove:                      wind_amp = 1.3
		case .Enemy_Banner:                      wind_amp = 2.4
		case .Ceiling_Lamp:                      wind_amp = 3.2
		case .Hanging_Vines_A, .Hanging_Vines_B: wind_amp = 2.2
		case .Camo_Net:                          wind_amp = 1.2
		case .Military_Tent, .Stilt_Hut, .Checkpoint_Booth, .Sandbag_Pillbox, .Supply_Shed,
		     .Wall_HQ, .Wall_Barracks, .Wall_Bamboo, .Danger_Sign, .Radio_Desk, .Weapon_Rack,
		     .Locker_Bunk, .Supply_Stack, .Rooftop_Dish, .Fern_Bush, .Hibiscus_Shrub, .Front_Foliage:
		}
		wind := math.sin(g.mission_timer * 1.9 + d.pos.x * 0.025) * wind_amp if wind_amp > 0 else 0
		rot := wind + d.sway

		if d.top_anchored {
			dst := rl.Rectangle{d.pos.x, d.pos.y - 1.0, d.w, d.h}
			rl.DrawTexturePro(tex, src, dst, {d.w * 0.5, 0}, rot, tint)
		} else {
			if layer != .Front {
				draw_grounding_shadow(g, d.pos.x, d.pos.y, d.w * 0.62)
			}
			dst := rl.Rectangle{d.pos.x, d.pos.y + 1.5, d.w, d.h}
			origin := Vec2{d.w * 0.5, d.h * bot_ratio}
			rl.DrawTexturePro(tex, src, dst, origin, rot, tint)
			if layer == .Mid && !decor_is_flora(d.kind) {
				draw_turf_overlap(g, d.pos.x, d.pos.y, min(d.w * 0.65, 54.0))
			}
		}
	}
}

render_2k_critters :: proc(g: ^Game_State, vb: Render_View_Bounds) {
	if g_sprites.world_critters.id == 0 { return }
	for i in 0 ..< MAX_CRITTERS {
		c := &g.critters[i]
		if !c.active { continue }
		if !view_in_bounds(vb, c.pos, 64.0) {
			g.perf_culled_objs += 1
			continue
		}
		g.perf_drawn_objs += 1
		row: i32 = 0 if c.kind == .Chicken else 1
		col: i32 = 0
		if c.panic_timer > 0 {
			col = 3 if (i32(c.anim_t) % 2 == 0) else 2
		} else if math.abs(c.vel.x) > 4 {
			col = 1 + (i32(c.anim_t) % 2)
		}
		src := grid4x2_src_rect(row * 4 + col, 128.0)
		src.width *= c.facing
		sz: f32 = 30.0 if c.kind == .Chicken else 40.0
		bob: f32 = -math.abs(math.sin(c.anim_t * 1.4)) * (3.5 if c.panic_timer > 0 else 1.2)
		draw_grounding_shadow(g, c.pos.x, c.pos.y, sz * 0.62)
		rl.DrawTexturePro(g_sprites.world_critters, src, {c.pos.x, c.pos.y + 1.5 + bob, sz, sz}, {sz * 0.5, sz * 0.968}, 0, rl.WHITE)
		draw_turf_overlap(g, c.pos.x, c.pos.y, sz * 0.55)
	}
}

