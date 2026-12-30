package main

import "core:fmt"
import "core:math"
import rl "vendor:raylib"

// ============================================================================
// BROCALYPSE NOW — 2K Native Fullscreen Modern Hi-Bit Renderer
// Style #8: Huntdown / Blazing Chrome / Metal Slug
// - 3-Layer 2K Hi-Bit Jungle Parallax + Seamless 3x2 Earth Tileset & Transitions
// - 22 2K Hi-Bit Models (144x144 / 256x256) with 0-deg Flat Grounding,
//   Contact Shadows, Foreground Turf Overlap & Dynamic Combat Animation
// - 50-Sprite 2K Hi-Bit VFX Atlas (Muzzle Flashes, Explosions, Slashes, Icons)
// ============================================================================

Render_View_Bounds :: struct {
	min_x, max_x: f32,
	min_y, max_y: f32,
}

@(private="file")
make_view_bounds :: proc(cam: rl.Camera2D, sw, sh: f32) -> Render_View_Bounds {
	hw := sw * 0.5 / max(cam.zoom, 0.1)
	hh := sh * 0.5 / max(cam.zoom, 0.1)
	return Render_View_Bounds{
		min_x = cam.target.x - hw,
		max_x = cam.target.x + hw,
		min_y = cam.target.y - hh,
		max_y = cam.target.y + hh,
	}
}

view_in_bounds :: proc(vb: Render_View_Bounds, pos: Vec2, pad: f32) -> bool {
	return pos.x >= vb.min_x - pad && pos.x <= vb.max_x + pad &&
		pos.y >= vb.min_y - pad && pos.y <= vb.max_y + pad
}

render_world_and_hud :: proc(g: ^Game_State) {
	sw := f32(rl.GetScreenWidth())
	sh := f32(rl.GetScreenHeight())
	rw := f32(rl.GetRenderWidth())
	rh := f32(rl.GetRenderHeight())
	g.perf_culled_objs = 0
	g.perf_drawn_objs = 0

	// 1. Fullscreen 2K Stepped Hi-Bit Parallax Sky & Biome Layers
	render_2k_parallax(g, sw, sh)

	// 2. Crisp Native 2K Camera (18 tiles tall -> ~80px/tile on 2K 1440p!)
	// Note: In Raylib 6.2 on macOS Retina (WINDOW_HIGHDPI), BeginMode2D resets screenScale to identity,
	// so BeginMode2D operates in physical render pixels while logical `cam` drives tile culling & callouts.
	dpi_scale: f32 = 1.0
	when ODIN_OS == .Darwin {
		if sw > 0 && rw > sw {
			dpi_scale = rw / sw
		}
	}
	zoom := world_view_zoom(g)
	snap_zoom := zoom * dpi_scale
	cam := rl.Camera2D{
		offset   = {sw * 0.5, sh * 0.5},
		target   = {
			math.round((g.cam.pos.x + g.cam.shake_off.x) * snap_zoom) / snap_zoom,
			math.round((g.cam.pos.y + g.cam.shake_off.y) * snap_zoom) / snap_zoom,
		},
		rotation = 0,
		zoom     = zoom,
	}
	render_cam := cam
	if dpi_scale > 1.01 {
		render_cam.offset = {rw * 0.5, rh * 0.5}
		render_cam.zoom   = zoom * dpi_scale
	}

	vb := make_view_bounds(cam, sw, sh)

	rl.BeginMode2D(render_cam)
	render_2k_decors(g, .Back, vb)
	render_2k_tiles(g, cam, sw, sh)
	render_2k_decors(g, .Mid, vb)
	render_2k_mission_core(g)
	render_2k_props(g, vb)
	render_2k_critters(g, vb)
	render_2k_gibs(g, vb)
	render_2k_enemies(g, vb)
	render_2k_boss(g)
	if g.screen == .Intro_Preview {
		render_intro_world_actors(g)
	} else {
		render_2k_players(g)
	}
	render_2k_death_anims(g, vb)
	render_2k_chopper(g)
	render_2k_projectiles(g, vb)
	render_2k_particles(g, vb)
	render_2k_explosions(g, vb)
	render_2k_vfx_bursts(g, false, vb)
	render_2k_decors(g, .Front, vb)

	// 3. 2K Additive Dynamic Lighting, Biome Weather & Glowing VFX Pass
	render_biome_weather(g, cam, sw, sh)
	if g.world.night_tint {
		// Subtle cool night tint across gameplay plane before additive spotlights & fires!
		rl.DrawRectangleRec({cam.target.x - sw / cam.zoom, cam.target.y - sh / cam.zoom, (sw * 2) / cam.zoom, (sh * 2) / cam.zoom}, {10, 16, 38, 66})
	}
	rl.BeginBlendMode(.ADDITIVE)
	render_2k_vfx_bursts(g, true, vb)
	if g.save.graphics.lighting != .Off {
		render_2k_lights(g, vb)
	}
	rl.EndBlendMode()

	if g.debug.show_overlay {
		render_debug_world(g)
	}
	rl.EndMode2D()

	// 4. Floating Combat Callouts in Screen Space
	render_floating_texts_screen(g, cam, sh)

	// 5. 2D Post-FX Overlays (Vignette, CRT Scanlines / Cabinet Bezel, Explosion Impact Flash)
	render_world_post_overlays(g, sw, sh)

	// 6. Crisp 2K Scaled Arcade Tactical HUD (hidden during cinematic Intro Preview)
	if g.screen != .Intro_Preview {
		render_hud(g, sw, sh)
	}

	if g.debug.show_overlay {
		render_debug_hud(g, sw, sh)
	}
}

// ============================================================================
// Grounding Helpers: Contact Shadows & Subtle Foreground Turf Overlap
// Ensures zero "sticker-pasted" units or props on top of the floor!
// ============================================================================
draw_grounding_shadow :: proc(g: ^Game_State, cx, feet_y, width: f32) {
	if g.save.graphics.shadows_turf == .Off { return }
	tx, ty := world_to_tile({cx, feet_y + 3.0})
	if !world_is_solid(&g.world, tx, ty) && !world_is_bridge(&g.world, tx, ty) {
		return
	}
	rx := width * 0.5
	rl.DrawEllipse(i32(cx), i32(feet_y + 0.5), rx * 1.15, 3.6, {10, 12, 14, 95})
	rl.DrawEllipse(i32(cx), i32(feet_y + 0.5), rx * 0.78, 2.3, {6, 8, 10, 150})
}

draw_turf_overlap :: proc(g: ^Game_State, cx, feet_y, width: f32) {
	if g.save.graphics.shadows_turf != .Shadows_And_Turf { return }
	if g_sprites.terrain_decals_atlas.id == 0 { return }
	if g.world.biome != .Jungle && g.world.biome != .Mountain { return }
	tx, ty := world_to_tile({cx, feet_y + 3.0})
	if world_get_tile(&g.world, tx, ty) != .Dirt { return }
	if !world_has_sky_above(&g.world, tx, ty) { return }

	// Transparent isolated 2K Hi-Bit turf/snow blades overlapping bottom of boots/props!
	tuft_idx: i32 = 6 if (tx % 2 == 0) else 7
	src := grid4x2_src_rect(tuft_idx, 96.0)
	if (tx % 3) == 1 { src.width = -src.width }
	tw := clamp(width * 0.92, 16.0, 44.0)
	th := tw * 0.45
	dst := rl.Rectangle{cx - tw * 0.5, feet_y - th * 0.72, tw, th}
	tint := rl.Color{242, 250, 236, 225} if g.world.biome == .Jungle else rl.Color{225, 240, 255, 210}
	rl.DrawTexturePro(g_sprites.terrain_decals_atlas, src, dst, {0, 0}, 0, tint)
}

@(private="file")
render_biome_weather :: proc(g: ^Game_State, cam: rl.Camera2D, sw, sh: f32) {
	if g.world.biome == .Jungle { return }
	if g.save.graphics.weather == .Off { return }
	stride := 2 if g.save.graphics.weather == .Light else 1
	view_w := sw / cam.zoom
	view_h := sh / cam.zoom
	x0 := cam.target.x - view_w * 0.55
	y0 := cam.target.y - view_h * 0.55
	span_w := view_w * 1.15
	span_h := view_h * 1.15
	t := g.mission_timer

	switch g.world.biome {
	case .Mountain:
		// Crisp drifting alpine snow flakes!
		for i := 0; i < 54; i += stride {
			fi := f32(i)
			sx := x0 + math.mod(fi * 97.3 - t * (34.0 + f32(i % 5) * 9.0) + math.sin(t * 1.6 + fi) * 18.0, span_w)
			if sx < x0 { sx += span_w }
			sy := y0 + math.mod(fi * 53.7 + t * (48.0 + f32(i % 4) * 14.0), span_h)
			if sy < y0 { sy += span_h }
			sz: f32 = 2.5 if (i % 3 == 0) else 1.8
			a := u8(145 + (i % 4) * 24)
			rl.DrawRectangleRec({sx, sy, sz, sz}, {235, 246, 255, a})
		}
	case .Refinery:
		// Slanted midnight industrial harbor rain!
		for i := 0; i < 48; i += stride {
			fi := f32(i)
			sx := x0 + math.mod(fi * 113.1 - t * 145.0, span_w)
			if sx < x0 { sx += span_w }
			sy := y0 + math.mod(fi * 67.9 + t * 390.0, span_h)
			if sy < y0 { sy += span_h }
			rl.DrawLineEx({sx, sy}, {sx - 4.0, sy + 13.0}, 1.2, {165, 198, 232, 82})
		}
	case .Citadel:
		// Rising volcanic embers & ash sparks!
		for i := 0; i < 42; i += stride {
			fi := f32(i)
			sx := x0 + math.mod(fi * 107.7 + math.sin(t * 2.1 + fi) * 24.0 + t * 18.0, span_w)
			if sx < x0 { sx += span_w }
			sy := y0 + math.mod(fi * 71.3 - t * (52.0 + f32(i % 4) * 18.0), span_h)
			if sy < y0 { sy += span_h }
			col := rl.Color{255, 128, 42, 205} if (i % 2 == 0) else rl.Color{255, 212, 88, 185}
			sz: f32 = 2.8 if (i % 3 == 0) else 1.8
			rl.DrawRectangleRec({sx, sy, sz, sz}, col)
		}
	case .Jungle:
	}
}

@(private="file")
draw_vfx_sprite :: proc(vfx: Vfx_Id, pos: Vec2, w, h: f32, flip_x: f32 = 1.0, rot_deg: f32 = 0.0, tint: rl.Color = rl.WHITE) {
	if g_sprites.vfx_atlas.id == 0 { return }
	src := vfx_src_rect(vfx)
	if flip_x < 0 { src.width = -src.width }
	rl.DrawTexturePro(g_sprites.vfx_atlas, src, {pos.x, pos.y, w, h}, {w * 0.5, h * 0.5}, rot_deg, tint)
}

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

@(private="file")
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
@(private="file")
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
@(private="file")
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
@(private="file")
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
@(private="file")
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

@(private="file")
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

// ============================================================================
// 6 HEROIC 2K HI-BIT BROS (144x144) WITH DYNAMIC MOTION & GROUNDING!
// ============================================================================
@(private="file")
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
@(private="file")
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
@(private="file")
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
@(private="file")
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

// ============================================================================
// Projectiles, 50-VFX Atlas Explosions & Particles
// ============================================================================
@(private="file")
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

@(private="file")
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

@(private="file")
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

@(private="file")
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
@(private="file")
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

@(private="file")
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

@(private="file")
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

@(private="file")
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
