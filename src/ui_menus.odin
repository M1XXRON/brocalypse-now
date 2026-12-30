package main

import "core:fmt"
import "core:math"
import rl "vendor:raylib"
import netcode "net"

// ============================================================================
// 2. SOLO CAMPAIGN SELECT — GIANT USA EAGLE, STARS & STRIPES, FREEDOM OPS!
// ============================================================================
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
// 7. CONTROLS & 6-BRO ROSTER — 2K Hi-Bit Keycaps & Live 144x144 Portraits!
// ============================================================================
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
