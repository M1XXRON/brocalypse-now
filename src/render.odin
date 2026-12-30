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

draw_vfx_sprite :: proc(vfx: Vfx_Id, pos: Vec2, w, h: f32, flip_x: f32 = 1.0, rot_deg: f32 = 0.0, tint: rl.Color = rl.WHITE) {
	if g_sprites.vfx_atlas.id == 0 { return }
	src := vfx_src_rect(vfx)
	if flip_x < 0 { src.width = -src.width }
	rl.DrawTexturePro(g_sprites.vfx_atlas, src, {pos.x, pos.y, w, h}, {w * 0.5, h * 0.5}, rot_deg, tint)
}

