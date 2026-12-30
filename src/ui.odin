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

@(private="file")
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

@(private="file")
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

// ============================================================================
// 2. SOLO CAMPAIGN SELECT — GIANT USA EAGLE, STARS & STRIPES, FREEDOM OPS!
// ============================================================================
@(private="file")
ui_solo_select :: proc(g: ^Game_State, sw, sh: f32, allow_input: bool) {
	// Giant Screaming Bald Eagle & Billowing American Flag 2K Background!
	bg_tex := g_sprites.usa_campaign_bg_2k if g_sprites.usa_campaign_bg_2k.id != 0 else g_sprites.menu_bg_2k
	draw_bg_cover(bg_tex, sw, sh, 62, 118, 0.28)

	s := max(0.75, sh / 900.0)
	t_now := f32(rl.GetTime())

	// Top Patriotic Header with Waving USA Flags & Freedom Eagle Emblem!
	hdr_x := 44.0 * s
	hdr_w := sw * 0.61
	draw_hibit_panel(hdr_x, 22 * s, hdr_w, 80 * s, s, {255, 218, 72, 255}, {16, 22, 42, 232}, true)
	draw_usa_emblem(1, hdr_x + 44 * s, 64 * s, 64 * s, 1.0, math.sin(t_now * 3.0) * 3.0)
	draw_usa_emblem(1, hdr_x + hdr_w - 44 * s, 64 * s, 64 * s, -1.0, -math.sin(t_now * 3.0) * 3.0)

	ht := cstring("OPERATION FREEDOM // 40-LEVEL CAMPAIGN MAP")
	hf := i32(25 * s)
	ui_draw_text_centered(ht, i32(hdr_x + hdr_w * 0.5), i32(34 * s), hf, {255, 232, 82, 255}, .Display)
	hs := cstring("4 THEATERS OF WAR  -  10 MISSIONS PER ACT  -  BOSS SHOWDOWNS ON LV.5 & LV.10")
	hsf := i32(12 * s)
	ui_draw_text_centered(hs, i32(hdr_x + hdr_w * 0.5), i32(72 * s), hsf, {220, 232, 255, 255}, .Pixel)

	// Patriotic Liberation Counter below the Giant Background Eagle (keeping eagle claws 100% unobstructed!)
	right_cx := sw * 0.815
	lib_cnt := 0
	total_stars := 0
	for r in g.save.solo_records {
		if r.completed { lib_cnt += 1 }
		total_stars += int(r.stars)
	}
	draw_hibit_panel(right_cx - 190 * s, sh * 0.79, 380 * s, 82 * s, s, {255, 222, 72, 255}, {16, 22, 42, 238}, true)
	draw_usa_emblem(2, right_cx - 156 * s, sh * 0.79 + 44 * s, 44 * s)
	draw_usa_emblem(2, right_cx + 156 * s, sh * 0.79 + 44 * s, 44 * s)
	stat_p := fmt.ctprintf("SECTORS LIBERATED: %d / %d", lib_cnt, SOLO_LEVEL_COUNT)
	ui_draw_text_centered(stat_p, i32(right_cx), i32(sh * 0.79 + 18 * s), i32(16 * s), {255, 232, 88, 255}, .Display)
	star_p := fmt.ctprintf("FREEDOM STARS: %d / %d", total_stars, SOLO_LEVEL_COUNT * 3)
	ui_draw_text_centered(star_p, i32(right_cx), i32(sh * 0.79 + 46 * s), i32(14 * s), {135, 240, 165, 255}, .Pixel)

	g.solo_cursor = clamp(g.solo_cursor, 0, SOLO_LEVEL_COUNT - 1)
	g.solo_act = clamp(g.solo_act, 0, ACT_COUNT - 1)
	if g.solo_cursor / LEVELS_PER_ACT != g.solo_act {
		g.solo_cursor = g.solo_act * LEVELS_PER_ACT + (g.solo_cursor % LEVELS_PER_ACT)
	}
	lvl_in_act := g.solo_cursor % LEVELS_PER_ACT

	if allow_input {
		if !g.editing_seed {
			moved := false
			if rl.IsKeyPressed(.RIGHT) || rl.IsKeyPressed(.D) {
				lvl_in_act = (lvl_in_act + 1) % LEVELS_PER_ACT
				moved = true
			}
			if rl.IsKeyPressed(.LEFT) || rl.IsKeyPressed(.A) {
				lvl_in_act = (lvl_in_act + LEVELS_PER_ACT - 1) % LEVELS_PER_ACT
				moved = true
			}
			if rl.IsKeyPressed(.DOWN) || rl.IsKeyPressed(.S) {
				lvl_in_act = (lvl_in_act + 5) % LEVELS_PER_ACT
				moved = true
			}
			if rl.IsKeyPressed(.UP) || rl.IsKeyPressed(.W) {
				lvl_in_act = (lvl_in_act + 5) % LEVELS_PER_ACT
				moved = true
			}
			if rl.IsKeyPressed(.Q) {
				g.solo_act = (g.solo_act + ACT_COUNT - 1) % ACT_COUNT
				moved = true
			}
			if rl.IsKeyPressed(.E) || rl.IsKeyPressed(.TAB) {
				g.solo_act = (g.solo_act + 1) % ACT_COUNT
				moved = true
			}
			if rl.IsKeyPressed(.ONE)   { g.solo_act = 0; moved = true }
			if rl.IsKeyPressed(.TWO)   { g.solo_act = 1; moved = true }
			if rl.IsKeyPressed(.THREE) { g.solo_act = 2; moved = true }
			if rl.IsKeyPressed(.FOUR)  { g.solo_act = 3; moved = true }

			if moved {
				g.solo_cursor = g.solo_act * LEVELS_PER_ACT + lvl_in_act
				set_seed_buf(g, MISSIONS[g.solo_cursor].default_seed)
				audio_play(.Menu_Move, 1.04)
			}
			if rl.IsKeyPressed(.R) {
				new_s := rng_next(&g.rng_state) % 9999999 + 1000
				set_seed_buf(g, new_s)
				audio_play(.Menu_Move, 1.2)
			}
			if rl.IsKeyPressed(.T) {
				g.editing_seed = true
			}
			if rl.IsKeyPressed(.ESCAPE) {
				audio_play(.Menu_Move, 0.9)
				g.screen = .Main_Menu
				return
			}
		} else {
			handle_digit_text_input(g.custom_seed_buf[:], &g.custom_seed_len, false)
			if rl.IsKeyPressed(.ENTER) || rl.IsKeyPressed(.ESCAPE) {
				g.editing_seed = false
			}
		}
	}

	mx := f32(rl.GetMouseX())
	my := f32(rl.GetMouseY())
	click := allow_input && !g.editing_seed && rl.IsMouseButtonPressed(.LEFT)
	launch := allow_input && !g.editing_seed && (rl.IsKeyPressed(.ENTER) || rl.IsKeyPressed(.SPACE))

	// 1. 4 Interactive Act Tabs (ACT 1..4)
	tab_y := 116.0 * s
	tab_h := 66.0 * s
	tab_gap := 10.0 * s
	tab_w := (hdr_w - tab_gap * 3.0) / 4.0
	for a in i32(0) ..< ACT_COUNT {
		act := ACTS[a]
		tx := hdr_x + f32(a) * (tab_w + tab_gap)
		hovered := mx >= tx && mx <= tx + tab_w && my >= tab_y && my <= tab_y + tab_h
		if click && hovered && g.solo_act != a {
			g.solo_act = a
			g.solo_cursor = g.solo_act * LEVELS_PER_ACT + (g.solo_cursor % LEVELS_PER_ACT)
			set_seed_buf(g, MISSIONS[g.solo_cursor].default_seed)
			audio_play(.Menu_Move, 1.08)
		}
		sel := g.solo_act == a
		act_done := 0
		for k in 0 ..< LEVELS_PER_ACT {
			if g.save.solo_records[a * LEVELS_PER_ACT + i32(k)].completed { act_done += 1 }
		}
		t_bg := rl.Color{164, 34, 32, 236} if sel else rl.Color{16, 22, 38, 218}
		t_bd := act.accent_color if sel else rl.Color{78, 96, 134, 215}
		draw_hibit_panel(tx, tab_y, tab_w, tab_h, s * 0.85, t_bd, t_bg, sel)
		draw_shadow_text(fmt.ctprintf("ACT %d  (%d/10)", a + 1, act_done), i32(tx + 12 * s), i32(tab_y + 12 * s), i32(14 * s), {255, 236, 92, 255} if sel else {170, 185, 210, 255})
		draw_shadow_text(fmt.ctprintf("%s", act.name), i32(tx + 12 * s), i32(tab_y + 34 * s), i32(15 * s), rl.WHITE if sel else {205, 214, 228, 255})
	}

	// 2. Active Act Banner + 5x2 Interactive 10-Level Tactical Grid!
	cur_act := ACTS[g.solo_act]
	grid_y := 194.0 * s
	cell_gap := 12.0 * s
	cell_w := (hdr_w - cell_gap * 4.0) / 5.0
	cell_h := 142.0 * s

	// Draw connecting tactical route lines behind cells
	for r in 0 ..< 2 {
		cy := grid_y + f32(r) * (cell_h + cell_gap) + cell_h * 0.5
		rl.DrawLineEx({hdr_x + cell_w * 0.5, cy}, {hdr_x + hdr_w - cell_w * 0.5, cy}, 4.0 * s, {255, 218, 72, 115})
	}

	for lv in i32(0) ..< LEVELS_PER_ACT {
		mid := g.solo_act * LEVELS_PER_ACT + lv
		def := MISSIONS[mid]
		rec := g.save.solo_records[mid]
		col := lv % 5
		row := lv / 5
		cx := hdr_x + f32(col) * (cell_w + cell_gap)
		cy := grid_y + f32(row) * (cell_h + cell_gap)

		hovered := mx >= cx && mx <= cx + cell_w && my >= cy && my <= cy + cell_h
		if allow_input && !g.editing_seed && hovered {
			if click {
				if g.solo_cursor == mid {
					launch = true // Second click on selected cell deploys immediately!
				} else {
					g.solo_cursor = mid
					set_seed_buf(g, def.default_seed)
					audio_play(.Menu_Move, 1.04)
				}
			}
		}

		sel := g.solo_cursor == mid
		is_boss := def.boss != .None
		is_night := def.night_tint

		c_bg := rl.Color{174, 38, 32, 240} if sel else (rl.Color{58, 18, 28, 224} if is_boss else (rl.Color{18, 24, 52, 224} if is_night else rl.Color{16, 22, 38, 222}))
		c_bd := rl.Color{255, 232, 76, 255} if sel else (rl.Color{255, 76, 62, 235} if is_boss else (rl.Color{105, 238, 145, 225} if rec.completed else rl.Color{78, 96, 134, 215}))
		draw_hibit_panel(cx, cy, cell_w, cell_h, s * 0.82, c_bd, c_bg, sel)

		// Top level badge: "1-5" + BOSS / NIGHT pill
		lv_lbl := fmt.ctprintf("%d-%d", g.solo_act + 1, lv + 1)
		draw_shadow_text(lv_lbl, i32(cx + 12 * s), i32(cy + 12 * s), i32(22 * s), {255, 236, 86, 255} if sel else rl.WHITE)
		if is_boss {
			tag := cstring("ACT BOSS") if lv == 9 else cstring("MINI-BOSS")
			ui_draw_text(tag, i32(cx + cell_w - f32(ui_measure_text(tag, i32(10 * s), .Pixel)) - 10 * s), i32(cy + 16 * s), i32(10 * s), {255, 115, 95, 255}, .Pixel)
		} else if is_night {
			tag := cstring("NIGHT OPS")
			ui_draw_text(tag, i32(cx + cell_w - f32(ui_measure_text(tag, i32(10 * s), .Pixel)) - 10 * s), i32(cy + 16 * s), i32(10 * s), {135, 205, 255, 255}, .Pixel)
		}

		// Center Emblem: Gold Freedom Star if Liberated, Armored Skull for Boss, Eagle/Star badge otherwise
		emblem_id: i32 = 2 if rec.completed else (3 if is_boss else 1)
		emblem_sz := 50.0 * s if (is_boss || rec.completed) else 42.0 * s
		draw_usa_emblem(emblem_id, cx + cell_w * 0.5, cy + 68 * s, emblem_sz, 1.0, math.sin(t_now * 4.0) * 4.0 if sel else 0)

		// Mission archetype short tag
		atag := fmt.ctprintf("%s", archetype_label(def.archetype))
		ui_draw_text_centered(atag, i32(cx + cell_w * 0.5), i32(cy + 98 * s), i32(11 * s), {236, 240, 248, 255}, .UI)

		// Bottom Freedom Stars (0..3) or Status
		if rec.completed {
			for st in i32(0) ..< 3 {
				sx := cx + cell_w * 0.5 + f32(st - 1) * 20.0 * s
				sy := cy + 123.0 * s
				if u8(st) < rec.stars {
					draw_usa_emblem(2, sx, sy, 18.0 * s)
				} else {
					rl.DrawCircle(i32(sx), i32(sy), 5.0 * s, {42, 48, 66, 210})
				}
			}
		} else {
			st_lbl := cstring("BOSS TARGET") if is_boss else cstring("HOSTILE")
			ui_draw_text_centered(st_lbl, i32(cx + cell_w * 0.5), i32(cy + 118 * s), i32(10 * s), {255, 132, 102, 240}, .Pixel)
		}
	}

	// 3. Selected Level Tactical Briefing Console + Giant Clickable DEPLOY Button!
	sel_def := MISSIONS[g.solo_cursor]
	sel_rec := g.save.solo_records[g.solo_cursor]
	brief_y := grid_y + 2.0 * (cell_h + cell_gap) + 8.0 * s
	brief_h := 162.0 * s
	draw_hibit_panel(hdr_x, brief_y, hdr_w, brief_h, s, {255, 224, 76, 255}, {14, 20, 36, 238}, true)

	draw_shadow_text(fmt.ctprintf("%s  //  %s", cur_act.name, sel_def.code_name), i32(hdr_x + 22 * s), i32(brief_y + 18 * s), i32(23 * s), {255, 234, 84, 255})
	draw_shadow_text(fmt.ctprintf("OBJECTIVE: %s", sel_def.subtitle), i32(hdr_x + 22 * s), i32(brief_y + 52 * s), i32(15 * s), {228, 236, 248, 255})

	// Threat / Record / Par line
	threat_txt := fmt.ctprintf("BOSS ALERT: %s   |   PAR TIME: %.0fs", boss_name(sel_def.boss), sel_def.par_time) if sel_def.boss != .None else fmt.ctprintf("ARCHETYPE: %s   |   PAR TIME: %.0fs   |   THREAT x%.2f", archetype_label(sel_def.archetype), sel_def.par_time, sel_def.difficulty)
	draw_shadow_text(threat_txt, i32(hdr_x + 22 * s), i32(brief_y + 80 * s), i32(14 * s), {255, 118, 92, 255} if sel_def.boss != .None else {150, 224, 255, 255})

	if sel_rec.completed {
		rank_names := [6]string{"-", "C", "B", "A", "S", "S+"}
		rname := rank_names[clamp(int(sel_rec.best_rank), 0, 5)]
		draw_shadow_text(fmt.ctprintf("LIBERATED!  BEST: %.2fs  |  RANK: %s  |  STARS: %d/3", sel_rec.best_time, rname, sel_rec.stars),
			i32(hdr_x + 22 * s), i32(brief_y + 106 * s), i32(14 * s), {110, 255, 145, 255})
	} else {
		draw_shadow_text(fmt.ctprintf("HOSTILE SECTOR  |  LV.5: %s  |  LV.10: %s", cur_act.mini_boss, cur_act.final_boss),
			i32(hdr_x + 22 * s), i32(brief_y + 106 * s), i32(12 * s), {235, 195, 130, 255})
	}

	// World Seed strip inside briefing console
	draw_shadow_text(fmt.ctprintf("WORLD SEED: %s%s", cstring(&g.custom_seed_buf[0]), "_" if g.editing_seed else ""),
		i32(hdr_x + 22 * s), i32(brief_y + 132 * s), i32(16 * s), {255, 232, 92, 255} if g.editing_seed else {195, 215, 240, 255})

	// Clickable WATCH STORY Button + DEPLOY MISSION Button on right side of briefing console
	dep_w := 215.0 * s
	dep_h := 72.0 * s
	dep_x := hdr_x + hdr_w - dep_w - 20.0 * s
	dep_y := brief_y + brief_h - dep_h - 18.0 * s
	dep_hov := mx >= dep_x && mx <= dep_x + dep_w && my >= dep_y && my <= dep_y + dep_h
	if click && dep_hov { launch = true }
	draw_hibit_panel(dep_x, dep_y, dep_w, dep_h, s * 0.9, {255, 236, 90, 255}, {44, 154, 68, 246} if dep_hov else {32, 118, 54, 242}, true)
	dlbl := cstring("DEPLOY NOW!")
	ui_draw_text_centered(dlbl, i32(dep_x + dep_w * 0.5), i32(dep_y + 24 * s), i32(21 * s), rl.WHITE, .Display)

	// Clickable WATCH STORY Replay Button right beside DEPLOY NOW!
	st_w := 178.0 * s
	st_h := 72.0 * s
	st_x := dep_x - st_w - 14.0 * s
	st_y := dep_y
	st_hov := mx >= st_x && mx <= st_x + st_w && my >= st_y && my <= st_y + st_h
	watch_story := (allow_input && !g.editing_seed && rl.IsKeyPressed(.C)) || (click && st_hov)
	watch_epilogue := allow_input && !g.editing_seed && rl.IsKeyPressed(.V)
	draw_hibit_panel(st_x, st_y, st_w, st_h, s * 0.9, {255, 212, 72, 255}, {152, 92, 28, 246} if st_hov else {76, 48, 22, 238}, st_hov)
	slbl := cstring("WATCH STORY")
	ui_draw_text_centered(slbl, i32(st_x + st_w * 0.5), i32(st_y + 18 * s), i32(17 * s), {255, 238, 120, 255}, .Display)
	sk_lbl := cstring("[C] COMIC") if STORY_SCENES[g.solo_cursor].comic_idx >= 0 else cstring("[C] INTEL")
	ui_draw_text_centered(sk_lbl, i32(st_x + st_w * 0.5), i32(st_y + 44 * s), i32(12 * s), {225, 232, 245, 235}, .Pixel)

	// Keycap hints row
	ky := sh - 50 * s
	kx := hdr_x
	kx += draw_keycap(kx, ky, s, "ENTER", {110, 255, 145, 255}) + 6 * s
	draw_shadow_text("DEPLOY", i32(kx), i32(ky + 6 * s), i32(14 * s), rl.WHITE); kx += 76 * s
	kx += draw_keycap(kx, ky, s, "C", {255, 220, 76, 255}) + 6 * s
	draw_shadow_text("STORY", i32(kx), i32(ky + 6 * s), i32(14 * s), rl.WHITE); kx += 68 * s
	kx += draw_keycap(kx, ky, s, "V", {255, 148, 76, 255}) + 6 * s
	draw_shadow_text("EPILOGUE", i32(kx), i32(ky + 6 * s), i32(14 * s), rl.WHITE); kx += 90 * s
	kx += draw_keycap(kx, ky, s, "Q/E") + 6 * s
	draw_shadow_text("ACT", i32(kx), i32(ky + 6 * s), i32(14 * s), rl.WHITE); kx += 52 * s
	kx += draw_keycap(kx, ky, s, "R") + 6 * s
	draw_shadow_text("SEED", i32(kx), i32(ky + 6 * s), i32(14 * s), rl.WHITE); kx += 62 * s
	kx += draw_keycap(kx, ky, s, "ESC", {255, 105, 95, 255}) + 6 * s
	draw_shadow_text("BACK", i32(kx), i32(ky + 6 * s), i32(14 * s), rl.WHITE)

	if watch_epilogue {
		story_cutscene_start(g, SOLO_LEVEL_COUNT, .Solo_Select)
		return
	}
	if watch_story {
		story_cutscene_start(g, g.solo_cursor, .Solo_Select)
		return
	}

	if launch {
		audio_play(.Menu_Select, 1.0)
		g.local_slot = 0
		seed := parse_seed_buf(g, MISSIONS[g.solo_cursor].default_seed)
		story_cutscene_start(g, g.solo_cursor, .Playing, g.solo_cursor, seed)
	}
}

// ============================================================================
// 3. ONLINE CO-OP LOBBY — 2K Hi-Bit USA Squad Deployment Console
// ============================================================================
@(private="file")
ui_coop_lobby :: proc(g: ^Game_State, ns: ^Net_Session, sw, sh: f32, allow_input: bool) {
	bg_tex := g_sprites.usa_campaign_bg_2k if g_sprites.usa_campaign_bg_2k.id != 0 else g_sprites.menu_bg_2k
	draw_bg_cover(bg_tex, sw, sh, 105, 155, 0.25)

	s := max(0.75, sh / 900.0)
	pad := 54.0 * s

	// Header Banner
	draw_hibit_panel(pad, 26 * s, sw - pad * 2, 86 * s, s, {255, 222, 72, 255}, {14, 20, 38, 232}, true)
	draw_usa_emblem(1, pad + 44 * s, 72 * s, 64 * s, 1.0)
	draw_usa_emblem(1, sw - pad - 44 * s, 72 * s, 64 * s, -1.0)
	draw_shadow_text("ONLINE CO-OP MISSIONS // 2-3P FULL FRIENDLY FIRE", i32(pad + 96 * s), i32(42 * s), i32(28 * s), {255, 232, 80, 255})

	steam_ok := netcode.steam_is_ready(&ns.steam)
	transport_name := "STEAMWORKS (AppID 480)" if ns.use_steam else "UDP / LAN (DIRECT IP)"
	tcol := rl.Color{105, 230, 255, 255} if ns.use_steam else rl.Color{135, 255, 150, 255}
	draw_shadow_text(fmt.ctprintf("TRANSPORT: %s   [TAB] SWITCH   |   STEAM SDK: %s",
		transport_name, "LOADED" if steam_ok else "UDP FALLBACK"), i32(pad + 96 * s), i32(78 * s), i32(15 * s), tcol)

	if allow_input && rl.IsKeyPressed(.TAB) && ns.role == .None {
		if steam_ok {
			ns.use_steam = !ns.use_steam
			audio_play(.Menu_Move, 1.1)
		} else {
			ns.use_steam = false
			set_lobby_status(g, "Drop steam_api64.dll into third_party/steamworks/ for Steam mode!")
		}
	}

	if allow_input && !g.editing_ip && !g.editing_seed && ns.role != .Client {
		if rl.IsKeyPressed(.UP) || rl.IsKeyPressed(.W) {
			g.coop_mission_idx = (g.coop_mission_idx + 2) % 3
			set_seed_buf(g, MISSIONS[COOP_MISSION_OFFSET + g.coop_mission_idx].default_seed)
			audio_play(.Menu_Move, 1.0)
		}
		if rl.IsKeyPressed(.DOWN) || rl.IsKeyPressed(.S) {
			g.coop_mission_idx = (g.coop_mission_idx + 1) % 3
			set_seed_buf(g, MISSIONS[COOP_MISSION_OFFSET + g.coop_mission_idx].default_seed)
			audio_play(.Menu_Move, 1.0)
		}
		if rl.IsKeyPressed(.R) {
			set_seed_buf(g, rng_next(&g.rng_state) % 9999999 + 1000)
			audio_play(.Menu_Move, 1.2)
		}
	}

	// Left Column: 3 Co-op Raid Missions
	lw := (sw - pad * 2 - 30 * s) * 0.52
	mx := f32(rl.GetMouseX())
	my := f32(rl.GetMouseY())
	for i in 0 ..< 3 {
		def := MISSIONS[COOP_MISSION_OFFSET + i]
		bx := pad
		by := 138.0 * s + f32(i) * 136.0 * s
		bh := 118.0 * s
		if allow_input && ns.role != .Client && mx >= bx && mx <= bx + lw && my >= by && my <= by + bh {
			if g.coop_mission_idx != i32(i) {
				g.coop_mission_idx = i32(i)
				set_seed_buf(g, def.default_seed)
				audio_play(.Menu_Move, 1.0)
			}
		}
		sel := g.coop_mission_idx == i32(i)
		draw_hibit_panel(bx, by, lw, bh, s,
			{255, 228, 76, 255} if sel else {82, 100, 136, 225},
			{168, 36, 32, 232} if sel else {16, 22, 38, 220}, sel)
		draw_usa_emblem(3, bx + 52 * s, by + bh * 0.5 + 3 * s, 68 * s)
		draw_shadow_text(fmt.ctprintf("%s", def.code_name), i32(bx + 100 * s), i32(by + 24 * s), i32(23 * s), {255, 234, 85, 255} if sel else rl.WHITE)
		draw_shadow_text(fmt.ctprintf("%s", def.subtitle), i32(bx + 100 * s), i32(by + 60 * s), i32(14 * s), {224, 232, 245, 255})
	}

	// Right Column: Squad Lobby & Connection Panel
	rx := pad + lw + 30 * s
	rw := sw - pad - rx
	draw_hibit_panel(rx, 138 * s, rw, 540 * s, s, {100, 185, 245, 255}, {14, 20, 34, 235}, true)
	draw_shadow_text("SQUAD LOBBY (MAX 3 BROS)", i32(rx + 26 * s), i32(160 * s), i32(22 * s), {255, 228, 78, 255})
	draw_shadow_text(fmt.ctprintf("ROLE: %v   |   SEED: %s", ns.role, cstring(&g.custom_seed_buf[0])), i32(rx + 26 * s), i32(194 * s), i32(16 * s), {190, 224, 248, 255})

	for slot in 0 ..< MAX_PLAYERS {
		py := 234.0 * s + f32(slot) * 52.0 * s
		connected := ns.slot_connected[slot]
		draw_hibit_panel(rx + 24 * s, py, rw - 48 * s, 42 * s, s,
			{95, 255, 145, 255} if connected else {64, 74, 96, 200},
			{20, 42, 34, 230} if connected else {18, 22, 34, 210})
		col := rl.Color{105, 255, 150, 255} if connected else rl.Color{130, 140, 160, 220}
		draw_shadow_text(fmt.ctprintf("SLOT P%d:  %s", slot + 1, "READY FOR LIBERATION" if connected else "OPEN SLOT"),
			i32(rx + 42 * s), i32(py + 12 * s), i32(18 * s), col)
	}

	// Host IP / Lobby ID Input
	draw_shadow_text("HOST IP:PORT (UDP) OR STEAM LOBBY ID:", i32(rx + 26 * s), i32(404 * s), i32(14 * s), {205, 218, 235, 255})
	draw_hibit_panel(rx + 24 * s, 426 * s, rw - 48 * s, 46 * s, s,
		{255, 225, 78, 255} if g.editing_ip else {90, 108, 140, 255}, {10, 14, 24, 245})
	draw_shadow_text(fmt.ctprintf("%s%s", cstring(&g.ip_buf[0]), "_" if g.editing_ip else ""), i32(rx + 38 * s), i32(440 * s), i32(19 * s), rl.WHITE)

	if allow_input {
		if g.editing_ip {
			handle_digit_text_input(g.ip_buf[:], &g.ip_len, true)
			if rl.IsKeyPressed(.ENTER) || rl.IsKeyPressed(.ESCAPE) {
				g.editing_ip = false
			}
		} else {
			if rl.IsKeyPressed(.I) { g.editing_ip = true }
			if rl.IsKeyPressed(.H) && ns.role == .None { net_host_lobby(g, ns) }
			if rl.IsKeyPressed(.J) && ns.role == .None { net_join_lobby(g, ns, string(g.ip_buf[:g.ip_len])) }
			if rl.IsKeyPressed(.ENTER) && ns.role == .Host {
				seed := parse_seed_buf(g, MISSIONS[COOP_MISSION_OFFSET + g.coop_mission_idx].default_seed)
				net_host_start_mission(g, ns, COOP_MISSION_OFFSET + g.coop_mission_idx, seed)
			}
			if rl.IsKeyPressed(.ESCAPE) {
				audio_play(.Menu_Move, 0.9)
				net_disconnect(ns)
				g.screen = .Main_Menu
				return
			}
		}
	}

	// Keycaps inside Lobby Panel
	ky := 494.0 * s
	kx := rx + 26 * s
	kx += draw_keycap(kx, ky, s, "H", {115, 255, 145, 255}) + 8 * s
	draw_shadow_text("HOST LOBBY", i32(kx), i32(ky + 6 * s), i32(16 * s), {130, 255, 155, 255}); kx += 130 * s
	kx += draw_keycap(kx, ky, s, "J", {110, 220, 255, 255}) + 8 * s
	draw_shadow_text("JOIN", i32(kx), i32(ky + 6 * s), i32(16 * s), {120, 225, 255, 255}); kx += 74 * s
	kx += draw_keycap(kx, ky, s, "I") + 8 * s
	draw_shadow_text("EDIT IP", i32(kx), i32(ky + 6 * s), i32(16 * s), rl.WHITE)

	ky2 := 540.0 * s
	kx2 := rx + 26 * s
	kx2 += draw_keycap(kx2, ky2, s, "ENTER", {255, 228, 76, 255}) + 8 * s
	draw_shadow_text("DEPLOY SQUAD (HOST)", i32(kx2), i32(ky2 + 6 * s), i32(16 * s), {255, 232, 90, 255}); kx2 += 210 * s
	kx2 += draw_keycap(kx2, ky2, s, "ESC", {255, 105, 95, 255}) + 8 * s
	draw_shadow_text("BACK", i32(kx2), i32(ky2 + 6 * s), i32(16 * s), rl.WHITE)

	if g.lobby_status_len > 0 {
		draw_shadow_text(cstring(&g.lobby_status[0]), i32(rx + 26 * s), i32(604 * s), i32(15 * s), {255, 185, 100, 255})
	}
}

set_lobby_status :: proc(g: ^Game_State, msg: string) {
	n := min(len(msg), len(g.lobby_status) - 1)
	for i in 0 ..< n { g.lobby_status[i] = msg[i] }
	g.lobby_status[n] = 0
	g.lobby_status_len = i32(n)
}

// ============================================================================
// 4. PAUSE OVERLAY — 2K Riveted Steel & Eagle Crest
// ============================================================================
@(private="file")
ui_pause_overlay :: proc(g: ^Game_State, ns: ^Net_Session, sw, sh: f32, allow_input: bool) {
	rl.DrawRectangle(0, 0, i32(sw), i32(sh), {6, 8, 16, 192})
	s := max(0.75, sh / 900.0)

	pw := 550.0 * s
	ph := 490.0 * s
	px := (sw - pw) * 0.5
	py := (sh - ph) * 0.5 + 20 * s
	draw_hibit_panel(px, py, pw, ph, s, {255, 222, 72, 255}, {14, 18, 32, 242}, true)
	draw_usa_emblem(0, sw * 0.5, py - 24 * s, 138 * s)

	pt := cstring("OPERATION PAUSED")
	ui_draw_text_centered(pt, i32(sw * 0.5), i32(py + 50 * s), i32(34 * s), {255, 230, 76, 255}, .Display)

	PAUSE_ITEMS :: 4
	items := [PAUSE_ITEMS]cstring{"RESUME OPERATION", "OPTIONS & AUDIO MIXER", "RESTART MISSION (SAME SEED)", "ABORT TO MAIN MENU"}
	g.pause_cursor = clamp(g.pause_cursor, 0, PAUSE_ITEMS - 1)
	if allow_input {
		if rl.IsKeyPressed(.DOWN) || rl.IsKeyPressed(.S) { g.pause_cursor = (g.pause_cursor + 1) % PAUSE_ITEMS; audio_play(.Menu_Move, 1.0) }
		if rl.IsKeyPressed(.UP) || rl.IsKeyPressed(.W)   { g.pause_cursor = (g.pause_cursor + PAUSE_ITEMS - 1) % PAUSE_ITEMS; audio_play(.Menu_Move, 1.0) }
		if rl.IsKeyPressed(.ESCAPE) { audio_play(.Menu_Move, 0.9); g.screen = .Playing; return }
	}

	mx := f32(rl.GetMouseX())
	my := f32(rl.GetMouseY())
	confirm := allow_input && (rl.IsKeyPressed(.ENTER) || rl.IsKeyPressed(.SPACE))

	for i in 0 ..< PAUSE_ITEMS {
		bw := 460.0 * s
		bh := 56.0 * s
		bx := (sw - bw) * 0.5
		by := py + 122.0 * s + f32(i) * 76.0 * s
		if allow_input && mx >= bx && mx <= bx + bw && my >= by && my <= by + bh {
			if g.pause_cursor != i32(i) { audio_play(.Menu_Move, 1.0) }
			g.pause_cursor = i32(i)
			if rl.IsMouseButtonPressed(.LEFT) { confirm = true }
		}
		sel := g.pause_cursor == i32(i)
		draw_hibit_panel(bx, by, bw, bh, s,
			{255, 228, 76, 255} if sel else {86, 100, 128, 235},
			{185, 42, 34, 240} if sel else {22, 28, 44, 232})
		if sel { draw_usa_emblem(2, bx + 28 * s, by + bh * 0.5, 34 * s) }
		ui_draw_text_centered(items[i], i32(sw * 0.5), i32(by + 18 * s), i32(19 * s), rl.WHITE, .Display if sel else .UI)
	}

	if confirm {
		audio_play(.Menu_Select, 1.0)
		switch g.pause_cursor {
		case 0: g.screen = .Playing
		case 1:
			g.options_return_screen = .Paused
			g.options_cursor = 0
			g.options_scroll = 0
			graphics_sync_pending_from_saved(g)
			g.screen = .Options
		case 2:
			generate_mission_level(g, g.mission_idx, g.current_seed)
			g.screen = .Playing
		case 3:
			net_disconnect(ns)
			g.screen = .Main_Menu
		}
	}
}

// ============================================================================
// 5. MISSION ACCOMPLISHED — INTERACTIVE 2K ARCADE DEBRIEFING & CELEBRATION!
// ============================================================================

@(private="file")
UI_Firework_Spark :: struct {
	active:   bool,
	x, y:     f32,
	vx, vy:   f32,
	size:     f32,
	life:     f32,
	max_life: f32,
	col:      rl.Color,
}

@(private="file")
Victory_UI_State :: struct {
	initialized:      bool,
	last_sim_tick:    u32,
	last_mission_idx: i32,
	elapsed:          f32,
	tally_skipped:    bool,
	btn_cursor:       i32, // 0=Next, 1=New Seed, 2=Salute, 3=Main Menu
	selected_stat:    i32, // 0..4 interactive hovered/focused stat row
	last_tick_row:    i32,
	stars_popped:     i32,
	rank_stamped:     bool,
	stamp_shake:      f32,
	eagle_bounce:     f32,
	bro_bounce:       f32,
	salute_count:     i32,
	auto_fw_timer:    f32,
	rng:              u64,
	sparks:           [128]UI_Firework_Spark,
}

@(private="file")
g_victory_ui: Victory_UI_State

@(private="file")
victory_spawn_firework :: proc(cx, cy: f32, count: i32, s: f32) {
	palette := [5]rl.Color{
		{255, 58, 54, 255},   // USA Red
		{250, 248, 242, 255}, // USA White
		{68, 152, 255, 255},  // USA Blue
		{255, 224, 68, 255},  // Freedom Gold
		{255, 146, 48, 255},  // Arcade Amber
	}
	spawned: i32 = 0
	for i in 0 ..< len(g_victory_ui.sparks) {
		if g_victory_ui.sparks[i].active { continue }
		ang := rng_range(&g_victory_ui.rng, 0, math.TAU)
		spd := rng_range(&g_victory_ui.rng, 95.0, 340.0) * s
		col := palette[rng_int(&g_victory_ui.rng, 0, 4)]
		ml  := rng_range(&g_victory_ui.rng, 0.55, 1.25)
		g_victory_ui.sparks[i] = {
			active   = true,
			x        = cx,
			y        = cy,
			vx       = math.cos(ang) * spd,
			vy       = math.sin(ang) * spd - 70.0 * s,
			size     = rng_range(&g_victory_ui.rng, 3.0, 7.5) * s,
			life     = ml,
			max_life = ml,
			col      = col,
		}
		spawned += 1
		if spawned >= count { break }
	}
}

@(private="file")
victory_reset_if_needed :: proc(g: ^Game_State, sw, sh, s: f32) {
	if !g_victory_ui.initialized || g_victory_ui.last_sim_tick != g.sim_tick || g_victory_ui.last_mission_idx != g.mission_idx {
		g_victory_ui = Victory_UI_State{
			initialized      = true,
			last_sim_tick    = g.sim_tick,
			last_mission_idx = g.mission_idx,
			btn_cursor       = 0,
			selected_stat    = 0,
			last_tick_row    = -1,
			auto_fw_timer    = 0.35,
			rng              = g.current_seed ~ 0xF4EED041776,
		}
		victory_spawn_firework(sw * 0.22, sh * 0.22, 22, s)
		victory_spawn_firework(sw * 0.78, sh * 0.22, 22, s)
	}
}

// Helper for automated screenshot verification (--autotest-shots)
ui_victory_fast_forward :: proc(g: ^Game_State, sw, sh: f32) {
	s := max(0.75, sh / 900.0)
	victory_reset_if_needed(g, sw, sh, s)
	g_victory_ui.elapsed = 3.2
	g_victory_ui.tally_skipped = true
	g_victory_ui.rank_stamped = true
	g_victory_ui.stars_popped = 3
	g_victory_ui.selected_stat = 1
	g_victory_ui.salute_count = 3
	victory_spawn_firework(sw * 0.16, sh * 0.26, 26, s)
	victory_spawn_firework(sw * 0.84, sh * 0.26, 26, s)
	victory_spawn_firework(sw * 0.50, sh * 0.14, 24, s)
	// Step sparks slightly so bursts look mid-bloom!
	for _ in 0 ..< 12 {
		dt: f32 = 0.016
		for &sp in g_victory_ui.sparks {
			if !sp.active { continue }
			sp.x += sp.vx * dt
			sp.y += sp.vy * dt
			sp.vy += 260.0 * s * dt
			sp.life -= dt
			if sp.life <= 0 { sp.active = false }
		}
	}
}

@(private="file")
compute_freedom_grade :: proc(g: ^Game_State) -> (score: i32, stars: i32, rank: cstring, rank_col: rl.Color) {
	time_bonus := max(i32(0), i32((180.0 - g.stats.elapsed_time) * 18.0))
	kill_pts   := g.stats.enemies_killed * 150
	tile_pts   := g.stats.tiles_destroyed * 10
	rescue_pts := g.stats.bros_rescued * 500
	death_pen  := g.stats.total_deaths * 200
	flawless   := i32(1000) if g.stats.total_deaths == 0 else i32(0)
	score = max(i32(500), time_bonus + kill_pts + tile_pts + rescue_pts + flawless - death_pen)
	if g.save.difficulty == .Hardcore {
		score = i32(f32(score) * 1.30)
	}

	if score >= 9000 && g.stats.total_deaths == 0 {
		return score, 3, "S+", {255, 232, 72, 255}
	} else if score >= 7500 {
		return score, 3, "S", {255, 214, 62, 255}
	} else if score >= 5200 {
		return score, 3, "A", {115, 255, 155, 255}
	} else if score >= 3200 {
		return score, 2, "B", {110, 215, 255, 255}
	}
	return score, 1, "C", {255, 152, 96, 255}
}

@(private="file")
ui_mission_complete :: proc(g: ^Game_State, ns: ^Net_Session, sw, sh: f32, allow_input: bool) {
	s := max(0.72, sh / 900.0)
	t_now := f32(rl.GetTime())
	dt := min(rl.GetFrameTime(), 0.05)

	victory_reset_if_needed(g, sw, sh, s)
	g_victory_ui.elapsed += dt
	if g_victory_ui.stamp_shake > 0  { g_victory_ui.stamp_shake  = max(0, g_victory_ui.stamp_shake - dt * 28.0) }
	if g_victory_ui.eagle_bounce > 0 { g_victory_ui.eagle_bounce = max(0, g_victory_ui.eagle_bounce - dt * 4.5) }
	if g_victory_ui.bro_bounce > 0   { g_victory_ui.bro_bounce   = max(0, g_victory_ui.bro_bounce - dt * 3.8) }

	// Automatic celebratory fireworks in background
	g_victory_ui.auto_fw_timer -= dt
	if g_victory_ui.auto_fw_timer <= 0 {
		g_victory_ui.auto_fw_timer = rng_range(&g_victory_ui.rng, 0.95, 1.85)
		fx := rng_range(&g_victory_ui.rng, sw * 0.08, sw * 0.92)
		fy := rng_range(&g_victory_ui.rng, sh * 0.10, sh * 0.42)
		victory_spawn_firework(fx, fy, 18, s)
	}

	// Update fireworks particles
	for &sp in g_victory_ui.sparks {
		if !sp.active { continue }
		sp.x += sp.vx * dt
		sp.y += sp.vy * dt
		sp.vx *= math.pow(f32(0.45), dt)
		sp.vy += 260.0 * s * dt
		sp.life -= dt
		if sp.life <= 0 { sp.active = false }
	}

	// Backdrop with subtle celebratory shake on Rank Stamp slam
	shx: f32 = 0
	shy: f32 = 0
	if g_victory_ui.stamp_shake > 0.1 {
		shx = math.sin(t_now * 95.0) * g_victory_ui.stamp_shake * s
		shy = math.cos(t_now * 82.0) * g_victory_ui.stamp_shake * s
	}
	rl.DrawRectangleGradientV(0, 0, i32(sw), i32(sh), {10, 14, 30, 212}, {22, 10, 18, 226})

	// Background fireworks layer
	for sp in g_victory_ui.sparks {
		if !sp.active { continue }
		alpha := u8(clamp(sp.life / max(sp.max_life, 0.01), 0.0, 1.0) * 255.0)
		c := rl.Color{sp.col.r, sp.col.g, sp.col.b, alpha}
		rl.DrawRectangle(i32(sp.x - sp.size * 0.5), i32(sp.y - sp.size * 0.5), i32(sp.size), i32(sp.size), c)
		rl.DrawRectangle(i32(sp.x - sp.vx * 0.025), i32(sp.y - sp.vy * 0.025), i32(max(2.0, sp.size * 0.55)), i32(max(2.0, sp.size * 0.55)), {c.r, c.g, c.b, alpha / 2})
	}

	mx := f32(rl.GetMouseX())
	my := f32(rl.GetMouseY())
	mouse_click := allow_input && rl.IsMouseButtonPressed(.LEFT)

	// Interactive Giant Screaming USA Eagle & Twin Waving Flags!
	eagle_cx := sw * 0.5 + shx
	eagle_cy := 92.0 * s + math.sin(t_now * 2.8) * 4.0 * s - math.sin(g_victory_ui.eagle_bounce * math.PI) * 22.0 * s + shy
	eagle_sz := (172.0 + math.sin(g_victory_ui.eagle_bounce * math.PI) * 32.0) * s
	eagle_hover := math.hypot(mx - eagle_cx, my - eagle_cy) < 76.0 * s
	if eagle_hover {
		eagle_sz += 10.0 * s
		if mouse_click {
			g_victory_ui.eagle_bounce = 1.0
			g_victory_ui.salute_count += 1
			victory_spawn_firework(eagle_cx - 75 * s, eagle_cy - 10 * s, 20, s)
			victory_spawn_firework(eagle_cx + 75 * s, eagle_cy - 10 * s, 20, s)
			audio_play(.Checkpoint, 1.05, 0.9)
		}
	}
	draw_usa_emblem(0, eagle_cx, eagle_cy, eagle_sz)
	draw_usa_emblem(1, sw * 0.5 - 405 * s + shx, 118 * s + shy, 122 * s, -1.0, -5.0 + math.sin(t_now * 3.2) * 3.0)
	draw_usa_emblem(1, sw * 0.5 + 405 * s + shx, 118 * s + shy, 122 * s,  1.0,  5.0 - math.sin(t_now * 3.2) * 3.0)

	// Extruded 80s Action Title
	title := cstring("MISSION ACCOMPLISHED!")
	ui_draw_text_centered(title, i32(sw * 0.5 + shx), i32(154 * s + shy), i32(50 * s), {255, 232, 72, 255}, .Display)

	def := MISSIONS[g.mission_idx]
	sub := fmt.ctprintf("%s  //  SEED: %d  //  CLICK ANY STAT OR HERO FOR INTEL & SALUTE!", def.code_name, g.current_seed)
	ui_draw_text_centered(sub, i32(sw * 0.5 + shx), i32(218 * s + shy), i32(14 * s), {165, 228, 255, 255}, .Pixel)

	// Compute Freedom Grade & Tally Progress (0..1 over staggered timeline)
	total_score, earned_stars, rank_str, rank_col := compute_freedom_grade(g)
	eff_t: f32 = 4.0 if g_victory_ui.tally_skipped else g_victory_ui.elapsed

	// Main Interactive 2K Riveted Debriefing Console
	cw := min(sw - 64 * s, 960.0 * s)
	ch := 424.0 * s
	bx := (sw - cw) * 0.5 + shx
	by := 248.0 * s + shy
	draw_hibit_panel(bx, by, cw, ch, s, {255, 222, 72, 255}, {13, 18, 34, 240}, true)

	// Left Zone: 5 Interactive Hoverable & Animated Stat Rows
	left_x := bx + 26.0 * s
	left_w := cw * 0.59
	row_h  := 56.0 * s
	row_gap := 8.0 * s

	Stat_Row_Def :: struct {
		label:  cstring,
		col:    rl.Color,
		bar_max: f32,
		raw_val: f32,
		is_time: bool,
	}
	rows := [5]Stat_Row_Def{
		{"CLEAR TIME",        {240, 246, 255, 255}, 180.0, g.stats.elapsed_time,          true},
		{"ENEMIES LIBERATED", {255, 218, 86, 255},   40.0, f32(g.stats.enemies_killed),   false},
		{"TILES DESTROYED",   {255, 158, 72, 255},  600.0, f32(g.stats.tiles_destroyed),  false},
		{"BROS RESCUED",      {105, 255, 150, 255},   6.0, f32(g.stats.bros_rescued),     false},
		{"BROS LOST",         {255, 108, 98, 255},    6.0, f32(g.stats.total_deaths),     false},
	}

	// Keyboard Up/Down lets player inspect stat rows too!
	if allow_input {
		if rl.IsKeyPressed(.UP) || rl.IsKeyPressed(.W) {
			g_victory_ui.selected_stat = (g_victory_ui.selected_stat + 4) % 5
			audio_play(.Menu_Move, 1.15, 0.75)
		}
		if rl.IsKeyPressed(.DOWN) || rl.IsKeyPressed(.S) {
			g_victory_ui.selected_stat = (g_victory_ui.selected_stat + 1) % 5
			audio_play(.Menu_Move, 1.15, 0.75)
		}
	}

	clicked_inside_ui := false
	for i in 0 ..< 5 {
		ry := by + 26.0 * s + f32(i) * (row_h + row_gap)
		row_start := 0.12 + f32(i) * 0.28
		prog := clamp((eff_t - row_start) / 0.34, 0.0, 1.0)
		// Ease out cubic
		eased := 1.0 - math.pow(1.0 - prog, 3.0)

		if prog > 0.05 && g_victory_ui.last_tick_row < i32(i) && !g_victory_ui.tally_skipped {
			g_victory_ui.last_tick_row = i32(i)
			audio_play(.Menu_Move, 0.92 + f32(i) * 0.08, 0.75)
		}

		hovered := mx >= left_x && mx <= left_x + left_w && my >= ry && my <= ry + row_h
		if allow_input && hovered {
			if g_victory_ui.selected_stat != i32(i) {
				g_victory_ui.selected_stat = i32(i)
				audio_play(.Menu_Move, 1.25, 0.55)
			}
			if mouse_click {
				clicked_inside_ui = true
				if !g_victory_ui.tally_skipped && eff_t < 1.95 {
					g_victory_ui.tally_skipped = true
				} else {
					victory_spawn_firework(mx, my, 12, s)
					audio_play(.Menu_Select, 1.15, 0.75)
				}
			}
		}

		sel := g_victory_ui.selected_stat == i32(i)
		row_bg := rl.Color{32, 44, 72, 235} if sel else rl.Color{18, 25, 44, 215}
		row_bd := rl.Color{255, 224, 72, 255} if sel else rl.Color{64, 80, 114, 200}
		draw_hibit_panel(left_x, ry, left_w, row_h, s * 0.75, row_bd, row_bg)

		// Animated Progress Meter Bar inside row
		bar_x := left_x + 14 * s
		bar_y := ry + row_h - 12 * s
		bar_w := left_w - 28 * s
		bar_h := 6.0 * s
		rl.DrawRectangle(i32(bar_x), i32(bar_y), i32(bar_w), i32(bar_h), {8, 12, 22, 220})
		fill_ratio := clamp(rows[i].raw_val / rows[i].bar_max, 0.04, 1.0)
		if rows[i].is_time {
			// Faster time = fuller bar!
			fill_ratio = clamp(1.0 - (rows[i].raw_val / 240.0), 0.12, 1.0)
		} else if i == 4 && rows[i].raw_val == 0 {
			fill_ratio = 0.0
		}
		fill_w := bar_w * fill_ratio * eased
		if fill_w > 1.0 {
			rl.DrawRectangle(i32(bar_x), i32(bar_y), i32(fill_w), i32(bar_h), rows[i].col)
		}

		// Row Label + Animated Rolling Value
		rf := i32(20 * s)
		draw_shadow_text(rows[i].label, i32(left_x + 16 * s), i32(ry + 11 * s), rf, rows[i].col if sel else {222, 230, 244, 255})
		val_str: cstring
		if rows[i].is_time {
			val_str = fmt.ctprintf("%.2f sec", rows[i].raw_val * eased)
		} else {
			val_str = fmt.ctprintf("%d", i32(math.round(rows[i].raw_val * eased)))
		}
		vw := ui_measure_text(val_str, i32(21 * s), .Display)
		ui_draw_text(val_str, i32(left_x + left_w - 18 * s) - vw, i32(ry + 10 * s), i32(21 * s), rows[i].col, .Display)
	}

	// Bottom Tactical Breakdown Strip inside card (reacts live to hovered/selected stat row!)
	intel_y := by + ch - 62.0 * s
	intel_w := cw - 52.0 * s
	draw_hibit_panel(left_x, intel_y, intel_w, 44.0 * s, s * 0.75, {108, 185, 248, 225}, {10, 15, 28, 238})

	intel_msg: cstring
	switch g_victory_ui.selected_stat {
	case 0:
		t_bonus := max(i32(0), i32((180.0 - g.stats.elapsed_time) * 18.0))
		best := g.save.solo_records[g.mission_idx].best_time if (g.mission_idx >= 0 && g.mission_idx < SOLO_LEVEL_COUNT) else g.stats.elapsed_time
		tag := "BLITZKRIEG SPEED!" if g.stats.elapsed_time < 75.0 else ("SOLID PACE!" if g.stats.elapsed_time < 130.0 else "STEADY ADVANCE!")
		intel_msg = fmt.ctprintf("INTEL [TIME]: %s  |  SPEED BONUS +%d PTS  |  BEST: %.2fs", tag, t_bonus, best)
	case 1:
		kpm := f32(g.stats.enemies_killed) / max(g.stats.elapsed_time / 60.0, 0.1)
		intel_msg = fmt.ctprintf("INTEL [KILLS]: +%d FREEDOM PTS  |  %.1f HOSTILES/MIN LIBERATED!", g.stats.enemies_killed * 150, kpm)
	case 2:
		demo := "TOTAL ANNIHILATION!" if g.stats.tiles_destroyed >= 400 else ("HEAVY DEMOLITION!" if g.stats.tiles_destroyed >= 180 else "SURGICAL STRIKE!")
		intel_msg = fmt.ctprintf("INTEL [COLLATERAL]: %s  |  DEMOLITION BONUS +%d PTS", demo, g.stats.tiles_destroyed * 10)
	case 3:
		intel_msg = fmt.ctprintf("INTEL [POW RESCUES]: %d BROS FREED  |  SQUAD BONUS +%d PTS", g.stats.bros_rescued, g.stats.bros_rescued * 500)
	case 4:
		if g.stats.total_deaths == 0 {
			intel_msg = "INTEL [CASUALTIES]: ZERO BROS LOST!  |  FLAWLESS LIBERATION BONUS +1000 PTS!"
		} else {
			intel_msg = fmt.ctprintf("INTEL [CASUALTIES]: %d HEROIC SACRIFICES  |  PENALTY -%d PTS", g.stats.total_deaths, g.stats.total_deaths * 200)
		}
	}
	if g.mode == .Coop_Mission {
		mvp_slot := -1
		mvp_ff: i32 = 0
		for slot in 0 ..< MAX_PLAYERS {
			if g.players[slot].active && g.players[slot].ff_kills > mvp_ff {
				mvp_ff = g.players[slot].ff_kills
				mvp_slot = slot
			}
		}
		if mvp_slot >= 0 {
			intel_msg = fmt.ctprintf("FRIENDLY FIRE MVP: PLAYER %d (%d BETRAYALS!)  |  SCORE: %d", mvp_slot + 1, mvp_ff, total_score)
		}
	}
	draw_shadow_text(intel_msg, i32(left_x + 16 * s), i32(intel_y + 13 * s), i32(15 * s), {185, 232, 255, 255})

	// Right Zone: Freedom Score, Animated Rank Stamp, 3 Freedom Star Medals & Interactive Clickable Bro!
	rx := left_x + left_w + 18.0 * s
	rw := (bx + cw - 26.0 * s) - rx
	ry_top := by + 26.0 * s
	rh_panel := (intel_y - 12.0 * s) - ry_top
	draw_hibit_panel(rx, ry_top, rw, rh_panel, s * 0.8, {255, 196, 62, 220}, {18, 24, 42, 232})

	// Rolling Total Freedom Score Header
	score_prog := clamp((eff_t - 0.15) / 1.45, 0.0, 1.0)
	shown_score := i32(math.round(f32(total_score) * (1.0 - math.pow(1.0 - score_prog, 3.0))))
	sc_lbl := cstring("FREEDOM SCORE (+30% HARDCORE)") if g.save.difficulty == .Hardcore else cstring("FREEDOM SCORE")
	ui_draw_text_centered(sc_lbl, i32(rx + rw * 0.5), i32(ry_top + 12 * s), i32(13 * s), {188, 208, 238, 255}, .Pixel)
	sc_val := fmt.ctprintf("%d", shown_score)
	ui_draw_text_centered(sc_val, i32(rx + rw * 0.5), i32(ry_top + 30 * s), i32(34 * s), {255, 232, 76, 255}, .Display)

	// 3 Gold Freedom Star Slots (pop in sequentially!)
	star_cy := ry_top + 102.0 * s
	for st_i in i32(0) ..< 3 {
		st_cx := rx + rw * 0.5 + f32(st_i - 1) * 78.0 * s
		star_t := 1.45 + f32(st_i) * 0.24
		earned := st_i < earned_stars
		unlocked := earned && (eff_t >= star_t)
		if unlocked && g_victory_ui.stars_popped <= st_i && !g_victory_ui.tally_skipped {
			g_victory_ui.stars_popped = st_i + 1
			victory_spawn_firework(st_cx, star_cy, 16, s)
			audio_play(.Checkpoint, 1.0 + f32(st_i) * 0.14, 0.85)
		}
		if unlocked {
			pop := clamp((eff_t - star_t) / 0.22, 0.0, 1.0)
			st_sz := (72.0 + math.sin(pop * math.PI) * 26.0 + math.sin(t_now * 4.0 + f32(st_i)) * 2.5) * s
			draw_usa_emblem(2, st_cx, star_cy, st_sz)
		} else {
			draw_usa_emblem(2, st_cx, star_cy, 62.0 * s, 1.0, 0, {38, 44, 62, 165})
		}
	}

	// Slamming Freedom Rank Stamp (Left half of Right Zone)
	rank_cx := rx + rw * 0.29
	rank_cy := ry_top + 216.0 * s
	if eff_t >= 1.85 {
		if !g_victory_ui.rank_stamped && !g_victory_ui.tally_skipped {
			g_victory_ui.rank_stamped = true
			g_victory_ui.stamp_shake = 10.0
			victory_spawn_firework(rank_cx, rank_cy, 28, s)
			audio_play(.Exp_Small, 1.15, 0.78)
		}
		sp := clamp((eff_t - 1.85) / 0.22, 0.0, 1.0)
		stamp_scale := 2.4 - 1.4 * (1.0 - math.pow(1.0 - sp, 3.0))
		box_sz := 110.0 * s * stamp_scale
		rl.DrawRectangle(i32(rank_cx - box_sz * 0.5), i32(rank_cy - box_sz * 0.5), i32(box_sz), i32(box_sz), {12, 16, 30, 230})
		rl.DrawRectangleLinesEx({rank_cx - box_sz * 0.5, rank_cy - box_sz * 0.5, box_sz, box_sz}, max(3.0, 4.0 * s), rank_col)
		rk_lbl := cstring("RANK")
		ui_draw_text_centered(rk_lbl, i32(rank_cx), i32(rank_cy - box_sz * 0.42), i32(13 * s), {210, 220, 240, 255}, .Pixel)
		rk_fs := i32(54.0 * s * stamp_scale)
		ui_draw_text_centered(rank_str, i32(rank_cx), i32(rank_cy - f32(rk_fs) * 0.36), rk_fs, rank_col, .Display)
	}

	// Interactive Live Hero Bro Showcase (Right half of Right Zone — CLICK TO FLEX & TAUNT!)
	hero_bro := g.players[g.local_slot].bro
	bro_cx := rx + rw * 0.74
	bro_cy := ry_top + 218.0 * s
	bro_sz := 148.0 * s
	bro_hover := mx >= bro_cx - bro_sz * 0.5 && mx <= bro_cx + bro_sz * 0.5 && my >= bro_cy - bro_sz * 0.55 && my <= bro_cy + bro_sz * 0.55
	if allow_input && bro_hover && mouse_click {
		clicked_inside_ui = true
		g_victory_ui.bro_bounce = 1.0
		g_victory_ui.salute_count += 1
		victory_spawn_firework(bro_cx, bro_cy - 36 * s, 22, s)
		audio_play_bro_taunt(hero_bro)
	}
	if bro_hover {
		rl.DrawCircle(i32(bro_cx), i32(bro_cy + 12 * s), 64.0 * s, {255, 224, 72, 34})
	}
	// Contact shadow pedestal under Hero Bro
	rl.DrawEllipse(i32(bro_cx), i32(bro_cy + 54 * s), 44.0 * s, 10.0 * s, {4, 6, 12, 185})
	bro_jump := math.sin(g_victory_ui.bro_bounce * math.PI) * 32.0 * s
	bro_idle := math.sin(t_now * 4.6) * 3.5 * s
	if g_sprites.bro_anims[hero_bro].id != 0 {
		// Live animated Bro: flexing Victory Pose (frame 15) on bounce/hover, breathing Idle (0..1) otherwise!
		bfr: i32 = 15 if (g_victory_ui.bro_bounce > 0.05 || bro_hover) else (i32(math.floor(t_now * 2.6)) % 2)
		bscale: f32 = 1.08 if (bro_hover || g_victory_ui.bro_bounce > 0.05) else 1.0
		bw_d := bro_sz * 1.10 * bscale
		bh_d := bro_sz * 1.10 * bscale
		rl.DrawTexturePro(g_sprites.bro_anims[hero_bro], anim_frame_src_rect(bfr, 1.0),
			{bro_cx - bw_d * 0.5, bro_cy - bh_d * 0.56 - bro_jump + bro_idle, bw_d, bh_d}, {0, 0}, 0, rl.WHITE)
	} else if g_sprites.bro_models[hero_bro].id != 0 {
		btex := g_sprites.bro_models[hero_bro]
		bscale: f32 = 1.06 if bro_hover else 1.0
		bw_d := bro_sz * bscale
		bh_d := bro_sz * bscale
		rl.DrawTexturePro(btex, {0, 0, f32(btex.width), f32(btex.height)},
			{bro_cx - bw_d * 0.5, bro_cy - bh_d * 0.55 - bro_jump + bro_idle, bw_d, bh_d}, {0, 0}, 0, rl.WHITE)
	}
	bname := fmt.ctprintf("%s", BRO_SPECS[hero_bro].name)
	ui_draw_text_centered(bname, i32(bro_cx), i32(ry_top + rh_panel - 38 * s), i32(14 * s), {255, 228, 86, 255}, .Display)
	flex_hint := cstring("[CLICK BRO: FLEX!]") if !bro_hover else cstring(">> CLICK TO CHEER! <<")
	ui_draw_text_centered(flex_hint, i32(bro_cx), i32(ry_top + rh_panel - 20 * s), i32(10 * s), {135, 255, 165, 255} if bro_hover else {165, 185, 215, 220}, .Pixel)

	// ========================================================================
	// 4 INTERACTIVE CLICKABLE + KEYBOARD-NAVIGABLE 2K ACTION BUTTONS
	// ========================================================================
	if allow_input {
		if rl.IsKeyPressed(.RIGHT) || rl.IsKeyPressed(.D) {
			g_victory_ui.btn_cursor = (g_victory_ui.btn_cursor + 1) % 4
			audio_play(.Menu_Move, 1.05)
		}
		if rl.IsKeyPressed(.LEFT) || rl.IsKeyPressed(.A) {
			g_victory_ui.btn_cursor = (g_victory_ui.btn_cursor + 3) % 4
			audio_play(.Menu_Move, 1.05)
		}
	}

	next_lbl: cstring = "NEXT MISSION" if (g.mode == .Solo_Campaign && g.mission_idx < SOLO_LEVEL_COUNT - 1) else "VICTORY MENU"
	salute_lbl := fmt.ctprintf("SALUTE! (%d)", g_victory_ui.salute_count) if g_victory_ui.salute_count > 0 else cstring("FREEDOM SALUTE")
	Btn_Def :: struct {
		key:    cstring,
		label:  cstring,
		accent: rl.Color,
		bg_sel: rl.Color,
	}
	btns := [4]Btn_Def{
		{"ENTER", next_lbl,   {110, 255, 145, 255}, {36, 124, 62, 240}},
		{"R",     "NEW SEED", {110, 225, 255, 255}, {32, 92, 142, 240}},
		{"F",     salute_lbl, {255, 226, 72, 255},  {184, 42, 34, 242}},
		{"ESC",   "MAIN MENU",{255, 118, 108, 255}, {132, 34, 44, 240}},
	}

	btn_gap := 16.0 * s
	btn_w := (cw - btn_gap * 3.0) / 4.0
	btn_h := 64.0 * s
	btn_y := by + ch + 22.0 * s
	triggered_btn: i32 = -1

	for i in i32(0) ..< 4 {
		x0 := bx + f32(i) * (btn_w + btn_gap)
		hovered := mx >= x0 && mx <= x0 + btn_w && my >= btn_y && my <= btn_y + btn_h
		if allow_input && hovered {
			if g_victory_ui.btn_cursor != i {
				g_victory_ui.btn_cursor = i
				audio_play(.Menu_Move, 1.05)
			}
			if mouse_click {
				clicked_inside_ui = true
				triggered_btn = i
			}
		}
		sel := g_victory_ui.btn_cursor == i
		bg := btns[i].bg_sel if sel else rl.Color{18, 24, 40, 232}
		bd := btns[i].accent if sel else rl.Color{86, 102, 136, 220}
		draw_hibit_panel(x0, btn_y, btn_w, btn_h, s * 0.85, bd, bg, sel)
		kw := draw_keycap(x0 + 12 * s, btn_y + 19 * s, s * 0.88, btns[i].key, btns[i].accent)
		lf := i32(17 * s)
		draw_shadow_text(btns[i].label, i32(x0 + 18 * s + kw), i32(btn_y + 23 * s), lf, rl.WHITE if sel else {215, 224, 238, 255})
	}

	// Clicking anywhere on the open backdrop skips tally or fires fireworks where clicked!
	if mouse_click && !clicked_inside_ui && !eagle_hover {
		if !g_victory_ui.tally_skipped && eff_t < 1.95 {
			g_victory_ui.tally_skipped = true
		}
		victory_spawn_firework(mx, my, 22, s)
		audio_play(.Exp_Small, 1.35, 0.55)
	}

	if allow_input {
		if rl.IsKeyPressed(.F) || rl.IsKeyPressed(.T) {
			triggered_btn = 2
		} else if rl.IsKeyPressed(.R) {
			triggered_btn = 1
		} else if rl.IsKeyPressed(.ESCAPE) {
			triggered_btn = 3
		} else if rl.IsKeyPressed(.ENTER) || rl.IsKeyPressed(.SPACE) {
			if !g_victory_ui.tally_skipped && eff_t < 1.95 {
				g_victory_ui.tally_skipped = true
				audio_play(.Menu_Select, 1.15)
			} else {
				triggered_btn = g_victory_ui.btn_cursor
			}
		}
	}

	switch triggered_btn {
	case 0:
		audio_play(.Menu_Select, 1.0)
		if g.mode == .Solo_Campaign && g.mission_idx < SOLO_LEVEL_COUNT - 1 {
			next := g.mission_idx + 1
			g.solo_cursor = next
			g.solo_act = next / LEVELS_PER_ACT
			story_cutscene_start(g, next, .Playing, next, MISSIONS[next].default_seed)
		} else {
			net_disconnect(ns)
			g.screen = .Main_Menu
		}
	case 1:
		audio_play(.Menu_Select, 1.1)
		new_seed := rng_next(&g.rng_state) % 9999999 + 1000
		if g.mode == .Coop_Mission && ns.role == .Host {
			net_host_start_mission(g, ns, g.mission_idx, new_seed)
		} else {
			generate_mission_level(g, g.mission_idx, new_seed)
			g.screen = .Playing
		}
	case 2:
		// FREEDOM SALUTE! Interactive fireworks volley + Bro flex + Eagle flap + voice cheer!
		g_victory_ui.salute_count += 1
		g_victory_ui.eagle_bounce = 1.0
		g_victory_ui.bro_bounce = 1.0
		g_victory_ui.stamp_shake = 5.0
		victory_spawn_firework(sw * 0.20, sh * 0.24, 24, s)
		victory_spawn_firework(sw * 0.80, sh * 0.24, 24, s)
		victory_spawn_firework(sw * 0.50, sh * 0.14, 24, s)
		audio_play(.Exp_Small, 1.2, 0.72)
		audio_play_bro_taunt(hero_bro)
	case 3:
		audio_play(.Menu_Select, 0.95)
		net_disconnect(ns)
		g.screen = .Main_Menu
	}
}

// ============================================================================
// 6. MISSION FAILED — 2K Crimson Armored Skull Screen
// ============================================================================
@(private="file")
ui_mission_failed :: proc(g: ^Game_State, ns: ^Net_Session, sw, sh: f32, allow_input: bool) {
	rl.DrawRectangle(0, 0, i32(sw), i32(sh), {22, 6, 10, 218})
	s := max(0.75, sh / 900.0)

	pw := 680.0 * s
	ph := 360.0 * s
	px := (sw - pw) * 0.5
	py := (sh - ph) * 0.5
	draw_hibit_panel(px, py, pw, ph, s, {255, 62, 56, 255}, {28, 10, 14, 242})
	draw_usa_emblem(3, sw * 0.5, py - 10 * s, 146 * s)

	t := cstring("ALL BROS DOWN!")
	ui_draw_text_centered(t, i32(sw * 0.5), i32(py + 76 * s), i32(54 * s), {255, 66, 58, 255}, .Display)

	st := fmt.ctprintf("KILLS: %d   |   TILES DESTROYED: %d   |   FRIENDLY FIRE: %d",
		g.stats.enemies_killed, g.stats.tiles_destroyed, g.stats.ff_kills)
	ui_draw_text_centered(st, i32(sw * 0.5), i32(py + 166 * s), i32(18 * s), {240, 226, 218, 255}, .Pixel)

	ky := py + 258 * s
	kx := sw * 0.5 - 300 * s
	kx += draw_keycap(kx, ky, s, "ENTER", {115, 255, 145, 255}) + 8 * s
	draw_shadow_text("RETRY", i32(kx), i32(ky + 6 * s), i32(17 * s), rl.WHITE); kx += 90 * s
	kx += draw_keycap(kx, ky, s, "R") + 8 * s
	draw_shadow_text("NEW SEED", i32(kx), i32(ky + 6 * s), i32(17 * s), rl.WHITE); kx += 126 * s
	kx += draw_keycap(kx, ky, s, "ESC", {255, 105, 95, 255}) + 8 * s
	draw_shadow_text("MAIN MENU", i32(kx), i32(ky + 6 * s), i32(17 * s), rl.WHITE)

	if allow_input {
		if rl.IsKeyPressed(.ENTER) {
			generate_mission_level(g, g.mission_idx, g.current_seed)
			g.screen = .Playing
		} else if rl.IsKeyPressed(.R) {
			generate_mission_level(g, g.mission_idx, rng_next(&g.rng_state) % 9999999 + 1000)
			g.screen = .Playing
		} else if rl.IsKeyPressed(.ESCAPE) {
			audio_play(.Menu_Select, 1.0)
			net_disconnect(ns)
			g.screen = .Main_Menu
		}
	}
}

// ============================================================================
// 7. CONTROLS & 6-BRO ROSTER — 2K Hi-Bit Keycaps & Live 144x144 Portraits!
// ============================================================================
@(private="file")
ui_controls_help :: proc(g: ^Game_State, sw, sh: f32, allow_input: bool) {
	bg_tex := g_sprites.usa_campaign_bg_2k if g_sprites.usa_campaign_bg_2k.id != 0 else g_sprites.menu_bg_2k
	draw_bg_cover(bg_tex, sw, sh, 125, 175, 0.22)

	s := max(0.72, sh / 900.0)
	pad := 48.0 * s

	// Top Header
	draw_hibit_panel(pad, 24 * s, sw - pad * 2, 74 * s, s, {255, 224, 72, 255}, {14, 20, 38, 236}, true)
	draw_usa_emblem(1, pad + 42 * s, 64 * s, 58 * s, 1.0)
	draw_usa_emblem(0, sw - pad - 48 * s, 62 * s, 68 * s, 1.0)
	draw_shadow_text("CONTROLS & 6-BRO LIBERATION ROSTER", i32(pad + 90 * s), i32(43 * s), i32(30 * s), {255, 232, 82, 255})

	// Left Column: Combat Controls + Debug Hotkeys (with 2K Keycaps!)
	lw := (sw - pad * 2 - 28 * s) * 0.46
	draw_hibit_panel(pad, 118 * s, lw, 412 * s, s, {105, 195, 255, 255}, {14, 20, 34, 234})
	draw_shadow_text("COMBAT CONTROLS (KEYBOARD / GAMEPAD)", i32(pad + 22 * s), i32(136 * s), i32(19 * s), {115, 230, 255, 255})

	Key_Bind :: struct { k: cstring, desc: cstring }
	binds := [7]Key_Bind{
		{"A / D",        "Move & Aim Horizontal (Left / Right)"},
		{"W / S",        "Climb Walls, Ladders & Crouch"},
		{"SPACE / Z",    "Jump / Double-Jump Flip / Wall-Jump (A)"},
		{"J / X / F",    "Primary Weapon (Gamepad X / RT)"},
		{"L / C / E",    "Special Ability (Gamepad Y / RB)"},
		{"H / V / SHFT", "Melee / Chainsaw / Toss (Gamepad B)"},
		{"Q / T",        "Freedom Taunt Voice Line (LT)"},
	}
	for b, i in binds {
		ry := 178.0 * s + f32(i) * 46.0 * s
		kw := draw_keycap(pad + 22 * s, ry, s, b.k, {255, 224, 76, 255})
		draw_shadow_text(b.desc, i32(pad + 34 * s + kw), i32(ry + 6 * s), i32(16 * s), rl.WHITE)
	}

	// Tactical / System Shortcuts Panel (Dev Cheats shown ONLY in ODIN_DEBUG or --dev mode!)
	draw_hibit_panel(pad, 548 * s, lw, 266 * s, s, {255, 196, 68, 255}, {14, 20, 34, 234})
	if g.debug.dev_mode {
		draw_shadow_text("DEVELOPER DEBUG HOTKEYS [--DEV MODE]", i32(pad + 22 * s), i32(566 * s), i32(19 * s), {255, 228, 82, 255})
		dbinds := [5]Key_Bind{
			{"F1",  "Toggle Hitboxes, FPS & Net Telemetry"},
			{"F2",  "Instant Swap to Next Bro"},
			{"F3",  "Toggle God Mode (Invincible)"},
			{"F4",  "Warp Straight to Boss / Evacuation"},
			{"F5 / F6 / F11", "New Seed  |  CRT Scanlines  |  Fullscreen"},
		}
		for b, i in dbinds {
			ry := 604.0 * s + f32(i) * 40.0 * s
			kw := draw_keycap(pad + 22 * s, ry, s, b.k, {120, 240, 165, 255})
			draw_shadow_text(b.desc, i32(pad + 34 * s + kw), i32(ry + 6 * s), i32(15 * s), {226, 234, 246, 255})
		}
	} else {
		draw_shadow_text("SYSTEM & CAMPAIGN SHORTCUTS", i32(pad + 22 * s), i32(566 * s), i32(19 * s), {255, 228, 82, 255})
		sbinds := [5]Key_Bind{
			{"ESC",           "Pause Mission & Open 4-Tab AAA Options"},
			{"F11 / ALT+ENT", "Toggle Borderless 2K Fullscreen"},
			{"F6 / F9",       "Cycle CRT Overlay  |  FPS Telemetry HUD"},
			{"C / V",         "Replay Mission Story Cutscene / Epilogue"},
			{"TAB",           "Switch Steamworks / LAN UDP in Co-op Lobby"},
		}
		for b, i in sbinds {
			ry := 604.0 * s + f32(i) * 40.0 * s
			kw := draw_keycap(pad + 22 * s, ry, s, b.k, {120, 240, 165, 255})
			draw_shadow_text(b.desc, i32(pad + 34 * s + kw), i32(ry + 6 * s), i32(15 * s), {226, 234, 246, 255})
		}
	}

	// Right Column: 6-Bro Roster with REAL 2K Hi-Bit 144x144 Portraits!
	rx := pad + lw + 28 * s
	rw := sw - pad - rx
	draw_hibit_panel(rx, 118 * s, rw, 696 * s, s, {245, 76, 60, 255}, {14, 20, 34, 234})
	draw_shadow_text("THE 6 FREEDOM BROS", i32(rx + 24 * s), i32(136 * s), i32(20 * s), {255, 130, 102, 255})

	for b in Bro_Kind {
		spec := BRO_SPECS[b]
		cy := 172.0 * s + f32(b) * 104.0 * s
		ch := 92.0 * s
		draw_hibit_panel(rx + 20 * s, cy, rw - 40 * s, ch, s, spec.bandana_color, {20, 26, 44, 232})

		// 2K Hi-Bit Portrait Frame
		px := rx + 30 * s
		py := cy + 8 * s
		psz := 76.0 * s
		rl.DrawRectangle(i32(px), i32(py), i32(psz), i32(psz), {12, 16, 28, 255})
		rl.DrawRectangleLinesEx({px, py, psz, psz}, 2.0, spec.bandana_color)
		if g_sprites.bro_models[b].id != 0 {
			tex := g_sprites.bro_models[b]
			rl.DrawTexturePro(tex, {14, 2, 112, 112}, {px + 2, py + 2, psz - 4, psz - 4}, {0, 0}, 0, rl.WHITE)
		}

		tx := i32(px + psz + 16 * s)
		draw_shadow_text(fmt.ctprintf("%s  //  %s", spec.name, spec.tagline), tx, i32(cy + 14 * s), i32(19 * s), {255, 234, 86, 255})
		draw_shadow_text(fmt.ctprintf("PRIMARY: %s", spec.weapon_name), tx, i32(cy + 42 * s), i32(14 * s), {224, 234, 248, 255})
		draw_shadow_text(fmt.ctprintf("SPECIAL: %s   |   MELEE: %s", spec.special_name, spec.melee_name), tx, i32(cy + 64 * s), i32(14 * s), {185, 212, 240, 255})
	}

	// Bottom Back Keycap
	ky := sh - 56 * s
	kx := pad
	kx += draw_keycap(kx, ky, s, "ESC / ENTER", {255, 224, 76, 255}) + 10 * s
	draw_shadow_text("BACK TO MAIN MENU", i32(kx), i32(ky + 6 * s), i32(18 * s), {255, 232, 92, 255})

	if allow_input && (rl.IsKeyPressed(.ESCAPE) || rl.IsKeyPressed(.ENTER)) {
		audio_play(.Menu_Select, 1.0)
		g.screen = .Main_Menu
	}
}
