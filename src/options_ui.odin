package main

import "core:fmt"
import "core:math"
import rl "vendor:raylib"

// ============================================================================
// BROCALYPSE NOW — 4-Tab AAA PC Options Screen ("Full Kit", Zero GLSL)
// Tabs: DISPLAY | GRAPHICS | AUDIO | GAMEPLAY
// - Live 2K Engine Visual Preview Box (responds to every setting in real time!)
// - 15-Second Display Apply / Auto-Revert Confirmation Modal
// - Smart First-Launch Auto-Detect + Reset to Defaults
// ============================================================================

@(private="file")
Opt_Impact :: enum u8 {
	None,
	Low,
	Medium,
	High,
}

@(private="file")
Opt_Meta :: struct {
	title:  cstring,
	desc:   string,
	impact: Opt_Impact,
}

@(private="file")
opt_tab_row_count :: proc(tab: i32) -> i32 {
	switch tab {
	case 0: return 7  // Display
	case 1: return 11 // Graphics
	case 2: return 5  // Audio (3 sliders + Mute in Background + Test Roar)
	case 3: return 7  // Gameplay & HUD
	}
	return 7
}

@(private="file")
opt_get_meta :: proc(tab, row: i32) -> Opt_Meta {
	switch tab {
	case 0: // DISPLAY
		switch row {
		case 0: return {"DISPLAY MODE", "Borderless Fullscreen delivers instant Alt-Tab and native Retina/2K sharpness. Exclusive Fullscreen locks monitor output. Press APPLY to test with a 15s safety timer.", .None}
		case 1: return {"TARGET MONITOR", "Choose which connected display runs Brocalypse Now. Press APPLY to move the window safely with automatic 15s revert.", .None}
		case 2: return {"RESOLUTION", "Sets Windowed or Exclusive Fullscreen dimensions, including native 1280x800 for Steam Deck and 2560x1440 / 4K UHD for desktops.", .Medium}
		case 3: return {"VSYNC", "Synchronizes frame delivery with your monitor refresh rate to eliminate screen tearing. Disable for minimum input latency.", .Low}
		case 4: return {"FRAME RATE LIMIT", "Caps maximum render FPS (30-240 or Unlimited) while keeping deterministic 60Hz arcade physics locked.", .Low}
		case 5: return {"TEXTURE FILTERING", "Crisp Pixel (Nearest-Neighbor) keeps authentic razor-sharp 2K Hi-Bit pixel edges. Smooth HD (Bilinear) softens pixel edges for a painted look.", .None}
		case 6: return {"PERFORMANCE OVERLAY [F9]", "Displays live FPS, frame time in ms, physical Retina/DPI resolution, and active particle/gib/light budgets.", .None}
		}
	case 1: // GRAPHICS
		switch row {
		case 0: return {"QUALITY PRESET", "One-click master profile scaling particles, lighting, weather, parallax, grounding, and debris. Editing any knob switches to CUSTOM.", .High}
		case 1: return {"PARTICLE DENSITY", "Controls smoke, fire, spark, and blast particle counts (35% Low up to 150% Ultra Overdrive) and active particle budget.", .High}
		case 2: return {"DYNAMIC LIGHTING", "Controls additive explosion glows, muzzle light flashes, night searchlight beams, campfires, and ambient bunker lamps.", .Medium}
		case 3: return {"BIOME WEATHER FX", "Toggles drifting alpine snow in Act 2, slanted midnight rain in Act 3, and rising volcanic ash & embers in Act 4.", .Low}
		case 4: return {"PARALLAX DEPTH", "Adjusts multi-layer 2K background depth: Static sky only, 2-layer Simplified, or Full 3-Layer scrolling parallax.", .Low}
		case 5: return {"SHADOWS & FOREGROUND TURF", "Renders grounded contact shadows beneath every Bro, enemy, prop, and boss plus overlapping 2K grass/snow tufts.", .Low}
		case 6: return {"DEBRIS & SHELL CASINGS", "Scales destructible terrain rubble chunks and ejecting brass bullet casings across heavy firefights.", .Medium}
		case 7: return {"CRT ARCADE OVERLAY [F6]", "Adds authentic 80s retro scanlines or a full Arcade Cabinet CRT monitor bezel with subtle phosphor tint.", .Low}
		case 8: return {"SCREEN VIGNETTE", "Frames the battlefield with subtle or dramatic cinematic edge darkening so explosions and actors pop.", .None}
		case 9: return {"BRIGHTNESS CALIBRATION", "Adjusts overall display brightness (80% to 120%) using a clean 2D calibration pass across gameplay, menus, and comics.", .None}
		case 10: return {"EXPLOSION IMPACT FLASH", "Controls brief screen flash intensity on massive explosions. Set to REDUCED or OFF for visual comfort & photosensitivity.", .None}
		}
	case 2: // AUDIO
		switch row {
		case 0: return {"SFX VOLUME", "Controls weapon gunfire, explosions, tile destruction, chainsaws, footsteps, and arcade UI clicks.", .None}
		case 1: return {"MUSIC VOLUME", "Controls the brutal 80s action-arcade heavy metal soundtrack across all 4 Acts, boss arenas, and story comics.", .None}
		case 2: return {"VOICEOVER VOLUME", "Independent mixer channel for the Broforce-style Monster Announcer, 6 Bro callouts, enemy radio chatter, and story VO.", .None}
		case 3: return {"MUTE IN BACKGROUND", "Automatically mutes game audio when Alt-Tabbing or minimizing the window. Great for laptops, Steam Deck, and multi-tasking.", .None}
		case 4: return {"TEST MONSTER ANNOUNCER", "Auditions a random Monster Announcer roar immediately at your current Voiceover mix level.", .None}
		}
	case 3: // GAMEPLAY & HUD
		switch row {
		case 0: return {"CAMPAIGN DIFFICULTY", "Recruit (6 lives, -25% enemy HP), Classic Bro (4 lives, balanced), or Hardcore (3 lives, +35% enemy HP, +30% Freedom Score!).", .None}
		case 1: return {"CAMERA ZOOM (FOV)", "Adjusts gameplay camera zoom: Close (115%) for huge arcade sprites, Default (100%), or Wide Tactical (85%) for extra battlefield sightlines.", .None}
		case 2: return {"HUD SCALE", "Resizes tactical portraits, ammo bars, timers, and floating callouts. Large / Deck (115%) boosts legibility on Steam Deck & TVs.", .None}
		case 3: return {"SCREEN SHAKE (COMFORT)", "Scales explosion and recoil camera shake (100% / 50% / OFF). Supports Steam Camera Comfort accessibility.", .None}
		case 4: return {"GORE & GIBS LEVEL", "Maximum (full 2K Broforce gibs & blood), Classic (lighter splatter), or OFF (Streamer Safe: clean arcade sparks & puffs only!).", .Low}
		case 5: return {"COMBAT CALLOUTS", "Controls floating world combat text popups (ON, MINIMAL for major events only, or OFF for a clean battlefield).", .None}
		case 6: return {"ENEMY HEALTH BARS", "Shows compact health bars above enemies ALWAYS, only when DAMAGED, or BOSS ONLY for pure retro arcade immersion.", .None}
		}
	}
	return {"OPTIONS", "Configure Brocalypse Now settings.", .None}
}

@(private="file")
draw_live_engine_preview :: proc(g: ^Game_State, rx, ry, rw, rh, s: f32) {
	t := g.options_preview_t
	gfx := &g.save.graphics

	// Frame background
	rl.DrawRectangle(i32(rx), i32(ry), i32(rw), i32(rh), {18, 24, 42, 255})

	// 1. Live Parallax Background inside Preview Viewport (respects Parallax Depth!)
	bart := g_sprites.biomes[.Jungle]
	scroll_x := 0.0 if gfx.parallax == .Static else t * 26.0
	if bart.bg_sky.id != 0 {
		draw_sub_par :: proc(tex: rl.Texture2D, rx, ry, rw, rh, ox: f32, tint: rl.Color = rl.WHITE) {
			if tex.id == 0 { return }
			tw := f32(tex.width)
			th := f32(tex.height)
			u := math.mod(ox, tw)
			if u < 0 { u += tw }
			// Slice single seamless window of texture to stay 100% inside [rx..rx+rw] without needing scissor!
			src_w := min(tw, th * (rw / max(rh, 1.0)))
			if u + src_w <= tw {
				rl.DrawTexturePro(tex, {u, 0, src_w, th}, {rx, ry, rw, rh}, {0, 0}, 0, tint)
			} else {
				w1 := tw - u
				frac1 := w1 / src_w
				rl.DrawTexturePro(tex, {u, 0, w1, th}, {rx, ry, rw * frac1, rh}, {0, 0}, 0, tint)
				rl.DrawTexturePro(tex, {0, 0, src_w - w1, th}, {rx + rw * frac1, ry, rw * (1.0 - frac1), rh}, {0, 0}, 0, tint)
			}
		}
		draw_sub_par(bart.bg_sky, rx, ry, rw, rh, scroll_x * 0.4)
		if gfx.parallax == .Simplified || gfx.parallax == .Full {
			draw_sub_par(bart.bg_mid, rx, ry, rw, rh, scroll_x * 1.4)
		}
		if gfx.parallax == .Full {
			draw_sub_par(bart.bg_near, rx, ry, rw, rh, scroll_x * 2.8)
		}
	} else {
		rl.DrawRectangleGradientV(i32(rx), i32(ry), i32(rw), i32(rh), {38, 46, 78, 255}, {210, 102, 54, 255})
	}

	// 2. Ground 2K Jungle Earth Tiles across bottom of preview box
	tile_sz := clamp(rh * 0.21, 28.0, 48.0)
	floor_y := ry + rh - tile_sz
	cols := i32(math.ceil(rw / tile_sz))
	for ci in 0 ..< cols {
		tx := rx + f32(ci) * tile_sz
		tw := min(tile_sz, rx + rw - tx)
		if tw <= 1 { break }
		if bart.earth_3x2.id != 0 {
			vx := f32(ci % 3) * 64.0
			sw_src := 64.0 * (tw / tile_sz)
			rl.DrawTexturePro(bart.earth_3x2, {vx, 0, sw_src, 64.0}, {tx, floor_y, tw, tile_sz}, {0, 0}, 0, rl.WHITE)
		} else {
			rl.DrawRectangle(i32(tx), i32(floor_y), i32(tw), i32(tile_sz), {92, 68, 44, 255})
			rl.DrawRectangle(i32(tx), i32(floor_y), i32(tw), 5, {78, 152, 64, 255})
		}
	}

	// 3. Camera Zoom Preview Scale + Grounded Actors (2K Rambro + Alert Trooper!)
	zoom_preview := graphics_camera_zoom_mult(gfx.camera_zoom)
	actor_sz := clamp(rh * 0.44 * zoom_preview, 54.0, rh * 0.62)
	bro_x := rx + rw * 0.28
	enm_x := rx + rw * 0.72
	feet_y := floor_y + 2.0

	// Contact Shadows (live toggle!)
	if gfx.shadows_turf != .Off {
		rl.DrawEllipse(i32(bro_x), i32(feet_y), actor_sz * 0.26, 4.0, {8, 10, 14, 145})
		rl.DrawEllipse(i32(enm_x), i32(feet_y), actor_sz * 0.24, 4.0, {8, 10, 14, 145})
	}

	// Animated 2K Rambro
	bro_tex := g_sprites.bro_anims[.Rambro]
	if bro_tex.id != 0 {
		firing := math.mod(t, 2.2) > 1.35
		frame: i32 = 11 if firing else (2 + i32(math.floor(t * 7.0)) % 6)
		col := frame % 4
		row := frame / 4
		src := rl.Rectangle{f32(col) * ANIM_CELL_SZ, f32(row) * ANIM_CELL_SZ, ANIM_CELL_SZ, ANIM_CELL_SZ}
		rl.DrawTexturePro(bro_tex, src, {bro_x, feet_y + 1.5, actor_sz, actor_sz}, {actor_sz * 0.5, actor_sz * HIBIT_160_BOT_RATIO}, 0, rl.WHITE)
		// Muzzle flash + tracers during fire phase!
		if firing && g_sprites.vfx_atlas.id != 0 {
			mpos := Vec2{bro_x + actor_sz * 0.38, feet_y - actor_sz * 0.40}
			draw_vfx_sprite_preview(Vfx_Id.M60_Muzzle, mpos, actor_sz * 0.34, actor_sz * 0.34)
		}
	}

	// Animated 2K Enemy Trooper
	enm_tex := g_sprites.enemy_anims[.Mook]
	if enm_tex.id != 0 {
		eframe := i32(math.floor(t * 5.0)) % 4 + 1
		src := rl.Rectangle{f32(eframe % 4) * ANIM_CELL_SZ, f32(eframe / 4) * ANIM_CELL_SZ, -ANIM_CELL_SZ, ANIM_CELL_SZ}
		rl.DrawTexturePro(enm_tex, src, {enm_x, feet_y + 1.5, actor_sz * 0.96, actor_sz * 0.96}, {actor_sz * 0.48, actor_sz * 0.96 * HIBIT_160_BOT_RATIO}, 0, rl.WHITE)
	}

	// Foreground Turf Overlap (live toggle!)
	if gfx.shadows_turf == .Shadows_And_Turf && g_sprites.terrain_decals_atlas.id != 0 {
		tsrc := grid4x2_src_rect(6, 96.0)
		tw := actor_sz * 0.48
		th := tw * 0.45
		rl.DrawTexturePro(g_sprites.terrain_decals_atlas, tsrc, {bro_x - tw * 0.5, feet_y - th * 0.72, tw, th}, {0, 0}, 0, {242, 250, 236, 225})
		rl.DrawTexturePro(g_sprites.terrain_decals_atlas, tsrc, {enm_x - tw * 0.5, feet_y - th * 0.72, tw, th}, {0, 0}, 0, {242, 250, 236, 225})
	}

	// Enemy Health Bar preview (live toggle!)
	if gfx.enemy_hp_bars != .Boss_Only {
		hb_w := 36.0 * s
		hb_h := 5.0 * s
		hb_x := enm_x - hb_w * 0.5
		hb_y := feet_y - actor_sz * 0.88
		ratio: f32 = 0.62 if gfx.enemy_hp_bars == .Damaged_Only else 1.0
		rl.DrawRectangleRec({hb_x - 1, hb_y - 1, hb_w + 2, hb_h + 2}, {8, 10, 14, 225})
		rl.DrawRectangleRec({hb_x, hb_y, hb_w * ratio, hb_h}, {255, 206, 62, 255} if ratio < 0.8 else {96, 240, 118, 255})
	}

	// 4. Live Particles & Debris preview (count scales directly with Particle Density & Debris!)
	p_cnt := i32(math.round(14.0 * graphics_particle_density_mult(gfx.particle_density)))
	mid_x := rx + rw * 0.51
	mid_y := feet_y - actor_sz * 0.42
	for i in 0 ..< p_cnt {
		fi := f32(i)
		cyc := math.mod(t * 1.45 + fi * 0.17, 1.0)
		ang := fi * 2.399
		px := clamp(mid_x + math.cos(ang) * cyc * (rw * 0.16), rx + 6, rx + rw - 6)
		py := clamp(mid_y + math.sin(ang) * cyc * (rh * 0.24) - cyc * 14.0, ry + 6, floor_y - 3)
		sz := max(2.0, (1.0 - cyc) * 5.0 * s)
		a := u8(clamp((1.0 - cyc) * 235.0, 0, 235))
		col := rl.Color{255, 212, 72, a} if (i % 2 == 0) else rl.Color{255, 112, 38, a}
		if g.save.gore_level == .Maximum && i % 4 == 3 { col = {215, 26, 32, a} }
		rl.DrawRectangleRec({px, py, sz, sz}, col)
	}
	// Shell casings / rubble dots (respects Debris setting)
	deb_cnt := 2 if gfx.debris == .Low else (5 if gfx.debris == .Standard else 9)
	for di in 0 ..< deb_cnt {
		fdi := f32(di)
		dx := clamp(bro_x - 10.0 + math.mod(fdi * 17.3 - t * 22.0, rw * 0.22), rx + 8, rx + rw - 8)
		dy := clamp(feet_y - 6.0 - math.abs(math.sin(t * 4.5 + fdi)) * 18.0, ry + 8, floor_y - 2)
		rl.DrawRectangleRec({dx, dy, 3.0 * s, 2.5 * s}, {245, 210, 88, 220} if di % 2 == 0 else {132, 98, 66, 220})
	}

	// 5. Live Weather Embers / Rain / Snow inside Preview (respects Weather FX!)
	if gfx.weather != .Off {
		w_cnt := 10 if gfx.weather == .Light else 22
		for wi in 0 ..< w_cnt {
			fwi := f32(wi)
			wx := rx + 4.0 + math.mod(fwi * 37.3 - t * 48.0, max(rw - 8.0, 10.0))
			if wx < rx + 4.0 { wx += max(rw - 8.0, 10.0) }
			wy := ry + 4.0 + math.mod(fwi * 29.1 + t * 62.0, max(rh - 12.0, 10.0))
			rl.DrawRectangleRec({wx, wy, 2.5, 2.5}, {235, 246, 255, 175})
		}
	}

	// 6. Live Additive Dynamic Lighting Glow (respects Dynamic Lighting!)
	if gfx.lighting != .Off {
		pulse := 0.78 + 0.22 * math.sin(t * 5.2)
		rad := (rh * 0.30 if gfx.lighting == .Standard else rh * 0.44) * pulse
		al := u8(120 if gfx.lighting == .Standard else 175)
		rl.BeginBlendMode(.ADDITIVE)
		rl.DrawCircleGradient({mid_x, mid_y}, rad, {255, 184, 62, al}, {255, 120, 24, 0})
		rl.EndBlendMode()
	}

	// 7. Live Combat Callout Preview (respects Callouts!)
	if gfx.callouts != .Off {
		ctext: cstring = "LIBERATED!" if gfx.callouts == .Minimal else "BOOM! +120"
		cy := feet_y - actor_sz * 1.02 - math.sin(t * 3.0) * 3.0
		if cy > ry + 20.0 {
			ui_draw_text_centered(ctext, i32(mid_x), i32(cy), i32(14 * s), {255, 232, 82, 245}, .Display)
		}
	}

	// 8. Live 2D Vignette & CRT Overlay inside the Preview Window!
	if gfx.vignette == .Subtle {
		rl.DrawRectangleLinesEx({rx, ry, rw, rh}, 6.0, {6, 8, 14, 95})
	} else if gfx.vignette == .Cinematic {
		rl.DrawRectangleLinesEx({rx, ry, rw, rh}, 12.0, {4, 6, 12, 165})
	}
	if gfx.crt_mode != .Off {
		a := u8(55 if gfx.crt_mode == .Scanlines else 88)
		for y := i32(ry); y < i32(ry + rh); y += 3 {
			rl.DrawRectangle(i32(rx), y, i32(rw), 1, {0, 0, 0, a})
		}
		if gfx.crt_mode == .Arcade_Cabinet {
			rl.DrawRectangleLinesEx({rx, ry, rw, rh}, 9.0, {10, 10, 16, 200})
		}
	}

	// Preview Header Badges (dynamically measured so text never clips!)
	live_lbl: cstring = "LIVE 2K PREVIEW"
	lw := ui_measure_text(live_lbl, i32(11 * s), .Pixel) + i32(16 * s)
	rl.DrawRectangle(i32(rx + 8 * s), i32(ry + 8 * s), lw, i32(22 * s), {10, 14, 24, 222})
	ui_draw_text(live_lbl, i32(rx + 16 * s), i32(ry + 12 * s), i32(11 * s), {115, 235, 255, 255}, .Pixel)

	preset_lbls := [Graphics_Preset]cstring{.Low = "LOW", .Medium = "MEDIUM", .High = "HIGH", .Ultra = "ULTRA 2K", .Custom = "CUSTOM"}
	badge := fmt.ctprintf("%s  |  %s", preset_lbls[gfx.preset], "PIXEL" if gfx.texture_filter == .Crisp_Pixel else "SMOOTH")
	bw := ui_measure_text(badge, i32(11 * s), .Pixel) + i32(14 * s)
	rl.DrawRectangle(i32(rx + rw - f32(bw) - 8 * s), i32(ry + 8 * s), bw, i32(22 * s), {10, 14, 24, 215})
	ui_draw_text(badge, i32(rx + rw - f32(bw) - 1 * s), i32(ry + 12 * s), i32(11 * s), {255, 224, 72, 255}, .Pixel)

	rl.DrawRectangleLinesEx({rx, ry, rw, rh}, 2.5, {105, 198, 255, 235})
}

@(private="file")
draw_vfx_sprite_preview :: proc(vfx: Vfx_Id, pos: Vec2, w, h: f32) {
	if g_sprites.vfx_atlas.id == 0 { return }
	src := vfx_src_rect(vfx)
	rl.DrawTexturePro(g_sprites.vfx_atlas, src, {pos.x, pos.y, w, h}, {w * 0.5, h * 0.5}, 0, rl.WHITE)
}

// ============================================================================
// MAIN 4-TAB AAA OPTIONS SCREEN
// ============================================================================
ui_options_screen :: proc(g: ^Game_State, sw, sh: f32, allow_input: bool) {
	if g.options_return_screen == .Paused {
		rl.DrawRectangle(0, 0, i32(sw), i32(sh), {6, 8, 16, 206})
	} else {
		bg_tex := g_sprites.usa_campaign_bg_2k if g_sprites.usa_campaign_bg_2k.id != 0 else g_sprites.menu_bg_2k
		if bg_tex.id != 0 {
			scale := max(sw / f32(bg_tex.width), sh / f32(bg_tex.height)) * 1.03
			dw, dh := f32(bg_tex.width) * scale, f32(bg_tex.height) * scale
			rl.DrawTexturePro(bg_tex, {0, 0, f32(bg_tex.width), f32(bg_tex.height)}, {(sw - dw) * 0.5, (sh - dh) * 0.5, dw, dh}, {0, 0}, 0, rl.WHITE)
			rl.DrawRectangleGradientV(0, 0, i32(sw), i32(sh), {10, 14, 26, 178}, {14, 10, 18, 218})
		} else {
			rl.DrawRectangle(0, 0, i32(sw), i32(sh), {12, 16, 28, 255})
		}
	}

	s := max(0.72, sh / 900.0)
	mx := f32(rl.GetMouseX())
	my := f32(rl.GetMouseY())
	modal_blocking := g.display_pending.confirm_open
	ui_active := allow_input && !modal_blocking
	mouse_click := ui_active && rl.IsMouseButtonPressed(.LEFT)
	mouse_down  := ui_active && rl.IsMouseButtonDown(.LEFT)

	pad := 36.0 * s
	panel_w := min(sw - pad * 2, 1240.0 * s)
	px := (sw - panel_w) * 0.5

	// 1. TOP HEADER & 4 AAA TABS (DISPLAY | GRAPHICS | AUDIO | GAMEPLAY)
	hdr_h := 72.0 * s
	draw_hibit_panel(px, 20 * s, panel_w, hdr_h, s, {255, 224, 72, 255}, {14, 20, 38, 244}, true)
	draw_usa_emblem(1, px + 36 * s, 56 * s, 46 * s)
	ui_draw_text("AAA OPTIONS", i32(px + 68 * s), i32(34 * s), i32(25 * s), {255, 232, 82, 255}, .Display)
	ui_draw_text("[Q / E] SWITCH TAB", i32(px + 70 * s), i32(64 * s), i32(11 * s), {165, 204, 238, 235}, .Pixel)

	tab_names := [4]cstring{"DISPLAY", "GRAPHICS", "AUDIO", "GAMEPLAY"}
	tab_cols  := [4]rl.Color{{112, 222, 255, 255}, {255, 204, 68, 255}, {118, 248, 165, 255}, {255, 112, 92, 255}}
	tab_w := min(176.0 * s, (panel_w - 300.0 * s) / 4.0)
	tab_gap := 10.0 * s
	tabs_total := tab_w * 4.0 + tab_gap * 3.0
	tabs_x0 := px + panel_w - tabs_total - 18.0 * s

	if ui_active {
		if rl.IsKeyPressed(.Q) {
			g.options_tab = (g.options_tab + 3) % 4
			g.options_cursor = 0
			g.options_scroll = 0
			audio_play(.Menu_Move, 0.94)
		}
		if rl.IsKeyPressed(.E) || rl.IsKeyPressed(.TAB) {
			g.options_tab = (g.options_tab + 1) % 4
			g.options_cursor = 0
			g.options_scroll = 0
			audio_play(.Menu_Move, 1.06)
		}
	}

	for tn, ti in tab_names {
		tx := tabs_x0 + f32(ti) * (tab_w + tab_gap)
		ty := 31.0 * s
		th := 48.0 * s
		hov := mx >= tx && mx <= tx + tab_w && my >= ty && my <= ty + th
		if ui_active && hov && mouse_click {
			g.options_tab = i32(ti)
			g.options_cursor = 0
			g.options_scroll = 0
			audio_play(.Menu_Select, 1.04)
		}
		active := g.options_tab == i32(ti)
		draw_hibit_panel(tx, ty, tab_w, th, s * 0.72,
			tab_cols[ti] if active else ({140, 162, 198, 230} if hov else {64, 78, 108, 200}),
			{30, 44, 72, 245} if active else {16, 22, 38, 222}, active)
		ui_draw_text_centered(tn, i32(tx + tab_w * 0.5), i32(ty + 14 * s), i32(16 * s),
			tab_cols[ti] if active else (rl.WHITE if hov else {182, 196, 218, 235}), .Display)
	}

	// Row navigation & scroll management
	row_count := opt_tab_row_count(g.options_tab)
	g.options_cursor = clamp(g.options_cursor, 0, row_count - 1)
	if ui_active {
		if rl.IsKeyPressed(.DOWN) || rl.IsKeyPressed(.S) {
			g.options_cursor = (g.options_cursor + 1) % row_count
			audio_play(.Menu_Move, 1.0)
		}
		if rl.IsKeyPressed(.UP) || rl.IsKeyPressed(.W) {
			g.options_cursor = (g.options_cursor + row_count - 1) % row_count
			audio_play(.Menu_Move, 1.0)
		}
	}

	// 2. MAIN TWO-COLUMN BODY
	body_y := 106.0 * s
	body_h := sh - body_y - 82.0 * s
	left_w := (panel_w - 20.0 * s) * 0.56
	right_x := px + left_w + 20.0 * s
	right_w := panel_w - left_w - 20.0 * s

	draw_hibit_panel(px, body_y, left_w, body_h, s, tab_cols[g.options_tab], {14, 20, 34, 238})

	// Left header strip
	tab_subtitles := [4]cstring{
		"DISPLAY, RESOLUTION, VSYNC & PERFORMANCE TELEMETRY",
		"2K HI-BIT QUALITY PRESETS, LIGHTING, WEATHER & 2D POST-FX",
		"INDEPENDENT 3-CHANNEL MIXER & MONSTER ANNOUNCER",
		"DIFFICULTY, CAMERA FOV, HUD SCALE & STEAM ACCESSIBILITY",
	}
	ui_draw_text(tab_subtitles[g.options_tab], i32(px + 20 * s), i32(body_y + 15 * s), i32(13 * s), tab_cols[g.options_tab], .Pixel)
	rl.DrawRectangle(i32(px + 18 * s), i32(body_y + 38 * s), i32(left_w - 36 * s), 2, {56, 74, 108, 210})

	// Compute visible rows for smooth scrolling (works cleanly on both 720p & 1440p!)
	list_y0 := body_y + 48.0 * s
	list_h  := body_h - 62.0 * s
	row_step: f32 = 74.0 * s if g.options_tab == 2 else 60.0 * s
	row_h: f32 = row_step - 8.0 * s
	vis_rows := max(i32(3), i32(math.floor(list_h / row_step)))
	max_scroll := max(i32(0), row_count - vis_rows)

	if ui_active {
		wheel := rl.GetMouseWheelMove()
		if wheel > 0.1  { g.options_scroll = max(i32(0), g.options_scroll - 1) }
		if wheel < -0.1 { g.options_scroll = min(max_scroll, g.options_scroll + 1) }
	}
	if g.options_cursor < g.options_scroll { g.options_scroll = g.options_cursor }
	if g.options_cursor >= g.options_scroll + vis_rows { g.options_scroll = g.options_cursor - vis_rows + 1 }
	g.options_scroll = clamp(g.options_scroll, 0, max_scroll)

	gfx := &g.save.graphics
	dp  := &g.display_pending

	// Helper closure values for current tab rows
	for vi in 0 ..< vis_rows {
		row := g.options_scroll + vi
		if row >= row_count { break }

		rx0 := px + 18.0 * s
		rw0 := left_w - (46.0 * s if max_scroll > 0 else 36.0 * s)
		ry  := list_y0 + f32(vi) * row_step
		hov := mx >= rx0 && mx <= rx0 + rw0 && my >= ry && my <= ry + row_h
		if ui_active && hov && (rl.GetMouseDelta().x != 0 || rl.GetMouseDelta().y != 0 || mouse_click) {
			if g.options_cursor != row {
				g.options_cursor = row
				audio_play(.Menu_Move, 1.0, 0.7)
			}
		}
		sel := (g.options_cursor == row)

		// AUDIO TAB SPECIAL RENDERING (3 Drag Sliders + Big Monster Roar Button)
		if g.options_tab == 2 {
			if row < 3 {
				labels := [3]cstring{"SFX VOLUME (WEAPONS & BLASTS)", "MUSIC VOLUME (80S METAL OST)", "VOICEOVER (MONSTER ANNOUNCER)"}
				cols   := [3]rl.Color{{255, 186, 62, 255}, {110, 235, 155, 255}, {255, 96, 86, 255}}
				ptrs   := [3]^f32{&g.save.sfx_volume, &g.save.music_volume, &g.save.vo_volume}
				val_ptr := ptrs[row]
				scol := cols[row]

				draw_hibit_panel(rx0, ry, rw0, row_h, s * 0.72, scol if sel else {64, 80, 114, 215}, {24, 34, 58, 238} if sel else {18, 24, 40, 220})
				ui_draw_text(labels[row], i32(rx0 + 14 * s), i32(ry + 10 * s), i32(14 * s), rl.WHITE if sel else {212, 222, 238, 255}, .Pixel)
				pct_c := fmt.ctprintf("%d%%", i32(math.round(val_ptr^ * 100.0)))
				pw := ui_measure_text(pct_c, i32(18 * s), .Display)
				ui_draw_text(pct_c, i32(rx0 + rw0 - 14 * s) - pw, i32(ry + 8 * s), i32(18 * s), scol, .Display)

				tx := rx0 + 14.0 * s
				ty := ry + 40.0 * s
				tw := rw0 - 28.0 * s
				th := 18.0 * s
				rl.DrawRectangle(i32(tx), i32(ty), i32(tw), i32(th), {8, 12, 22, 240})
				rl.DrawRectangleLinesEx({tx, ty, tw, th}, 2.0, {84, 102, 138, 230})
				fw := tw * clamp(val_ptr^, 0.0, 1.0)
				if fw > 1.0 {
					rl.DrawRectangle(i32(tx + 2), i32(ty + 2), i32(max(1.0, fw - 4)), i32(th - 4), scol)
				}
				kx := tx + fw
				rl.DrawRectangle(i32(kx - 5 * s), i32(ty - 3 * s), i32(10 * s), i32(th + 6 * s), rl.WHITE)

				changed := false
				if mouse_down && mx >= tx - 10 * s && mx <= tx + tw + 10 * s && my >= ty - 10 * s && my <= ty + th + 10 * s {
					nv := clamp((mx - tx) / max(tw, 1.0), 0.0, 1.0)
					if math.abs(nv - val_ptr^) > 0.005 {
						val_ptr^ = math.round(nv * 20.0) / 20.0
						changed = true
					}
				}
				if ui_active && sel {
					if rl.IsKeyPressed(.LEFT) || rl.IsKeyPressed(.A) {
						val_ptr^ = clamp(math.round((val_ptr^ - 0.05) * 20.0) / 20.0, 0.0, 1.0)
						changed = true
						audio_play(.Menu_Move, 0.92, 0.75)
					}
					if rl.IsKeyPressed(.RIGHT) || rl.IsKeyPressed(.D) {
						val_ptr^ = clamp(math.round((val_ptr^ + 0.05) * 20.0) / 20.0, 0.0, 1.0)
						changed = true
						audio_play(.Menu_Move, 1.08, 0.75)
					}
				}
				if changed {
					audio_set_volumes(g.save.sfx_volume, g.save.music_volume, g.save.vo_volume)
				}
			} else if row == 3 {
				// MUTE IN BACKGROUND toggle row!
				draw_hibit_panel(rx0, ry, rw0, row_h, s * 0.72,
					{255, 226, 76, 255} if sel else {64, 80, 114, 210},
					{28, 40, 68, 242} if sel else {18, 24, 40, 220})
				ui_draw_text("MUTE IN BACKGROUND (ALT-TAB)", i32(rx0 + 14 * s), i32(ry + (row_h - 15 * s) * 0.5), i32(14 * s), rl.WHITE if sel else {212, 222, 238, 255}, .Pixel)
				mstr: cstring = "< ON >" if g.save.mute_in_background else "< OFF >"
				mcol := rl.Color{112, 255, 162, 255} if g.save.mute_in_background else rl.Color{185, 195, 212, 255}
				mw := ui_measure_text(mstr, i32(15 * s), .Display)
				ui_draw_text(mstr, i32(rx0 + rw0 - 14 * s) - mw, i32(ry + (row_h - 17 * s) * 0.5), i32(15 * s), mcol, .Display)
				if ui_active && ((hov && mouse_click) || (sel && (rl.IsKeyPressed(.LEFT) || rl.IsKeyPressed(.RIGHT) || rl.IsKeyPressed(.A) || rl.IsKeyPressed(.D) || rl.IsKeyPressed(.ENTER) || rl.IsKeyPressed(.SPACE)))) {
					g.save.mute_in_background = !g.save.mute_in_background
					audio_play(.Menu_Select, 1.04)
				}
			} else {
				draw_hibit_panel(rx0, ry + 4 * s, rw0, row_h - 4 * s, s * 0.8,
					{255, 224, 72, 255} if sel else {195, 68, 56, 235},
					{188, 40, 32, 240} if sel else {58, 22, 26, 232}, sel)
				draw_usa_emblem(2, rx0 + 34 * s, ry + row_h * 0.5 + 2 * s, 34 * s)
				ui_draw_text_centered("TEST MONSTER ANNOUNCER ROAR!", i32(rx0 + rw0 * 0.5 + 10 * s), i32(ry + 21 * s), i32(18 * s), rl.WHITE, .Display)
				if ui_active && ((sel && (rl.IsKeyPressed(.ENTER) || rl.IsKeyPressed(.SPACE))) || (hov && mouse_click)) {
					roars := [5]Vo_Id{.Ann_Boss_Omega, .Ann_Boss_Destroyed, .Ann_Achievement, .Ann_Boss_Guntruck, .Ann_Mission_Start}
					vid := roars[rng_next(&g.rng_state) % 5]
					audio_set_volumes(g.save.sfx_volume, g.save.music_volume, g.save.vo_volume)
					audio_play_vo(vid, .Announcer_Critical)
				}
			}
			continue
		}

		// STANDARD AAA SELECTOR / SLIDER ROW FOR DISPLAY, GRAPHICS, GAMEPLAY
		label: cstring = ""
		val_str: cstring = ""
		val_col := rl.Color{255, 226, 86, 255}
		is_pending_tag := false

		switch g.options_tab {
		case 0: // DISPLAY
			switch row {
			case 0:
				label = "DISPLAY MODE"
				names := [Display_Mode]cstring{
					.Borderless_Fullscreen = "BORDERLESS FULL",
					.Exclusive_Fullscreen  = "EXCLUSIVE FULL",
					.Windowed              = "WINDOWED",
				}
				val_str = names[dp.display_mode]
				is_pending_tag = (dp.display_mode != gfx.display_mode)
				val_col = {255, 214, 72, 255} if is_pending_tag else {115, 230, 255, 255}
			case 1:
				label = "TARGET MONITOR"
				mc := max(i32(1), rl.GetMonitorCount()) if rl.IsWindowReady() else i32(1)
				mon := clamp(dp.monitor_index, 0, mc - 1)
				mw := rl.GetMonitorWidth(mon) if rl.IsWindowReady() else i32(2560)
				mh := rl.GetMonitorHeight(mon) if rl.IsWindowReady() else i32(1440)
				val_str = fmt.ctprintf("MON %d (%dx%d)", mon + 1, mw, mh)
				is_pending_tag = (dp.monitor_index != gfx.monitor_index)
				val_col = {255, 214, 72, 255} if is_pending_tag else {115, 230, 255, 255}
			case 2:
				label = "RESOLUTION"
				rnames := [Resolution_Preset]cstring{
					.Native        = "NATIVE AUTO",
					.Res_1280x720  = "1280x720 (720P)",
					.Res_1280x800  = "1280x800 (DECK)",
					.Res_1600x900  = "1600x900 (900P)",
					.Res_1920x1080 = "1920x1080 (FHD)",
					.Res_2560x1440 = "2560x1440 (2K)",
					.Res_3840x2160 = "3840x2160 (4K)",
				}
				val_str = rnames[dp.resolution]
				is_pending_tag = (dp.resolution != gfx.resolution)
				val_col = {255, 214, 72, 255} if is_pending_tag else {115, 230, 255, 255}
			case 3:
				label = "VSYNC"
				val_str = "ON" if gfx.vsync else "OFF"
				val_col = {112, 255, 162, 255} if gfx.vsync else {185, 195, 212, 255}
			case 4:
				label = "FRAME RATE LIMIT"
				fnames := [Fps_Limit]cstring{
					.Fps_30    = "30 FPS",
					.Fps_60    = "60 FPS",
					.Fps_120   = "120 FPS",
					.Fps_144   = "144 FPS",
					.Fps_240   = "240 FPS",
					.Unlimited = "UNLIMITED",
				}
				val_str = fnames[gfx.fps_limit]
				val_col = {118, 238, 255, 255}
			case 5:
				label = "TEXTURE FILTER"
				val_str = "CRISP PIXEL" if gfx.texture_filter == .Crisp_Pixel else "SMOOTH HD"
				val_col = {255, 224, 82, 255} if gfx.texture_filter == .Crisp_Pixel else {168, 220, 255, 255}
			case 6:
				label = "PERF OVERLAY [F9]"
				pnames := [Perf_Overlay_Mode]cstring{
					.Off            = "OFF",
					.Fps_Only       = "FPS ONLY",
					.Full_Telemetry = "FULL TELEMETRY",
				}
				val_str = pnames[gfx.perf_overlay]
				val_col = {112, 255, 162, 255} if gfx.perf_overlay != .Off else {185, 195, 212, 255}
			}

		case 1: // GRAPHICS
			switch row {
			case 0:
				label = "QUALITY PRESET"
				qnames := [Graphics_Preset]cstring{
					.Low    = "LOW (POTATO)",
					.Medium = "MEDIUM",
					.High   = "HIGH",
					.Ultra  = "ULTRA (2K)",
					.Custom = "CUSTOM",
				}
				val_str = qnames[gfx.preset]
				val_col = {255, 218, 62, 255} if gfx.preset == .Ultra else ({128, 235, 255, 255} if gfx.preset == .Custom else {142, 255, 175, 255})
			case 1:
				label = "PARTICLE DENSITY"
				dnames := [Particle_Density]cstring{.Low = "LOW (35%)", .Medium = "MEDIUM (65%)", .High = "HIGH (100%)", .Ultra = "ULTRA (150%)"}
				val_str = dnames[gfx.particle_density]
			case 2:
				label = "DYNAMIC LIGHTING"
				lnames := [Lighting_Quality]cstring{.Off = "OFF", .Standard = "STANDARD", .Ultra = "ULTRA"}
				val_str = lnames[gfx.lighting]
			case 3:
				label = "BIOME WEATHER FX"
				wnames := [Weather_Quality]cstring{.Off = "OFF", .Light = "LIGHT", .Full = "FULL"}
				val_str = wnames[gfx.weather]
			case 4:
				label = "PARALLAX DEPTH"
				pnames := [Parallax_Quality]cstring{.Static = "STATIC", .Simplified = "SIMPLIFIED", .Full = "FULL 3-LAYER"}
				val_str = pnames[gfx.parallax]
			case 5:
				label = "SHADOWS & TURF"
				snames := [Shadows_Quality]cstring{.Off = "OFF", .Shadows_Only = "SHADOWS ONLY", .Shadows_And_Turf = "SHADOWS + TURF"}
				val_str = snames[gfx.shadows_turf]
			case 6:
				label = "DEBRIS & CASINGS"
				bnames := [Debris_Quality]cstring{.Low = "LOW", .Standard = "STANDARD", .Heavy = "HEAVY"}
				val_str = bnames[gfx.debris]
			case 7:
				label = "CRT OVERLAY [F6]"
				cnames := [Crt_Mode]cstring{.Off = "OFF", .Scanlines = "SCANLINES", .Arcade_Cabinet = "ARCADE CABINET"}
				val_str = cnames[gfx.crt_mode]
				val_col = {118, 255, 165, 255} if gfx.crt_mode != .Off else {185, 195, 212, 255}
			case 8:
				label = "SCREEN VIGNETTE"
				vnames := [Vignette_Mode]cstring{.Off = "OFF", .Subtle = "SUBTLE", .Cinematic = "CINEMATIC"}
				val_str = vnames[gfx.vignette]
			case 9:
				label = "BRIGHTNESS"
				val_str = fmt.ctprintf("%d%%", i32(math.round(gfx.brightness * 100.0)))
				val_col = {255, 236, 132, 255}
			case 10:
				label = "EXPLOSION FLASH"
				fnames := [Flash_Level]cstring{.Full = "FULL", .Reduced = "REDUCED", .Off = "OFF"}
				val_str = fnames[gfx.explosion_flash]
			}

		case 3: // GAMEPLAY & HUD
			switch row {
			case 0:
				label = "DIFFICULTY"
				dnames := [Campaign_Difficulty]cstring{.Recruit = "RECRUIT (6L)", .Classic_Bro = "CLASSIC BRO", .Hardcore = "HARDCORE (+30%)"}
				val_str = dnames[g.save.difficulty]
				val_col = {108, 255, 152, 255} if g.save.difficulty == .Recruit else ({255, 86, 78, 255} if g.save.difficulty == .Hardcore else {255, 224, 72, 255})
			case 1:
				label = "CAMERA ZOOM (FOV)"
				znames := [Camera_Zoom_Mode]cstring{.Close = "CLOSE (115%)", .Default = "DEFAULT (100%)", .Wide = "WIDE (85%)"}
				val_str = znames[gfx.camera_zoom]
				val_col = {118, 230, 255, 255}
			case 2:
				label = "HUD SCALE"
				hnames := [Hud_Scale_Mode]cstring{.Compact = "COMPACT (85%)", .Standard = "STANDARD (100%)", .Large_Deck = "LARGE / DECK"}
				val_str = hnames[gfx.hud_scale]
				val_col = {118, 230, 255, 255}
			case 3:
				label = "SCREEN SHAKE"
				snames := [Shake_Level]cstring{.Full = "100% FULL", .Half = "50% HALF", .Off = "OFF"}
				val_str = snames[g.save.shake_level]
			case 4:
				label = "GORE & GIBS"
				gnames := [Gore_Level]cstring{.Maximum = "MAXIMUM", .Classic = "CLASSIC", .Off_Streamer_Safe = "OFF (STREAMER)"}
				val_str = gnames[g.save.gore_level]
				val_col = {255, 96, 86, 255} if g.save.gore_level == .Maximum else ({255, 198, 76, 255} if g.save.gore_level == .Classic else {118, 245, 165, 255})
			case 5:
				label = "COMBAT CALLOUTS"
				cnames := [Callout_Mode]cstring{.On = "ON", .Minimal = "MINIMAL", .Off = "OFF"}
				val_str = cnames[gfx.callouts]
			case 6:
				label = "ENEMY HEALTH BARS"
				bnames := [Health_Bar_Mode]cstring{.Always = "ALWAYS", .Damaged_Only = "DAMAGED ONLY", .Boss_Only = "BOSS ONLY"}
				val_str = bnames[gfx.enemy_hp_bars]
			}
		}

		draw_hibit_panel(rx0, ry, rw0, row_h, s * 0.72,
			{255, 226, 76, 255} if sel else {64, 80, 114, 210},
			{28, 40, 68, 242} if sel else {18, 24, 40, 220})
		ui_draw_text(label, i32(rx0 + 14 * s), i32(ry + (row_h - 16 * s) * 0.5), i32(14 * s), rl.WHITE if sel else {212, 222, 238, 255}, .Pixel)

		shown_val := fmt.ctprintf("< %s%s >", val_str, "*" if is_pending_tag else "")
		vw := ui_measure_text(shown_val, i32(15 * s), .Display)
		ui_draw_text(shown_val, i32(rx0 + rw0 - 14 * s) - vw, i32(ry + (row_h - 17 * s) * 0.5), i32(15 * s), val_col, .Display)

		// Handle left/right/click adjustment
		step_dir: i32 = 0
		if ui_active {
			if sel && (rl.IsKeyPressed(.LEFT) || rl.IsKeyPressed(.A))  { step_dir = -1 }
			if sel && (rl.IsKeyPressed(.RIGHT) || rl.IsKeyPressed(.D) || rl.IsKeyPressed(.ENTER) || rl.IsKeyPressed(.SPACE)) { step_dir = 1 }
			if hov && mouse_click {
				// Clicking left half of value cycles left, right half cycles right
				step_dir = -1 if mx < rx0 + rw0 * 0.72 else 1
			}
		}

		if step_dir != 0 {
			audio_play(.Menu_Select, 1.04 if step_dir > 0 else 0.94)
			switch g.options_tab {
			case 0: // DISPLAY
				switch row {
				case 0:
					dp.display_mode = Display_Mode((i32(dp.display_mode) + step_dir + 3) % 3)
					dp.dirty = (dp.display_mode != gfx.display_mode || dp.monitor_index != gfx.monitor_index || dp.resolution != gfx.resolution)
				case 1:
					mc := max(i32(1), rl.GetMonitorCount()) if rl.IsWindowReady() else i32(1)
					dp.monitor_index = (dp.monitor_index + step_dir + mc) % mc
					dp.dirty = (dp.display_mode != gfx.display_mode || dp.monitor_index != gfx.monitor_index || dp.resolution != gfx.resolution)
				case 2:
					dp.resolution = Resolution_Preset((i32(dp.resolution) + step_dir + 7) % 7)
					dp.dirty = (dp.display_mode != gfx.display_mode || dp.monitor_index != gfx.monitor_index || dp.resolution != gfx.resolution)
				case 3:
					gfx.vsync = !gfx.vsync
					graphics_apply_runtime_settings(g)
				case 4:
					gfx.fps_limit = Fps_Limit((i32(gfx.fps_limit) + step_dir + 6) % 6)
					graphics_apply_runtime_settings(g)
				case 5:
					gfx.texture_filter = Texture_Filter_Mode((i32(gfx.texture_filter) + 1) % 2)
					graphics_apply_runtime_settings(g)
				case 6:
					gfx.perf_overlay = Perf_Overlay_Mode((i32(gfx.perf_overlay) + step_dir + 3) % 3)
				}

			case 1: // GRAPHICS
				switch row {
				case 0:
					cur := i32(gfx.preset)
					if cur >= 4 { cur = 3 } // Custom -> jump cleanly to Ultra/Low
					np := Graphics_Preset((cur + step_dir + 4) % 4)
					graphics_apply_preset(gfx, np)
				case 1:
					gfx.particle_density = Particle_Density((i32(gfx.particle_density) + step_dir + 4) % 4)
					gfx.preset = graphics_detect_matching_preset(gfx^)
				case 2:
					gfx.lighting = Lighting_Quality((i32(gfx.lighting) + step_dir + 3) % 3)
					gfx.preset = graphics_detect_matching_preset(gfx^)
				case 3:
					gfx.weather = Weather_Quality((i32(gfx.weather) + step_dir + 3) % 3)
					gfx.preset = graphics_detect_matching_preset(gfx^)
				case 4:
					gfx.parallax = Parallax_Quality((i32(gfx.parallax) + step_dir + 3) % 3)
					gfx.preset = graphics_detect_matching_preset(gfx^)
				case 5:
					gfx.shadows_turf = Shadows_Quality((i32(gfx.shadows_turf) + step_dir + 3) % 3)
					gfx.preset = graphics_detect_matching_preset(gfx^)
				case 6:
					gfx.debris = Debris_Quality((i32(gfx.debris) + step_dir + 3) % 3)
					gfx.preset = graphics_detect_matching_preset(gfx^)
				case 7:
					gfx.crt_mode = Crt_Mode((i32(gfx.crt_mode) + step_dir + 3) % 3)
					graphics_apply_runtime_settings(g)
				case 8:
					gfx.vignette = Vignette_Mode((i32(gfx.vignette) + step_dir + 3) % 3)
					gfx.preset = graphics_detect_matching_preset(gfx^)
				case 9:
					gfx.brightness = clamp(math.round((gfx.brightness + f32(step_dir) * 0.05) * 20.0) / 20.0, 0.80, 1.20)
				case 10:
					gfx.explosion_flash = Flash_Level((i32(gfx.explosion_flash) + step_dir + 3) % 3)
					gfx.preset = graphics_detect_matching_preset(gfx^)
				}

			case 3: // GAMEPLAY & HUD
				switch row {
				case 0: g.save.difficulty = Campaign_Difficulty((i32(g.save.difficulty) + step_dir + 3) % 3)
				case 1: gfx.camera_zoom   = Camera_Zoom_Mode((i32(gfx.camera_zoom) + step_dir + 3) % 3)
				case 2: gfx.hud_scale     = Hud_Scale_Mode((i32(gfx.hud_scale) + step_dir + 3) % 3)
				case 3: g.save.shake_level = Shake_Level((i32(g.save.shake_level) + step_dir + 3) % 3)
				case 4: g.save.gore_level  = Gore_Level((i32(g.save.gore_level) + step_dir + 3) % 3)
				case 5: gfx.callouts      = Callout_Mode((i32(gfx.callouts) + step_dir + 3) % 3)
				case 6: gfx.enemy_hp_bars = Health_Bar_Mode((i32(gfx.enemy_hp_bars) + step_dir + 3) % 3)
				}
			}
		}
	}

	// Scrollbar Indicator (when list has more items than viewport, e.g., Graphics tab!)
	if max_scroll > 0 {
		sb_x := px + left_w - 18.0 * s
		sb_y := list_y0
		sb_h := f32(vis_rows) * row_step - 8.0 * s
		rl.DrawRectangle(i32(sb_x), i32(sb_y), i32(7 * s), i32(sb_h), {20, 28, 46, 220})
		thumb_h := max(26.0 * s, sb_h * (f32(vis_rows) / f32(row_count)))
		thumb_y := sb_y + (sb_h - thumb_h) * (f32(g.options_scroll) / f32(max_scroll))
		rl.DrawRectangle(i32(sb_x), i32(thumb_y), i32(7 * s), i32(thumb_h), tab_cols[g.options_tab])
	}

	// 3. RIGHT PANEL: LIVE ENGINE PREVIEW + DESCRIPTION + IMPACT + SYSTEM CARD
	draw_hibit_panel(right_x, body_y, right_w, body_h, s, {105, 198, 255, 255}, {14, 20, 34, 238})

	prev_x := right_x + 16.0 * s
	prev_y := body_y + 16.0 * s
	prev_w := right_w - 32.0 * s
	prev_h := clamp(body_h * 0.44, 170.0 * s, 268.0 * s)
	draw_live_engine_preview(g, prev_x, prev_y, prev_w, prev_h, s)

	// Selected Setting Description + Performance Impact Meter
	meta := opt_get_meta(g.options_tab, g.options_cursor)
	desc_y := prev_y + prev_h + 14.0 * s
	sys_h  := 104.0 * s
	desc_h := max(86.0 * s, body_y + body_h - desc_y - sys_h - 24.0 * s)
	draw_hibit_panel(prev_x, desc_y, prev_w, desc_h, s * 0.7, {74, 94, 132, 220}, {18, 26, 44, 232})
	ui_draw_text(meta.title, i32(prev_x + 14 * s), i32(desc_y + 10 * s), i32(16 * s), {255, 228, 82, 255}, .Display)

	// Impact Badge
	imp_lbl: cstring = "IMPACT: NONE"
	imp_col := rl.Color{150, 178, 212, 255}
	switch meta.impact {
	case .None:   imp_lbl = "IMPACT: NONE";   imp_col = {150, 178, 212, 255}
	case .Low:    imp_lbl = "IMPACT: LOW";    imp_col = {110, 248, 158, 255}
	case .Medium: imp_lbl = "IMPACT: MEDIUM"; imp_col = {255, 206, 72, 255}
	case .High:   imp_lbl = "IMPACT: HIGH";   imp_col = {255, 92, 82, 255}
	}
	iw := ui_measure_text(imp_lbl, i32(11 * s), .Pixel) + i32(14 * s)
	rl.DrawRectangle(i32(prev_x + prev_w - f32(iw) - 12 * s), i32(desc_y + 9 * s), iw, i32(20 * s), {10, 14, 24, 235})
	rl.DrawRectangleLinesEx({prev_x + prev_w - f32(iw) - 12 * s, desc_y + 9 * s, f32(iw), 20 * s}, 1.5, imp_col)
	ui_draw_text(imp_lbl, i32(prev_x + prev_w - f32(iw) - 5 * s), i32(desc_y + 13 * s), i32(11 * s), imp_col, .Pixel)

	ui_draw_text_wrapped(meta.desc, i32(prev_x + 14 * s), i32(desc_y + 38 * s), i32(prev_w - 28 * s), i32(14 * s), i32(19 * s), {212, 226, 244, 245}, .UI)
	ui_draw_text("[LEFT / RIGHT] ADJUST   |   [UP / DOWN / WHEEL] NAVIGATE   |   [Q / E] TABS",
		i32(prev_x + 14 * s), i32(desc_y + desc_h - 22 * s), i32(11 * s), {148, 178, 212, 215}, .UI)

	// Bottom Hardware & Display Telemetry Summary Card
	sys_y := body_y + body_h - sys_h - 14.0 * s
	draw_hibit_panel(prev_x, sys_y, prev_w, sys_h, s * 0.7, {68, 92, 134, 215}, {10, 15, 28, 236})
	ui_draw_text("SYSTEM & DISPLAY TELEMETRY", i32(prev_x + 14 * s), i32(sys_y + 10 * s), i32(13 * s), {115, 228, 255, 255}, .Pixel)

	rw_now := rl.GetRenderWidth() if rl.IsWindowReady() else i32(sw)
	rh_now := rl.GetRenderHeight() if rl.IsWindowReady() else i32(sh)
	dpi := f32(rw_now) / max(sw, 1.0)
	mon_now := rl.GetCurrentMonitor() if rl.IsWindowReady() else i32(0)
	hz := rl.GetMonitorRefreshRate(mon_now) if rl.IsWindowReady() else i32(60)
	if hz <= 0 { hz = 60 }
	fps_now := i32(math.round(g.perf_smooth_fps))
	if fps_now <= 0 { fps_now = rl.GetFPS() if rl.IsWindowReady() else 60 }
	ms_now := g.perf_frame_ms if g.perf_frame_ms > 0.1 else 8.3

	ui_draw_text(fmt.ctprintf("WINDOW: %dx%d   |   RENDER: %dx%d @%.1fx DPI", i32(sw), i32(sh), rw_now, rh_now, dpi),
		i32(prev_x + 14 * s), i32(sys_y + 34 * s), i32(13 * s), rl.WHITE, .UI)
	ui_draw_text(fmt.ctprintf("REFRESH: %dHz   |   LIVE: %d FPS (%.1fms)", hz, fps_now, ms_now),
		i32(prev_x + 14 * s), i32(sys_y + 55 * s), i32(13 * s), {125, 252, 168, 255}, .UI)
	ui_draw_text("ENGINE: NATIVE 2K HI-BIT (ZERO-SHADER STABILITY)   |   AUTO-SAVED",
		i32(prev_x + 14 * s), i32(sys_y + 76 * s), i32(11 * s), {175, 198, 224, 225}, .UI)

	// 4. BOTTOM ACTION BAR: [R] RESET DEFAULTS | [F] APPLY DISPLAY | [ESC] SAVE & RETURN
	bar_y := sh - 66.0 * s
	bar_h := 48.0 * s

	// Reset button (Left)
	rst_w := 248.0 * s
	rst_x := px
	rst_hov := mx >= rst_x && mx <= rst_x + rst_w && my >= bar_y && my <= bar_y + bar_h
	draw_hibit_panel(rst_x, bar_y, rst_w, bar_h, s * 0.78,
		{255, 186, 68, 255} if rst_hov else {92, 108, 142, 220},
		{98, 54, 26, 238} if rst_hov else {18, 24, 40, 232}, rst_hov)
	ui_draw_text_centered("[R] RESET DEFAULTS", i32(rst_x + rst_w * 0.5), i32(bar_y + 15 * s), i32(15 * s), rl.WHITE, .Display)
	if ui_active && (rl.IsKeyPressed(.R) || (rst_hov && mouse_click)) {
		audio_play(.Menu_Select, 0.92)
		graphics_reset_all_to_defaults(g)
	}

	// Apply Display Changes button (Center — glows bright gold whenever Display edits are pending!)
	if dp.dirty {
		app_w := 310.0 * s
		app_x := (sw - app_w) * 0.5
		app_hov := mx >= app_x && mx <= app_x + app_w && my >= bar_y && my <= bar_y + bar_h
		pulse := 0.5 + 0.5 * math.sin(g.options_preview_t * 6.5)
		border := rl.Color{255, u8(200 + pulse * 55), 55, 255}
		draw_hibit_panel(app_x, bar_y, app_w, bar_h, s * 0.82, border, {186, 118, 18, 245} if app_hov else {132, 82, 16, 238}, true)
		ui_draw_text_centered("[F] APPLY DISPLAY*", i32(app_x + app_w * 0.5), i32(bar_y + 14 * s), i32(17 * s), rl.WHITE, .Display)
		if ui_active && (rl.IsKeyPressed(.F) || (app_hov && mouse_click)) {
			audio_play(.Menu_Select, 1.12)
			graphics_begin_display_apply(g)
		}
	} else {
		ui_draw_text_centered("ALL OTHER CHANGES APPLY LIVE", i32(sw * 0.5), i32(bar_y + 17 * s), i32(13 * s), {165, 194, 224, 220}, .Pixel)
	}

	// Save & Return button (Right)
	ret_w := 268.0 * s
	ret_x := px + panel_w - ret_w
	ret_hov := mx >= ret_x && mx <= ret_x + ret_w && my >= bar_y && my <= bar_y + bar_h
	draw_hibit_panel(ret_x, bar_y, ret_w, bar_h, s * 0.8,
		{255, 226, 72, 255} if ret_hov else {105, 195, 255, 230},
		{182, 42, 34, 240} if ret_hov else {18, 26, 44, 235}, ret_hov)
	ui_draw_text_centered("[ESC] SAVE & RETURN", i32(ret_x + ret_w * 0.5), i32(bar_y + 15 * s), i32(16 * s), rl.WHITE, .Display)

	if ui_active && (rl.IsKeyPressed(.ESCAPE) || (ret_hov && mouse_click)) {
		audio_play(.Menu_Select, 1.0)
		graphics_sync_pending_from_saved(g)
		save_write(g)
		g.screen = g.options_return_screen if g.options_return_screen != .Options else .Main_Menu
	}

	// 5. 15-SECOND DISPLAY CONFIRMATION MODAL (KEEP / REVERT!)
	if dp.confirm_open {
		rl.DrawRectangle(0, 0, i32(sw), i32(sh), {4, 6, 12, 198})
		mw := min(sw - 60 * s, 600.0 * s)
		mh := 258.0 * s
		mx0 := (sw - mw) * 0.5
		my0 := (sh - mh) * 0.5
		draw_hibit_panel(mx0, my0, mw, mh, s * 0.9, {255, 224, 72, 255}, {16, 22, 40, 250}, true)

		ui_draw_text_centered("KEEP THESE DISPLAY SETTINGS?", i32(sw * 0.5), i32(my0 + 24 * s), i32(23 * s), {255, 232, 82, 255}, .Display)
		mnames := [Display_Mode]cstring{
			.Borderless_Fullscreen = "BORDERLESS FULLSCREEN",
			.Exclusive_Fullscreen  = "EXCLUSIVE FULLSCREEN",
			.Windowed              = "WINDOWED",
		}
		rnames := [Resolution_Preset]cstring{
			.Native        = "NATIVE",
			.Res_1280x720  = "1280x720",
			.Res_1280x800  = "1280x800",
			.Res_1600x900  = "1600x900",
			.Res_1920x1080 = "1920x1080",
			.Res_2560x1440 = "2560x1440",
			.Res_3840x2160 = "3840x2160",
		}
		ui_draw_text_centered(fmt.ctprintf("%s  |  MON %d  |  %s", mnames[gfx.display_mode], gfx.monitor_index + 1, rnames[gfx.resolution]),
			i32(sw * 0.5), i32(my0 + 62 * s), i32(14 * s), {135, 228, 255, 255}, .Pixel)

		secs_left := max(i32(1), i32(math.ceil(dp.confirm_timer)))
		ui_draw_text_centered(fmt.ctprintf("REVERTING AUTOMATICALLY IN %ds...", secs_left),
			i32(sw * 0.5), i32(my0 + 96 * s), i32(18 * s), {255, 138, 92, 255}, .Display)

		// Countdown progress bar
		pbx := mx0 + 40 * s
		pby := my0 + 132 * s
		pbw := mw - 80 * s
		pbh := 16.0 * s
		rl.DrawRectangle(i32(pbx), i32(pby), i32(pbw), i32(pbh), {10, 14, 24, 245})
		frac := clamp(dp.confirm_timer / DISPLAY_CONFIRM_SECONDS, 0.0, 1.0)
		rl.DrawRectangle(i32(pbx + 2), i32(pby + 2), i32((pbw - 4) * frac), i32(pbh - 4), {255, 206, 62, 255})
		rl.DrawRectangleLinesEx({pbx, pby, pbw, pbh}, 2.0, {110, 135, 175, 230})

		// Keep & Revert Buttons
		bw := (mw - 96 * s) * 0.5
		bh := 52.0 * s
		by := my0 + 174 * s
		kx := mx0 + 36 * s
		rvx := kx + bw + 24 * s
		k_hov  := mx >= kx  && mx <= kx + bw  && my >= by && my <= by + bh
		rv_hov := mx >= rvx && mx <= rvx + bw && my >= by && my <= by + bh

		draw_hibit_panel(kx, by, bw, bh, s * 0.8, {118, 255, 158, 255}, {32, 138, 62, 245} if k_hov else {22, 92, 44, 238}, k_hov)
		ui_draw_text_centered("[ENTER] KEEP CHANGES", i32(kx + bw * 0.5), i32(by + 16 * s), i32(15 * s), rl.WHITE, .Display)

		draw_hibit_panel(rvx, by, bw, bh, s * 0.8, {255, 112, 96, 255}, {178, 42, 34, 245} if rv_hov else {108, 28, 28, 238}, rv_hov)
		ui_draw_text_centered("[ESC] REVERT NOW", i32(rvx + bw * 0.5), i32(by + 16 * s), i32(15 * s), rl.WHITE, .Display)

		if allow_input {
			mclick := rl.IsMouseButtonPressed(.LEFT)
			if rl.IsKeyPressed(.ENTER) || rl.IsKeyPressed(.SPACE) || (k_hov && mclick) {
				audio_play(.Menu_Select, 1.15)
				graphics_confirm_display_apply(g)
			} else if rl.IsKeyPressed(.ESCAPE) || (rv_hov && mclick) {
				audio_play(.Menu_Move, 0.78)
				graphics_revert_display_apply(g)
			}
		}
	}
}
