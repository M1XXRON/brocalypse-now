package main

import "core:fmt"
import "core:math"
import "core:strconv"
import rl "vendor:raylib"
import netcode "net"

// ============================================================================
// BROCALYPSE NOW — 2K Modern Hi-Bit USA Freedom Arcade UI
// All menus styled with riveted 2K steel frames, USA Independence Stars &
// Stripes banners, Giant Screaming Bald Eagle art, 2K emblems & keycaps!
// Strictly ASCII English 80s Action-Arcade copy (zero unsupported '?' glyphs).
// ============================================================================

ui_update_and_draw :: proc(g: ^Game_State, ns: ^Net_Session, allow_input: bool = true) {
	sw := f32(rl.GetScreenWidth())
	sh := f32(rl.GetScreenHeight())

	switch g.screen {
	case .Intro_Preview:    ui_intro_overlay(g, sw, sh, allow_input)
	case .Main_Menu:        ui_main_menu(g, sw, sh, allow_input)
	case .Solo_Select:      ui_solo_select(g, sw, sh, allow_input)
	case .Coop_Lobby:       ui_coop_lobby(g, ns, sw, sh, allow_input)
	case .Paused:           ui_pause_overlay(g, ns, sw, sh, allow_input)
	case .Mission_Complete: ui_mission_complete(g, ns, sw, sh, allow_input)
	case .Mission_Failed:   ui_mission_failed(g, ns, sw, sh, allow_input)
	case .Controls_Help:    ui_controls_help(g, sw, sh, allow_input)
	case .Options:          ui_options_screen(g, sw, sh, allow_input)
	case .Codex:            ui_codex_screen(g, sw, sh, allow_input)
	case .Playing, .Story_Cutscene:
	}
}

// ============================================================================
// 2K Hi-Bit Riveted Steel & USA Freedom UI Widget Primitives
// ============================================================================

draw_bg_cover :: proc(tex: rl.Texture2D, sw, sh: f32, top_dim, bot_dim: u8, pan_amp: f32 = 0.42) {
	if tex.id != 0 {
		scale := max(sw / f32(tex.width), sh / f32(tex.height)) * 1.03
		dw := f32(tex.width) * scale
		dh := f32(tex.height) * scale
		pan_x := math.sin(f32(rl.GetTime()) * 0.24) * (dw - sw) * pan_amp
		ox := (sw - dw) * 0.5 + pan_x
		oy := (sh - dh) * 0.5
		rl.DrawTexturePro(tex, {0, 0, f32(tex.width), f32(tex.height)}, {ox, oy, dw, dh}, {0, 0}, 0, rl.WHITE)
		rl.DrawRectangleGradientV(0, 0, i32(sw), i32(sh), {10, 12, 22, top_dim}, {12, 10, 18, bot_dim})
		return
	}
	rl.DrawRectangleGradientV(0, 0, i32(sw), i32(sh), {16, 14, 28, 255}, {68, 20, 22, 255})
}

draw_usa_emblem :: proc(idx: i32, cx, cy, size: f32, flip_x: f32 = 1.0, rot: f32 = 0.0, tint: rl.Color = rl.WHITE) {
	if g_sprites.usa_emblems_atlas.id == 0 { return }
	col := idx % 2
	row := idx / 2
	src := rl.Rectangle{f32(col) * 256.0, f32(row) * 256.0, 256.0 * flip_x, 256.0}
	rl.DrawTexturePro(g_sprites.usa_emblems_atlas, src, {cx, cy, size, size}, {size * 0.5, size * 0.5}, rot, tint)
}

draw_usa_stripe_bar :: proc(x, y, w, h: f32) {
	// Patriotic red-white-blue Stars & Stripes accent strip
	canton_w := min(w * 0.22, h * 4.5)
	rl.DrawRectangle(i32(x), i32(y), i32(w), i32(h), {204, 34, 42, 255})
	sh := max(f32(2.0), h / 5.0)
	rl.DrawRectangle(i32(x), i32(y + sh), i32(w), i32(sh), {244, 242, 236, 255})
	rl.DrawRectangle(i32(x), i32(y + sh * 3.0), i32(w), i32(sh), {244, 242, 236, 255})
	rl.DrawRectangle(i32(x), i32(y), i32(canton_w), i32(h), {24, 52, 126, 255})
	// Crisp pixel stars inside blue canton
	step := max(f32(6.0), canton_w / 5.0)
	for sx := x + 4.0; sx < x + canton_w - 4.0; sx += step {
		rl.DrawRectangle(i32(sx), i32(y + h * 0.25), 2, 2, rl.WHITE)
		rl.DrawRectangle(i32(sx + step * 0.5), i32(y + h * 0.60), 2, 2, rl.WHITE)
	}
}

draw_hibit_panel :: proc(x, y, w, h, s: f32, border_col: rl.Color, bg_col: rl.Color = {16, 20, 32, 224}, with_usa_top: bool = false) {
	// Outer drop shadow
	rl.DrawRectangle(i32(x + 4 * s), i32(y + 5 * s), i32(w), i32(h), {4, 4, 10, 155})
	// Armored steel body
	rl.DrawRectangle(i32(x), i32(y), i32(w), i32(h), bg_col)
	// Top highlight & bottom shadow bevel
	rl.DrawRectangle(i32(x + 2), i32(y + 2), i32(w - 4), i32(max(2.0, 3.0 * s)), {72, 82, 104, 165})
	rl.DrawRectangle(i32(x + 2), i32(y + h - 4 * s), i32(w - 4), i32(max(2.0, 3.0 * s)), {8, 10, 16, 200})
	// Outer dark steel frame + inner glowing accent frame
	rl.DrawRectangleLinesEx({x - 2 * s, y - 2 * s, w + 4 * s, h + 4 * s}, max(2.0, 2.5 * s), {12, 14, 20, 255})
	rl.DrawRectangleLinesEx({x, y, w, h}, max(2.0, 2.5 * s), border_col)

	if with_usa_top {
		draw_usa_stripe_bar(x + 3 * s, y + 3 * s, w - 6 * s, max(5.0, 7.0 * s))
	}

	// 4 Corner Steel Rivets
	rv := max(f32(3.0), 4.0 * s)
	ins := 9.0 * s
	corners := [4]Vec2{{x + ins, y + ins}, {x + w - ins, y + ins}, {x + ins, y + h - ins}, {x + w - ins, y + h - ins}}
	for c in corners {
		rl.DrawRectangle(i32(c.x - rv * 0.5), i32(c.y - rv * 0.5), i32(rv), i32(rv), {26, 30, 42, 255})
		rl.DrawRectangle(i32(c.x - rv * 0.5), i32(c.y - rv * 0.5), i32(rv * 0.6), i32(rv * 0.6), {165, 178, 205, 220})
	}
}

draw_shadow_text :: proc(text: cstring, x, y, size: i32, col: rl.Color) {
	ui_draw_text(text, x, y, size, col, .UI, true)
}

draw_keycap :: proc(x, y, s: f32, key_label: cstring, accent: rl.Color = {255, 222, 72, 255}) -> f32 {
	fs := i32(14 * s)
	tw := f32(ui_measure_text(key_label, fs, .Pixel))
	kw := max(36.0 * s, tw + 18.0 * s)
	kh := 28.0 * s
	rl.DrawRectangle(i32(x + 2 * s), i32(y + 3 * s), i32(kw), i32(kh), {6, 8, 14, 220})
	rl.DrawRectangle(i32(x), i32(y), i32(kw), i32(kh), {34, 42, 58, 255})
	rl.DrawRectangle(i32(x + 2), i32(y + 2), i32(kw - 4), i32(4 * s), {86, 100, 128, 255})
	rl.DrawRectangleLinesEx({x, y, kw, kh}, max(1.5, 2.0 * s), accent)
	ui_draw_text(key_label, i32(x + (kw - tw) * 0.5), i32(y + 6 * s), fs, rl.WHITE, .Pixel, false)
	return kw
}

// ============================================================================
// 1. MAIN MENU — 2K Key Art, Screaming Eagle, USA Flags & 6-Bro Squad Lineup
// ============================================================================
@(private="file")
ui_main_menu :: proc(g: ^Game_State, sw, sh: f32, allow_input: bool) {
	draw_bg_cover(g_sprites.menu_bg_2k, sw, sh, 95, 145)

	s := max(0.75, sh / 900.0)
	t_now := f32(rl.GetTime())

	// Giant Patriotic Eagle Crest behind title + Twin Waving USA Flags!
	eagle_bob := math.sin(t_now * 2.2) * 4.0 * s
	if g_sprites.title_logo_2k.id != 0 {
		logo := g_sprites.title_logo_2k
		lw := 430.0 * s
		lh := lw * (f32(logo.height) / f32(max(logo.width, 1)))
		ly := 26.0 * s + math.sin(t_now * 2.0) * 2.5 * s
		draw_usa_emblem(0, sw * 0.5, ly + 12.0 * s + eagle_bob, 160.0 * s, 1.0, 0, {255, 255, 255, 230})
		draw_usa_emblem(1, sw * 0.5 - lw * 0.62, ly + lh * 0.40, 114.0 * s, -1.0, -5.0 + math.sin(t_now * 3.0) * 2.2)
		draw_usa_emblem(1, sw * 0.5 + lw * 0.62, ly + lh * 0.40, 114.0 * s,  1.0,  5.0 - math.sin(t_now * 3.0) * 2.2)
		rl.DrawTexturePro(logo, {0, 0, f32(logo.width), f32(logo.height)},
			{sw * 0.5 - lw * 0.5, ly, lw, lh}, {0, 0}, 0, rl.WHITE)
		draw_usa_stripe_bar(sw * 0.5 - 320 * s, ly + lh + 6.0 * s, 640 * s, 7 * s)
	} else {
		draw_usa_emblem(0, sw * 0.5, 96.0 * s + eagle_bob, 168.0 * s, 1.0, 0, {255, 255, 255, 235})
		draw_usa_emblem(1, sw * 0.5 - 385.0 * s, 106.0 * s, 118.0 * s, -1.0, -4.0 + math.sin(t_now * 3.0) * 2.0)
		draw_usa_emblem(1, sw * 0.5 + 385.0 * s, 106.0 * s, 118.0 * s,  1.0,  4.0 - math.sin(t_now * 3.0) * 2.0)

		// Fiery 80s 3D-Extruded Arcade Title
		title := cstring("BROCALYPSE NOW")
		tf := i32(74 * s)
		ui_draw_text_centered(title, i32(sw * 0.5), i32(124 * s), tf, {255, 224, 64, 255}, .Display)

		// Patriotic USA Ribbon Accent
		draw_usa_stripe_bar(sw * 0.5 - 340 * s, 206 * s, 680 * s, 8 * s)
	}

	// 2K Hi-Bit Rambro 1024x1024 Key Art on the left
	hero_tex := g_sprites.rambro_hero_1024 if g_sprites.rambro_hero_1024.id != 0 else g_sprites.rambro_ref
	if hero_tex.id != 0 {
		ref_sz := 410.0 * s
		bob := math.sin(t_now * 2.5) * 6.0 * s
		rl.DrawTexturePro(hero_tex, {0, 0, f32(hero_tex.width), f32(hero_tex.height)},
			{sw * 0.13 - ref_sz * 0.28, sh * 0.26 + bob, ref_sz, ref_sz}, {0, 0}, 0, rl.WHITE)
	}

	MENU_ITEMS :: 6
	items := [MENU_ITEMS]cstring{
		"SOLO CAMPAIGN (OPERATION FREEDOM)",
		"ONLINE CO-OP MISSIONS (2-3P)",
		"BRO CODEX & STORY ARCHIVE",
		"OPTIONS & DIFFICULTY",
		"CONTROLS & 6-BRO ROSTER",
		"QUIT TO DESKTOP",
	}

	g.menu_cursor = clamp(g.menu_cursor, 0, MENU_ITEMS - 1)
	if allow_input && (rl.IsKeyPressed(.DOWN) || rl.IsKeyPressed(.S)) {
		g.menu_cursor = (g.menu_cursor + 1) % MENU_ITEMS
		audio_play(.Menu_Move, 1.0)
	}
	if allow_input && (rl.IsKeyPressed(.UP) || rl.IsKeyPressed(.W)) {
		g.menu_cursor = (g.menu_cursor + MENU_ITEMS - 1) % MENU_ITEMS
		audio_play(.Menu_Move, 1.0)
	}

	confirm := allow_input && (rl.IsKeyPressed(.ENTER) || rl.IsKeyPressed(.SPACE))
	mx := f32(rl.GetMouseX())
	my := f32(rl.GetMouseY())

	for i in 0 ..< MENU_ITEMS {
		bw: f32 = 570 * s
		bh: f32 = 46 * s
		bx := (sw - bw) * 0.5
		by := (276.0 * s if g_sprites.title_logo_2k.id != 0 else 232.0 * s) + f32(i) * 55.0 * s
		hovered := mx >= bx && mx <= bx + bw && my >= by && my <= by + bh
		if allow_input && hovered {
			if g.menu_cursor != i32(i) { audio_play(.Menu_Move, 1.0) }
			g.menu_cursor = i32(i)
			if rl.IsMouseButtonPressed(.LEFT) { confirm = true }
		}
		sel := g.menu_cursor == i32(i)
		bg := rl.Color{178, 36, 30, 238} if sel else rl.Color{18, 24, 38, 218}
		border := rl.Color{255, 226, 72, 255} if sel else rl.Color{86, 102, 132, 220}
		draw_hibit_panel(bx, by, bw, bh, s * 0.88, border, bg, sel)
		if sel {
			draw_usa_emblem(2, bx + 28 * s, by + bh * 0.5 + 2 * s, 32 * s)
			draw_usa_emblem(2, bx + bw - 28 * s, by + bh * 0.5 + 2 * s, 32 * s)
		}
		lf := i32(19 * s)
		ui_draw_text_centered(items[i], i32(sw * 0.5), i32(by + 15 * s), lf, rl.WHITE if sel else {212, 220, 234, 255}, .Display if sel else .UI)
	}

	// Live Animated 2K Hi-Bit 6-Bro Squad Lineup! (Hover any Bro -> Victory Flex!)
	if g_sprites.loaded {
		spr_sz := 152.0 * s
		gap := 154.0 * s
		start_x := sw * 0.5 - gap * 3.0
		for b in Bro_Kind {
			bx := start_x + f32(b) * gap
			by_b := sh - 216.0 * s
			b_hov := mx >= bx && mx <= bx + spr_sz && my >= by_b && my <= by_b + spr_sz
			bob := math.sin(t_now * 4.2 + f32(b) * 0.9) * (6.0 if b_hov else 3.0) * s
			if g_sprites.bro_anims[b].id != 0 {
				fr: i32 = 15 if b_hov else (i32(math.floor(t_now * 2.4 + f32(b))) % 2)
				src := anim_frame_src_rect(fr, 1.0)
				rl.DrawTexturePro(g_sprites.bro_anims[b], src, {bx, by_b + bob, spr_sz, spr_sz}, {0, 0}, 0, rl.WHITE)
			} else if g_sprites.bro_models[b].id != 0 {
				tex := g_sprites.bro_models[b]
				rl.DrawTexturePro(tex, {0, 0, f32(tex.width), f32(tex.height)}, {bx, by_b + bob, spr_sz, spr_sz}, {0, 0}, 0, rl.WHITE)
			}
		}
	}

	// Armored Career Stats Bar
	draw_hibit_panel(sw * 0.5 - 510 * s, sh - 56 * s, 1020 * s, 40 * s, s, {92, 114, 152, 230}, {12, 16, 28, 225})
	diff_name := "RECRUIT" if g.save.difficulty == .Recruit else ("HARDCORE" if g.save.difficulty == .Hardcore else "CLASSIC BRO")
	foot := fmt.ctprintf("KILLS: %d  |  BLASTS: %d  |  TROPHIES: %d/%d  |  MODE: %s  |  [F11] FULLSCREEN",
		g.save.total_kills, g.save.total_explosions, achievement_unlocked_count(g), ACHIEVEMENT_COUNT, diff_name)
	ui_draw_text_centered(foot, i32(sw * 0.5), i32(sh - 43 * s), i32(13 * s), {245, 212, 130, 255}, .Pixel)

	if confirm {
		audio_play(.Menu_Select, 1.0)
		switch g.menu_cursor {
		case 0:
			g.screen = .Solo_Select
			g.solo_cursor = clamp(g.solo_cursor, 0, SOLO_LEVEL_COUNT - 1)
			g.solo_act = g.solo_cursor / LEVELS_PER_ACT
			set_seed_buf(g, MISSIONS[g.solo_cursor].default_seed)
		case 1:
			g.screen = .Coop_Lobby
			set_seed_buf(g, MISSIONS[COOP_MISSION_OFFSET + g.coop_mission_idx].default_seed)
		case 2:
			g.screen = .Codex
			g.codex_cursor = 0
			g.codex_scroll = 0
		case 3:
			g.options_return_screen = .Main_Menu
			g.options_cursor = 0
			g.options_scroll = 0
			graphics_sync_pending_from_saved(g)
			g.screen = .Options
		case 4:
			g.screen = .Controls_Help
		case 5:
			g.should_quit = true
		}
	}
}

set_seed_buf :: proc(g: ^Game_State, seed: u64) {
	s := fmt.tprintf("%d", seed)
	n := min(len(s), len(g.custom_seed_buf) - 1)
	for i in 0 ..< n { g.custom_seed_buf[i] = s[i] }
	g.custom_seed_buf[n] = 0
	g.custom_seed_len = i32(n)
}

parse_seed_buf :: proc(g: ^Game_State, fallback: u64) -> u64 {
	if g.custom_seed_len <= 0 { return fallback }
	val, ok := strconv.parse_u64(string(g.custom_seed_buf[:g.custom_seed_len]))
	return val if ok && val > 0 else fallback
}

handle_digit_text_input :: proc(buf: []u8, cur_len: ^i32, allow_ip_chars: bool) {
	ch := rl.GetCharPressed()
	for ch > 0 {
		ok := (ch >= '0' && ch <= '9')
		if allow_ip_chars && (ch == '.' || ch == ':' || (ch >= 'a' && ch <= 'z') || (ch >= 'A' && ch <= 'Z')) {
			ok = true
		}
		if ok && int(cur_len^) < len(buf) - 1 {
			buf[cur_len^] = u8(ch)
			cur_len^ += 1
			buf[cur_len^] = 0
		}
		ch = rl.GetCharPressed()
	}
	if rl.IsKeyPressed(.BACKSPACE) && cur_len^ > 0 {
		cur_len^ -= 1
		buf[cur_len^] = 0
	}
}

