package main

import "core:fmt"
import "core:math"
import rl "vendor:raylib"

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

