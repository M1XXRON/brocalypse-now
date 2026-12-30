package main

import "core:fmt"
import "core:math"
import rl "vendor:raylib"

// ============================================================================
// BROCALYPSE NOW — AAA Graphics Settings Manager, Presets, Display Apply/Revert
// & Live Performance Telemetry Overlay (100% Native 2D, Zero GLSL Shaders)
// ============================================================================

DISPLAY_CONFIRM_SECONDS :: f32(15.0)

@(private="file")
g_crt_scanline_tex: rl.Texture2D

@(private="file")
ensure_crt_scanline_texture :: proc() -> rl.Texture2D {
	if g_crt_scanline_tex.id != 0 || !rl.IsWindowReady() {
		return g_crt_scanline_tex
	}
	// Tiny 1x4 repeating RGBA scanline pattern -> replaces 360-480 DrawRectangle calls with 1 GPU draw call!
	pixels := [4][4]u8{
		{0, 0, 0, 255}, // 1px dark scanline
		{0, 0, 0, 0},
		{0, 0, 0, 0},
		{0, 0, 0, 0},
	}
	img := rl.Image{
		data    = raw_data(&pixels),
		width   = 1,
		height  = 4,
		mipmaps = 1,
		format  = .UNCOMPRESSED_R8G8B8A8,
	}
	g_crt_scanline_tex = rl.LoadTextureFromImage(img)
	if g_crt_scanline_tex.id != 0 {
		rl.SetTextureWrap(g_crt_scanline_tex, .REPEAT)
		rl.SetTextureFilter(g_crt_scanline_tex, .POINT)
	}
	return g_crt_scanline_tex
}

graphics_shutdown :: proc() {
	if g_crt_scanline_tex.id != 0 && rl.IsWindowReady() {
		rl.UnloadTexture(g_crt_scanline_tex)
	}
	g_crt_scanline_tex = {}
}

graphics_resolution_dims :: proc(res: Resolution_Preset, mon: i32) -> (i32, i32) {
	switch res {
	case .Native:
		if rl.IsWindowReady() {
			mw := rl.GetMonitorWidth(mon)
			mh := rl.GetMonitorHeight(mon)
			if mw > 0 && mh > 0 { return mw, mh }
		}
		return 1920, 1080
	case .Res_1280x720:  return 1280, 720
	case .Res_1280x800:  return 1280, 800
	case .Res_1600x900:  return 1600, 900
	case .Res_1920x1080: return 1920, 1080
	case .Res_2560x1440: return 2560, 1440
	case .Res_3840x2160: return 3840, 2160
	}
	return 1920, 1080
}

graphics_fps_target_value :: proc(lim: Fps_Limit) -> i32 {
	switch lim {
	case .Fps_30:    return 30
	case .Fps_60:    return 60
	case .Fps_120:   return 120
	case .Fps_144:   return 144
	case .Fps_240:   return 240
	case .Unlimited: return 0
	}
	return 120
}

graphics_camera_zoom_mult :: proc(mode: Camera_Zoom_Mode) -> f32 {
	switch mode {
	case .Close:   return 1.15
	case .Default: return 1.00
	case .Wide:    return 0.85
	}
	return 1.00
}

graphics_hud_scale_mult :: proc(mode: Hud_Scale_Mode) -> f32 {
	switch mode {
	case .Compact:    return 0.85
	case .Standard:   return 1.00
	case .Large_Deck: return 1.15
	}
	return 1.00
}

graphics_particle_density_mult :: proc(d: Particle_Density) -> f32 {
	switch d {
	case .Low:    return 0.35
	case .Medium: return 0.65
	case .High:   return 1.00
	case .Ultra:  return 1.50
	}
	return 1.00
}

graphics_particle_active_cap :: proc(d: Particle_Density) -> i32 {
	switch d {
	case .Low:    return 420
	case .Medium: return 850
	case .High:   return 1250
	case .Ultra:  return MAX_PARTICLES
	}
	return MAX_PARTICLES
}

graphics_apply_preset :: proc(s: ^Graphics_Settings, preset: Graphics_Preset) {
	s.preset = preset
	switch preset {
	case .Low:
		s.particle_density = .Low
		s.lighting         = .Off
		s.weather          = .Off
		s.parallax         = .Static
		s.shadows_turf     = .Off
		s.debris           = .Low
		s.vignette         = .Off
		s.explosion_flash  = .Reduced
	case .Medium:
		s.particle_density = .Medium
		s.lighting         = .Standard
		s.weather          = .Light
		s.parallax         = .Simplified
		s.shadows_turf     = .Shadows_Only
		s.debris           = .Standard
		s.vignette         = .Subtle
		s.explosion_flash  = .Full
	case .High:
		s.particle_density = .High
		s.lighting         = .Standard
		s.weather          = .Full
		s.parallax         = .Full
		s.shadows_turf     = .Shadows_And_Turf
		s.debris           = .Standard
		s.vignette         = .Subtle
		s.explosion_flash  = .Full
	case .Ultra:
		s.particle_density = .Ultra
		s.lighting         = .Ultra
		s.weather          = .Full
		s.parallax         = .Full
		s.shadows_turf     = .Shadows_And_Turf
		s.debris           = .Heavy
		s.vignette         = .Subtle
		s.explosion_flash  = .Full
	case .Custom:
		// Keep manual knobs intact
	}
}

graphics_detect_matching_preset :: proc(s: Graphics_Settings) -> Graphics_Preset {
	for p in ([4]Graphics_Preset{.Low, .Medium, .High, .Ultra}) {
		ref := s
		graphics_apply_preset(&ref, p)
		if s.particle_density == ref.particle_density &&
			s.lighting == ref.lighting &&
			s.weather == ref.weather &&
			s.parallax == ref.parallax &&
			s.shadows_turf == ref.shadows_turf &&
			s.debris == ref.debris &&
			s.vignette == ref.vignette &&
			s.explosion_flash == ref.explosion_flash {
			return p
		}
	}
	return .Custom
}

// Smart first-launch auto-detect:
// - Desktop (>=1080p or unknown/headless): ULTRA (2K Hi-Bit) + Standard 100% HUD
// - Compact/Handheld (<=840p, e.g. Steam Deck 1280x800 or 720p): HIGH + Large 115% HUD!
graphics_defaults_for_height :: proc(mon_h: i32) -> Graphics_Settings {
	compact := (mon_h > 0 && mon_h <= 840)
	s := Graphics_Settings{
		display_mode    = .Borderless_Fullscreen,
		monitor_index   = 0,
		resolution      = .Native,
		vsync           = true,
		fps_limit       = .Fps_120,
		texture_filter  = .Crisp_Pixel,
		perf_overlay    = .Off,
		crt_mode        = .Off,
		brightness      = 1.00,
		camera_zoom     = .Default,
		hud_scale       = .Large_Deck if compact else .Standard,
		callouts        = .On,
		enemy_hp_bars   = .Damaged_Only,
	}
	graphics_apply_preset(&s, .High if compact else .Ultra)
	return s
}

graphics_detect_defaults :: proc() -> Graphics_Settings {
	mon_h: i32 = 0
	if rl.IsWindowReady() {
		mon := rl.GetCurrentMonitor()
		mon_h = rl.GetMonitorHeight(mon)
	}
	return graphics_defaults_for_height(mon_h)
}

graphics_sanitize :: proc(s: ^Graphics_Settings) {
	if s.brightness < 0.80 || s.brightness > 1.20 || math.is_nan(s.brightness) {
		s.brightness = 1.00
	}
	if s.monitor_index < 0 { s.monitor_index = 0 }
	if rl.IsWindowReady() {
		mc := max(i32(1), rl.GetMonitorCount())
		if s.monitor_index >= mc { s.monitor_index = 0 }
	}
	if s.preset != .Custom {
		s.preset = graphics_detect_matching_preset(s^)
	}
}

// Apply live non-destructive settings (VSync, FPS cap, Texture Filter, CRT flag)
graphics_apply_runtime_settings :: proc(g: ^Game_State) {
	s := &g.save.graphics
	graphics_sanitize(s)
	g.save.crt_scanlines = (s.crt_mode != .Off)
	g.debug.crt_scanlines = g.save.crt_scanlines

	if !rl.IsWindowReady() { return }

	if s.vsync {
		rl.SetWindowState({.VSYNC_HINT})
	} else {
		rl.ClearWindowState({.VSYNC_HINT})
	}
	rl.SetTargetFPS(graphics_fps_target_value(s.fps_limit))
	sprites_set_texture_filter(s.texture_filter)
}

// Apply Display Mode + Monitor + Resolution safely
graphics_apply_display_mode :: proc(mode: Display_Mode, monitor_idx: i32, res: Resolution_Preset) {
	if !rl.IsWindowReady() { return }

	mc := max(i32(1), rl.GetMonitorCount())
	mon := clamp(monitor_idx, i32(0), mc - 1)
	mw := max(i32(640), rl.GetMonitorWidth(mon))
	mh := max(i32(480), rl.GetMonitorHeight(mon))
	mpos := rl.GetMonitorPosition(mon)

	in_borderless := rl.IsWindowState({.BORDERLESS_WINDOWED_MODE})
	in_exclusive  := rl.IsWindowFullscreen()

	switch mode {
	case .Borderless_Fullscreen:
		if in_exclusive { rl.ToggleFullscreen() }
		if !in_borderless {
			rl.SetWindowPosition(i32(mpos.x) + 40, i32(mpos.y) + 40)
			rl.ToggleBorderlessWindowed()
		}
		rl.SetWindowPosition(i32(mpos.x), i32(mpos.y))
		rl.SetWindowSize(mw, mh)

	case .Exclusive_Fullscreen:
		if in_borderless { rl.ToggleBorderlessWindowed() }
		tw, th := graphics_resolution_dims(res, mon)
		tw = clamp(tw, i32(800), mw)
		th = clamp(th, i32(600), mh)
		if !in_exclusive {
			rl.SetWindowPosition(i32(mpos.x) + 20, i32(mpos.y) + 20)
			rl.SetWindowSize(tw, th)
			rl.ToggleFullscreen()
		} else {
			rl.SetWindowSize(tw, th)
		}

	case .Windowed:
		if in_exclusive  { rl.ToggleFullscreen() }
		if in_borderless { rl.ToggleBorderlessWindowed() }
		tw, th := graphics_resolution_dims(res, mon)
		if res == .Native {
			tw = min(i32(1280), mw - 40)
			th = min(i32(720), mh - 80)
		}
		tw = clamp(tw, i32(800), max(i32(800), mw - 20))
		th = clamp(th, i32(540), max(i32(540), mh - 60))
		rl.SetWindowSize(tw, th)
		cx := i32(mpos.x) + max(i32(0), (mw - tw) / 2)
		cy := i32(mpos.y) + max(i32(28), (mh - th) / 2)
		rl.SetWindowPosition(cx, cy)
	}
}

graphics_sync_pending_from_saved :: proc(g: ^Game_State) {
	g.display_pending.display_mode  = g.save.graphics.display_mode
	g.display_pending.monitor_index = g.save.graphics.monitor_index
	g.display_pending.resolution    = g.save.graphics.resolution
	g.display_pending.dirty         = false
}

graphics_begin_display_apply :: proc(g: ^Game_State) {
	dp := &g.display_pending
	dp.prev_mode       = g.save.graphics.display_mode
	dp.prev_monitor    = g.save.graphics.monitor_index
	dp.prev_resolution = g.save.graphics.resolution

	g.save.graphics.display_mode  = dp.display_mode
	g.save.graphics.monitor_index = dp.monitor_index
	g.save.graphics.resolution    = dp.resolution

	graphics_apply_display_mode(dp.display_mode, dp.monitor_index, dp.resolution)
	dp.dirty         = false
	dp.confirm_open  = true
	dp.confirm_timer = DISPLAY_CONFIRM_SECONDS
}

graphics_confirm_display_apply :: proc(g: ^Game_State) {
	g.display_pending.confirm_open  = false
	g.display_pending.confirm_timer = 0
	g.display_pending.dirty         = false
	save_write(g)
}

graphics_revert_display_apply :: proc(g: ^Game_State) {
	dp := &g.display_pending
	g.save.graphics.display_mode  = dp.prev_mode
	g.save.graphics.monitor_index = dp.prev_monitor
	g.save.graphics.resolution    = dp.prev_resolution
	graphics_apply_display_mode(dp.prev_mode, dp.prev_monitor, dp.prev_resolution)
	dp.display_mode  = dp.prev_mode
	dp.monitor_index = dp.prev_monitor
	dp.resolution    = dp.prev_resolution
	dp.confirm_open  = false
	dp.confirm_timer = 0
	dp.dirty         = false
}

graphics_reset_all_to_defaults :: proc(g: ^Game_State) {
	prev_mode := g.save.graphics.display_mode
	prev_mon  := g.save.graphics.monitor_index
	prev_res  := g.save.graphics.resolution

	g.save.graphics = graphics_detect_defaults()
	g.save.sfx_volume   = 0.72
	g.save.music_volume = 0.32
	g.save.vo_volume    = 0.90
	g.save.difficulty   = .Classic_Bro
	g.save.shake_level  = .Full
	g.save.gore_level   = .Maximum
	g.save.crt_scanlines = false
	g.save.mute_in_background = true
	g.save.bg_mute_initialized = true

	audio_set_volumes(g.save.sfx_volume, g.save.music_volume, g.save.vo_volume)
	graphics_apply_runtime_settings(g)
	if prev_mode != g.save.graphics.display_mode || prev_mon != g.save.graphics.monitor_index || prev_res != g.save.graphics.resolution {
		graphics_apply_display_mode(g.save.graphics.display_mode, g.save.graphics.monitor_index, g.save.graphics.resolution)
	}
	graphics_sync_pending_from_saved(g)
	g.display_pending.confirm_open = false
	save_write(g)
}

// ============================================================================
// Performance Telemetry Overlay (OFF / FPS ONLY / FULL TELEMETRY, F9 toggle)
// ============================================================================
perf_overlay_update :: proc(g: ^Game_State, dt: f32) {
	g.options_preview_t += dt
	ms := clamp(dt * 1000.0, 0.2, 200.0)
	if g.perf_frame_ms <= 0.1 {
		g.perf_frame_ms = ms
		g.perf_smooth_fps = 1000.0 / ms
	} else {
		g.perf_frame_ms = g.perf_frame_ms * 0.90 + ms * 0.10
		inst_fps := 1000.0 / max(g.perf_frame_ms, 0.1)
		g.perf_smooth_fps = g.perf_smooth_fps * 0.88 + inst_fps * 0.12
	}
	if g.flash_overlay_alpha > 0 {
		g.flash_overlay_alpha = max(0, g.flash_overlay_alpha - dt * 3.8)
	}
	if g.display_pending.confirm_open {
		g.display_pending.confirm_timer -= dt
		if g.display_pending.confirm_timer <= 0 {
			graphics_revert_display_apply(g)
			audio_play(.Menu_Move, 0.78)
		}
	}
}

perf_overlay_render :: proc(g: ^Game_State, sw, sh: f32) {
	mode := g.save.graphics.perf_overlay
	if mode == .Off { return }

	s := max(0.75, sh / 960.0)
	fps := i32(math.round(g.perf_smooth_fps))
	if fps <= 0 { fps = rl.GetFPS() }
	ms := g.perf_frame_ms if g.perf_frame_ms > 0.1 else 8.3

	fps_col := rl.Color{92, 255, 148, 255}
	if fps < 55 { fps_col = {255, 214, 72, 255} }
	if fps < 30 { fps_col = {255, 84, 76, 255} }

	if mode == .Fps_Only {
		bw := 164.0 * s
		bh := 34.0 * s
		bx := sw - bw - 16.0 * s
		by := sh - bh - 16.0 * s
		rl.DrawRectangle(i32(bx), i32(by), i32(bw), i32(bh), {10, 14, 24, 215})
		rl.DrawRectangleLinesEx({bx, by, bw, bh}, 2.0, {68, 92, 130, 230})
		ui_draw_text(fmt.ctprintf("%3d FPS  |  %.1fms", fps, ms), i32(bx + 12 * s), i32(by + 8 * s), i32(15 * s), fps_col, .Pixel)
		return
	}

	// FULL TELEMETRY CARD (bottom-right)
	active_p, active_g, active_l, active_e: i32
	for i in 0 ..< MAX_PARTICLES { if g.particles[i].active { active_p += 1 } }
	for i in 0 ..< MAX_GIBS      { if g.gibs[i].active      { active_g += 1 } }
	for i in 0 ..< MAX_LIGHTS    { if g.lights[i].active    { active_l += 1 } }
	for i in 0 ..< MAX_ENEMIES   { if g.enemies[i].active   { active_e += 1 } }

	rw := rl.GetRenderWidth()
	rh := rl.GetRenderHeight()
	dpi := f32(rw) / max(sw, 1.0)

	bw := 332.0 * s
	bh := 116.0 * s
	bx := sw - bw - 16.0 * s
	by := sh - bh - 16.0 * s
	rl.DrawRectangle(i32(bx), i32(by), i32(bw), i32(bh), {10, 14, 24, 224})
	rl.DrawRectangleLinesEx({bx, by, bw, bh}, 2.0, {88, 168, 255, 235})
	rl.DrawRectangle(i32(bx), i32(by), i32(bw), i32(4 * s), fps_col)

	cap_v := graphics_fps_target_value(g.save.graphics.fps_limit)
	cap_str: cstring = "UNLIM" if cap_v == 0 else fmt.ctprintf("%d", cap_v)
	vs_str: cstring = "ON" if g.save.graphics.vsync else "OFF"
	ui_draw_text(fmt.ctprintf("%3d FPS (%.1fms)  CAP:%s  VSYNC:%s", fps, ms, cap_str, vs_str),
		i32(bx + 12 * s), i32(by + 12 * s), i32(14 * s), fps_col, .Pixel)

	preset_names := [Graphics_Preset]cstring{.Low = "LOW", .Medium = "MED", .High = "HIGH", .Ultra = "ULTRA", .Custom = "CUSTOM"}
	flt_str: cstring = "PIXEL" if g.save.graphics.texture_filter == .Crisp_Pixel else "SMOOTH"
	ui_draw_text(fmt.ctprintf("RES: %dx%d (PHY %dx%d @%.1fx)", i32(sw), i32(sh), rw, rh, dpi),
		i32(bx + 12 * s), i32(by + 36 * s), i32(12 * s), {198, 222, 246, 255}, .UI)
	ui_draw_text(fmt.ctprintf("PRESET: %s  |  FILTER: %s  |  [F9] HIDE", preset_names[g.save.graphics.preset], flt_str),
		i32(bx + 12 * s), i32(by + 56 * s), i32(12 * s), {255, 224, 96, 255}, .UI)

	// Frametime progress bar
	bar_x := bx + 12 * s
	bar_y := by + 78 * s
	bar_w := bw - 24 * s
	bar_h := 8.0 * s
	rl.DrawRectangle(i32(bar_x), i32(bar_y), i32(bar_w), i32(bar_h), {22, 30, 48, 240})
	fill_ratio := clamp(ms / 33.3, 0.04, 1.0)
	rl.DrawRectangle(i32(bar_x), i32(bar_y), i32(bar_w * fill_ratio), i32(bar_h), fps_col)

	total_objs := g.perf_drawn_objs + g.perf_culled_objs
	cull_pct := (g.perf_culled_objs * 100) / max(total_objs, 1)
	ui_draw_text(fmt.ctprintf("PRT:%d  GIB:%d  LGT:%d  CULL:%d%%",
		active_p, active_g, active_l, cull_pct),
		i32(bx + 12 * s), i32(by + 92 * s), i32(12 * s), {168, 198, 232, 255}, .UI)
}

// World 2D Post-Overlays (Vignette, 1-Draw-Call CRT Scanlines/Cabinet, Explosion Flash — Zero GLSL Shaders!)
render_world_post_overlays :: proc(g: ^Game_State, sw, sh: f32) {
	// 1. Screen Vignette (2D layered border frame, zero shaders)
	switch g.save.graphics.vignette {
	case .Off:
	case .Subtle:
		rl.DrawRectangleLinesEx({0, 0, sw, sh}, max(10.0, sh * 0.016), {6, 8, 14, 72})
		rl.DrawRectangleGradientV(0, 0, i32(sw), i32(sh * 0.08), {6, 8, 16, 62}, {6, 8, 16, 0})
		rl.DrawRectangleGradientV(0, i32(sh * 0.90), i32(sw), i32(sh * 0.10), {6, 8, 16, 0}, {6, 8, 16, 84})
	case .Cinematic:
		rl.DrawRectangleLinesEx({0, 0, sw, sh}, max(18.0, sh * 0.028), {4, 6, 12, 138})
		rl.DrawRectangleGradientV(0, 0, i32(sw), i32(sh * 0.14), {4, 6, 12, 118}, {4, 6, 12, 0})
		rl.DrawRectangleGradientV(0, i32(sh * 0.84), i32(sw), i32(sh * 0.16), {4, 6, 12, 0}, {4, 6, 12, 145})
	}

	// 2. 1-Draw-Call CRT Arcade Overlay (Repeating 1x4 GPU scanline texture!)
	if g.save.graphics.crt_mode != .Off {
		tex := ensure_crt_scanline_texture()
		alpha: u8 = 48 if g.save.graphics.crt_mode == .Scanlines else 72
		step := f32(max(i32(3), i32(sh / (360.0 if g.save.graphics.crt_mode == .Scanlines else 320.0))))
		if tex.id != 0 {
			// 1 single GPU textured quad for the entire screen!
			src_h := (sh / step) * 4.0
			rl.DrawTexturePro(tex, {0, 0, 1.0, src_h}, {0, 0, sw, sh}, {0, 0}, 0, {255, 255, 255, alpha})
		}
		if g.save.graphics.crt_mode == .Scanlines {
			rl.DrawRectangleLinesEx({0, 0, sw, sh}, 12, {8, 6, 14, 75})
		} else {
			rl.DrawRectangle(0, 0, i32(sw), i32(sh), {28, 18, 42, 14})
			rl.DrawRectangleLinesEx({0, 0, sw, sh}, max(20.0, sh * 0.026), {8, 8, 14, 195})
			rl.DrawRectangleLinesEx({max(18.0, sh * 0.024), max(18.0, sh * 0.024), sw - max(36.0, sh * 0.048), sh - max(36.0, sh * 0.048)}, 3.0, {110, 145, 195, 78})
		}
	}

	// 3. Explosion Impact Flash (Photosensitivity / Comfort controlled)
	if g.flash_overlay_alpha > 0.01 && g.save.graphics.explosion_flash != .Off {
		scale: f32 = 1.0 if g.save.graphics.explosion_flash == .Full else 0.42
		a := u8(clamp(g.flash_overlay_alpha * scale * 92.0, 0.0, 105.0))
		if a > 1 {
			rl.DrawRectangle(0, 0, i32(sw), i32(sh), {255, 240, 198, a})
		}
	}
}

// Global 2D Brightness Calibration Overlay (0.80 .. 1.20, works across Menus, Cutscenes & Gameplay)
render_brightness_overlay :: proc(g: ^Game_State, sw, sh: f32) {
	b := clamp(g.save.graphics.brightness, 0.80, 1.20)
	if b < 0.995 {
		dark_a := u8(clamp((1.0 - b) * 2.2 * 255.0, 0.0, 128.0))
		rl.DrawRectangle(0, 0, i32(sw), i32(sh), {0, 0, 0, dark_a})
	} else if b > 1.005 {
		bright_a := u8(clamp((b - 1.0) * 1.45 * 255.0, 0.0, 78.0))
		rl.BeginBlendMode(.ADDITIVE)
		rl.DrawRectangle(0, 0, i32(sw), i32(sh), {255, 255, 255, bright_a})
		rl.EndBlendMode()
	}
}
