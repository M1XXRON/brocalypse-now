package main

import "core:fmt"
import "core:math"
import rl "vendor:raylib"

// ============================================================================
// BROCALYPSE NOW — 2K Hi-Bit Animated Comic Cutscene Engine
// Powers both:
//   1. 13 Major 10-Second 3-Panel 2K Comic Cutscenes (camera pan/zoom, impact
//      flashes, screen shake, speedlines, dual-voice VO & 80s metal OST)
//   2. 28 Dynamic 7-Second Tactical Comic Mini-Cuts (live biome parallax,
//      spring-animated dual 2K character portraits, comic speech bubbles)
// ============================================================================

Story_Cutscene_State :: struct {
	active:          bool,
	scene_idx:       i32,     // 0..39 = pre-mission, 40 = Final Campaign Epilogue
	timer:           f32,
	beat_idx:        i32,     // 0, 1, 2
	beat_timer:      f32,
	beat_dur:        f32,     // Exact audio-driven duration for current spoken line!
	beat_vo_started: bool,    // True once current beat's exact WAV has been triggered
	finale_hold:     bool,    // Brief 0.85s full-page zoom-out after beat 2 finishes on Major Comics
	finale_timer:    f32,
	cam_x:           f32,     // smoothed normalized 0..1 focal point
	cam_y:           f32,
	cam_zoom:        f32,
	shake:           f32,
	flash_alpha:     f32,
	return_screen:   Screen_State, // .Playing (starts mission), .Solo_Select (replay), .Mission_Complete (epilogue)
	pending_mission: i32,
	pending_seed:    u64,
}

story_compute_beat_duration :: proc(scene_idx, beat_idx: i32) -> f32 {
	si := clamp(scene_idx, 0, i32(STORY_SCENE_COUNT - 1))
	bi := clamp(beat_idx, 0, i32(STORY_BEATS_PER_SCENE - 1))
	wav_dur := audio_get_story_beat_duration(si, bi)
	if wav_dur > 0.25 {
		// Exact spoken WAV duration + 0.40s comic beat pause (never cuts off a single word!)
		return max(1.8, wav_dur + 0.40)
	}
	// Headless / no-audio fallback proportional to line character length
	line_len := f32(len(STORY_SCENES[si].beats[bi].line))
	return clamp(1.9 + line_len * 0.042, 2.4, 5.2)
}

story_cutscene_enter_beat :: proc(g: ^Game_State, new_beat: i32, play_vo_now: bool) {
	st := &g.story
	sc := STORY_SCENES[st.scene_idx]
	bi := clamp(new_beat, 0, i32(STORY_BEATS_PER_SCENE - 1))
	b := sc.beats[bi]

	st.beat_idx        = bi
	st.beat_timer      = 0
	st.beat_dur        = story_compute_beat_duration(st.scene_idx, bi)
	st.beat_vo_started = false
	st.shake           = max(st.shake, b.shake)
	if b.flash { st.flash_alpha = 0.82 }
	if b.sfx_boom {
		audio_play(.Exp_Small, 0.90 + f32(bi) * 0.06, 0.72)
	} else if bi > 0 {
		audio_play(.Menu_Move, 1.05, 0.55)
	}
	if play_vo_now {
		st.beat_vo_started = true
		audio_play_story_beat(st.scene_idx, bi)
	}
}

story_cutscene_start :: proc(g: ^Game_State, scene_idx: i32, return_screen: Screen_State, pending_mission: i32 = -1, pending_seed: u64 = 0) {
	idx := clamp(scene_idx, 0, i32(STORY_SCENE_COUNT - 1))
	sc := STORY_SCENES[idx]
	b0 := sc.beats[0]

	g.story = Story_Cutscene_State{
		active          = true,
		scene_idx       = idx,
		timer           = 0,
		beat_idx        = 0,
		beat_timer      = 0,
		beat_dur        = story_compute_beat_duration(idx, 0),
		beat_vo_started = false,
		finale_hold     = false,
		finale_timer    = 0,
		cam_x           = b0.focus_x,
		cam_y           = b0.focus_y,
		cam_zoom        = max(1.0, b0.zoom - 0.14),
		shake           = b0.shake,
		flash_alpha     = 0.85 if b0.flash else 0.35,
		return_screen   = return_screen,
		pending_mission = pending_mission,
		pending_seed    = pending_seed,
	}
	g.screen = .Story_Cutscene

	if b0.sfx_boom {
		audio_play(.Exp_Small, 0.92, 0.74)
	} else {
		audio_play(.Menu_Select, 0.95, 0.62)
	}
}

story_cutscene_finish :: proc(g: ^Game_State, ns: ^Net_Session) {
	st := &g.story
	if !st.active { return }
	st.active = false
	audio_stop_story_vo()

	switch st.return_screen {
	case .Playing:
		m_idx := st.pending_mission if st.pending_mission >= 0 else clamp(st.scene_idx, 0, i32(SOLO_LEVEL_COUNT - 1))
		seed := st.pending_seed if st.pending_seed != 0 else MISSIONS[m_idx].default_seed
		start_mission_direct(g, ns, m_idx, seed)
	case .Solo_Select:
		g.screen = .Solo_Select
	case .Mission_Complete:
		g.screen = .Mission_Complete
	case .Codex:
		g.screen = .Codex
	case .Intro_Preview, .Main_Menu, .Coop_Lobby, .Paused, .Mission_Failed, .Controls_Help, .Story_Cutscene, .Options:
		g.screen = .Main_Menu
	}
}

story_cutscene_update :: proc(g: ^Game_State, ns: ^Net_Session, dt: f32, allow_input: bool) {
	st := &g.story
	if !st.active { return }
	sc := STORY_SCENES[st.scene_idx]

	st.timer += dt
	st.beat_timer += dt
	st.flash_alpha = max(0, st.flash_alpha - dt * 2.6)
	st.shake *= math.pow(f32(0.008), dt)
	if st.shake < 0.15 { st.shake = 0 }

	// Trigger beat 0 VO after crisp 0.18s scene-slam delay (beats 1 & 2 start immediately on beat entry!)
	if !st.finale_hold && !st.beat_vo_started && st.beat_timer >= 0.18 {
		st.beat_vo_started = true
		audio_play_story_beat(st.scene_idx, st.beat_idx)
	}

	// Smart Step / Skip Controls:
	//   [SPACE / ENTER / CLICK / Gamepad A] -> Advance immediately to NEXT dialogue line (stops old VO, starts next VO!)
	//   [ESC / Gamepad Start]               -> Skip ENTIRE cutscene straight into mission!
	if allow_input && st.beat_timer > 0.20 {
		skip_all := rl.IsKeyPressed(.ESCAPE) ||
			(rl.IsGamepadAvailable(0) && rl.IsGamepadButtonPressed(0, .MIDDLE_RIGHT))
		if skip_all {
			audio_play(.Menu_Select, 1.05, 0.8)
			story_cutscene_finish(g, ns)
			return
		}
		next_line := rl.IsKeyPressed(.SPACE) || rl.IsKeyPressed(.ENTER) || rl.IsMouseButtonPressed(.LEFT) ||
			(rl.IsGamepadAvailable(0) && rl.IsGamepadButtonPressed(0, .RIGHT_FACE_DOWN))
		if next_line {
			if !st.finale_hold && st.beat_idx + 1 < STORY_BEATS_PER_SCENE {
				story_cutscene_enter_beat(g, st.beat_idx + 1, true)
			} else {
				audio_play(.Menu_Select, 1.05, 0.8)
				story_cutscene_finish(g, ns)
				return
			}
		}
	}

	// Audio-Driven Auto-Advance: NEVER cuts off a single spoken word!
	if st.finale_hold {
		st.finale_timer += dt
		if st.finale_timer >= 0.85 {
			story_cutscene_finish(g, ns)
			return
		}
	} else {
		vo_busy := st.beat_vo_started && audio_is_story_vo_playing()
		// Wait until BOTH beat_dur elapsed AND the spoken WAV fully finished (+ safety cap 12s)
		if (st.beat_timer >= st.beat_dur && !vo_busy) || st.beat_timer >= 12.0 {
			if st.beat_idx + 1 < STORY_BEATS_PER_SCENE {
				story_cutscene_enter_beat(g, st.beat_idx + 1, true)
			} else if sc.comic_idx >= 0 {
				audio_stop_story_vo()
				st.finale_hold = true
				st.finale_timer = 0
			} else {
				story_cutscene_finish(g, ns)
				return
			}
		}
	}

	// Smooth camera pan + slight Ken Burns zoom-in during each panel beat, then full-page pullback at finale!
	b := sc.beats[st.beat_idx]
	target_x := f32(0.50) if st.finale_hold else b.focus_x
	target_y := f32(0.50) if st.finale_hold else b.focus_y
	target_zoom := f32(1.02) if st.finale_hold else (b.zoom + min(0.09, st.beat_timer * 0.024))

	smooth := min(1.0, dt * 6.5)
	st.cam_x += (target_x - st.cam_x) * smooth
	st.cam_y += (target_y - st.cam_y) * smooth
	st.cam_zoom += (target_zoom - st.cam_zoom) * smooth
}

@(private="file")
draw_comic_word_wrapped :: proc(text: string, x, y, max_w, font_sz, line_h: i32, visible_chars: i32, col: rl.Color) {
	ui_draw_text_wrapped(text, x, y, max_w, font_sz, line_h, col, .UI, visible_chars)
}

@(private="file")
draw_portrait_card :: proc(pid: Story_Portrait_Id, rect: rl.Rectangle, accent: rl.Color, speaking: bool, pulse_t: f32) {
	r := rect
	if speaking {
		bump := math.sin(pulse_t * 14.0) * 3.0
		r.y += bump
	}
	// Comic drop shadow
	rl.DrawRectangleRec({r.x + 6, r.y + 6, r.width, r.height}, {0, 0, 0, 195})
	rl.DrawRectangleRec(r, {18, 22, 32, 255})

	tex := g_sprites.story_portraits[pid]
	tint := rl.WHITE if speaking else rl.Color{135, 140, 152, 255}
	if tex.id != 0 {
		rl.DrawTexturePro(tex, {0, 0, f32(tex.width), f32(tex.height)}, {r.x + 4, r.y + 4, r.width - 8, r.height - 8}, {0, 0}, 0, tint)
	}

	// Crisp comic frame border
	bcol := accent if speaking else rl.Color{88, 96, 114, 220}
	rl.DrawRectangleLinesEx(r, 4.0 if speaking else 2.5, bcol)
	if speaking {
		rl.DrawRectangleLinesEx({r.x - 3, r.y - 3, r.width + 6, r.height + 6}, 2.0, {255, 245, 180, 180})
	}

	// Name tag banner beneath portrait
	name_c := fmt.ctprintf("%s", STORY_PORTRAIT_NAMES[pid])
	tag_h: f32 = 24
	tag_r := rl.Rectangle{r.x, r.y + r.height - tag_h, r.width, tag_h}
	rl.DrawRectangleRec(tag_r, {12, 14, 20, 232})
	rl.DrawRectangleRec({tag_r.x, tag_r.y, tag_r.width, 2}, bcol)
	nw := ui_measure_text(name_c, 14, .Pixel)
	ui_draw_text(name_c, i32(tag_r.x + (tag_r.width - f32(nw)) * 0.5), i32(tag_r.y + 4), 14, accent if speaking else rl.Color{185, 192, 205, 255}, .Pixel)
}

story_cutscene_render :: proc(g: ^Game_State) {
	st := &g.story
	if !st.active { return }
	sc := STORY_SCENES[st.scene_idx]
	b := sc.beats[st.beat_idx]

	sw := f32(rl.GetScreenWidth())
	sh := f32(rl.GetScreenHeight())

	sx := rng_range(&g.rng_state, -st.shake, st.shake) if st.shake > 0.2 else 0
	sy := rng_range(&g.rng_state, -st.shake, st.shake) if st.shake > 0.2 else 0

	rl.ClearBackground({10, 12, 18, 255})

	is_villain_beat := (b.speaker == .General)
	accent := rl.Color{255, 72, 62, 255} if is_villain_beat else rl.Color{255, 212, 68, 255}

	if sc.comic_idx >= 0 && g_sprites.story_comics[sc.comic_idx].id != 0 {
		// ====================================================================
		// MODE 1: MAJOR 10-SECOND 3-PANEL 2K HI-BIT COMIC CUTSCENE!
		// ====================================================================
		tex := g_sprites.story_comics[sc.comic_idx]
		tw := f32(tex.width)
		th := f32(tex.height)

		// Viewport window framed between sleek cinema letterbox bars
		top_bar := sh * 0.085
		bot_bar := sh * 0.225
		view_h := sh - top_bar - bot_bar
		view_w := sw
		view_aspect := view_w / max(view_h, 1.0)

		// Compute zoomed source rectangle centered on (cam_x, cam_y)
		// Allow crisp comic zoom up to 2.1x on the active vertical panel while preserving aspect ratio!
		src_w := tw / st.cam_zoom
		src_h := src_w / view_aspect
		if src_h > th {
			src_h = th
			src_w = min(tw, src_h * view_aspect)
		}
		src_x := clamp(st.cam_x * tw - src_w * 0.5, 0, max(0, tw - src_w))
		src_y := clamp(st.cam_y * th - src_h * 0.5, 0, max(0, th - src_h))

		dst := rl.Rectangle{sx, top_bar + sy, view_w, view_h}
		rl.DrawTexturePro(tex, {src_x, src_y, src_w, src_h}, dst, {0, 0}, 0, rl.WHITE)

		// Dim inactive comic panels softly during beats 0..2 so the active panel pops dramatically!
		if !st.finale_hold {
			panel_l := f32(st.beat_idx) / 3.0
			panel_r := f32(st.beat_idx + 1) / 3.0
			// Map normalized comic X to screen X inside current camera viewport
			sx_l := ((panel_l * tw - src_x) / max(src_w, 1.0)) * view_w + sx
			sx_r := ((panel_r * tw - src_x) / max(src_w, 1.0)) * view_w + sx
			if sx_l > 0 {
				rl.DrawRectangleRec({0, top_bar, min(sw, sx_l), view_h}, {6, 8, 14, 155})
			}
			if sx_r < sw {
				rl.DrawRectangleRec({max(0, sx_r), top_bar, sw - max(0, sx_r), view_h}, {6, 8, 14, 155})
			}
			rl.DrawRectangleLinesEx({clamp(sx_l, 0, sw), top_bar + 2, max(4, clamp(sx_r, 0, sw) - clamp(sx_l, 0, sw)), view_h - 4}, 3.5, accent)
		}

		// Comic halftone / action speedlines on edge during impact!
		if st.shake > 1.5 || st.beat_timer < 0.45 {
			line_alpha := u8(clamp((st.shake * 10.0) + max(0, 0.45 - st.beat_timer) * 180.0, 0, 145))
			for k in 0 ..< 16 {
				ang := f32(k) * (math.PI * 2.0 / 16.0) + st.timer * 0.3
				cx, cy := sw * 0.5, top_bar + view_h * 0.5
				r0 := min(sw, view_h) * 0.42
				r1 := max(sw, view_h) * 0.72
				rl.DrawLineEx(
					{cx + math.cos(ang) * r0, cy + math.sin(ang) * r0},
					{cx + math.cos(ang) * r1, cy + math.sin(ang) * r1},
					2.5,
					{accent.r, accent.g, accent.b, line_alpha},
				)
			}
		}

		// Sleek comic letterbox borders
		rl.DrawRectangleRec({0, 0, sw, top_bar}, {8, 10, 15, 255})
		rl.DrawRectangleRec({0, sh - bot_bar, sw, bot_bar}, {8, 10, 15, 255})
		rl.DrawRectangleRec({0, top_bar - 3, sw, 3}, accent)
		rl.DrawRectangleRec({0, sh - bot_bar, sw, 3}, accent)

		// Bottom Dialogue Strip with speaker 2K portrait + comic speech bubble!
		p_sz := min(bot_bar - 20.0, 134.0)
		p_x := f32(28.0) if !b.right_side else (sw - p_sz - 28.0)
		p_y := sh - bot_bar + (bot_bar - p_sz) * 0.5
		draw_portrait_card(b.speaker, {p_x + sx * 0.4, p_y + sy * 0.4, p_sz, p_sz}, accent, true, st.beat_timer)

		// Comic Speech Box beside portrait
		box_x := (p_x + p_sz + 22.0) if !b.right_side else f32(28.0)
		box_w := sw - p_sz - 78.0
		box_y := sh - bot_bar + 16.0
		box_h := bot_bar - 36.0
		rl.DrawRectangleRec({box_x + 4, box_y + 4, box_w, box_h}, {0, 0, 0, 180})
		rl.DrawRectangleRec({box_x, box_y, box_w, box_h}, {20, 24, 36, 245})
		rl.DrawRectangleLinesEx({box_x, box_y, box_w, box_h}, 3.0, accent)

		// Speaker header + audio-synced typewriter comic dialogue!
		sp_c := fmt.ctprintf("%s:", STORY_PORTRAIT_NAMES[b.speaker])
		ui_draw_text(sp_c, i32(box_x + 18), i32(box_y + 11), 19, accent, .Display)
		speak_span := max(1.0, st.beat_dur - 0.55)
		vis_chars := i32(clamp(st.beat_timer / speak_span, 0.0, 1.0) * f32(len(b.line))) + 2
		draw_comic_word_wrapped(b.line, i32(box_x + 18), i32(box_y + 40), i32(box_w - 36), 22, 28, vis_chars, rl.WHITE)
	} else {
		// ====================================================================
		// MODE 2: DYNAMIC 7-SECOND TACTICAL COMIC MINI-CUT (28 INTERMEDIATE LEVELS)
		// Live biome parallax + radar grid + spring dual 2K character portraits!
		// ====================================================================
		bt := g_sprites.biomes[sc.biome]
		scroll := st.timer * 32.0
		if bt.bg_sky.id != 0 {
			rl.DrawTexturePro(bt.bg_sky, {scroll * 0.15, 0, f32(bt.bg_sky.width), f32(bt.bg_sky.height)}, {0, 0, sw, sh}, {0, 0}, 0, {165, 170, 188, 255})
		}
		if bt.bg_mid.id != 0 {
			rl.DrawTexturePro(bt.bg_mid, {scroll * 0.45, 0, f32(bt.bg_mid.width), f32(bt.bg_mid.height)}, {0, sh * 0.08, sw, sh * 0.92}, {0, 0}, 0, {140, 148, 165, 255})
		}
		if bt.bg_near.id != 0 {
			rl.DrawTexturePro(bt.bg_near, {scroll * 0.90, 0, f32(bt.bg_near.width), f32(bt.bg_near.height)}, {0, sh * 0.16, sw, sh * 0.84}, {0, 0}, 0, {120, 128, 145, 255})
		}

		// Dark tactical overlay + 80s glowing CRT radar grid
		rl.DrawRectangleRec({0, 0, sw, sh}, {10, 14, 24, 172})
		grid_col := rl.Color{75, 220, 125, 24} if sc.biome == .Jungle else (rl.Color{110, 210, 255, 26} if sc.biome == .Mountain else (rl.Color{255, 165, 65, 24} if sc.biome == .Refinery else rl.Color{255, 72, 65, 26}))
		for gx := f32(0); gx < sw; gx += 48 {
			rl.DrawLine(i32(gx), 0, i32(gx), i32(sh), grid_col)
		}
		for gy := f32(0); gy < sh; gy += 48 {
			rl.DrawLine(0, i32(gy), i32(sw), i32(gy), grid_col)
		}

		// Comic panel framing box in center
		panel_w := min(sw - 80.0, 1080.0)
		panel_h := min(sh - 130.0, 520.0)
		panel_x := (sw - panel_w) * 0.5 + sx
		panel_y := (sh - panel_h) * 0.5 + 14.0 + sy
		rl.DrawRectangleRec({panel_x + 8, panel_y + 8, panel_w, panel_h}, {0, 0, 0, 195})
		rl.DrawRectangleRec({panel_x, panel_y, panel_w, panel_h}, {16, 20, 30, 238})
		rl.DrawRectangleLinesEx({panel_x, panel_y, panel_w, panel_h}, 4.0, accent)

		// Spring-in animation for Left & Right 2K Portraits
		enter_t := clamp(st.timer / 0.32, 0.0, 1.0)
		ease_out := 1.0 - (1.0 - enter_t) * (1.0 - enter_t) * (1.0 - enter_t)
		p_sz := min(panel_w * 0.24, 224.0)
		py := panel_y + 52.0
		left_x  := panel_x + 34.0 - (1.0 - ease_out) * 140.0
		right_x := panel_x + panel_w - p_sz - 34.0 + (1.0 - ease_out) * 140.0

		left_speaking  := !b.right_side
		right_speaking := b.right_side
		l_acc := rl.Color{255, 72, 62, 255} if sc.left_actor == .General else rl.Color{255, 212, 68, 255}
		r_acc := rl.Color{255, 72, 62, 255} if sc.right_actor == .General else rl.Color{110, 225, 255, 255}

		draw_portrait_card(sc.left_actor,  {left_x,  py, p_sz, p_sz}, l_acc, left_speaking,  st.beat_timer)
		draw_portrait_card(sc.right_actor, {right_x, py, p_sz, p_sz}, r_acc, right_speaking, st.beat_timer)

		// Center VS / COMMS LIVE animated waveform between portraits
		mid_x := panel_x + panel_w * 0.5
		mid_y := py + p_sz * 0.5
		comm_c := fmt.ctprintf("COMMS LINK // CH-%02d", st.scene_idx + 1)
		ui_draw_text_centered(comm_c, i32(mid_x), i32(py + 18), 15, {165, 195, 215, 210}, .Pixel)
		for k in -10 ..= 10 {
			bx := mid_x + f32(k) * 11.0
			amp := (10.0 + 26.0 * math.abs(math.sin(st.timer * 14.0 + f32(k) * 0.55))) * (1.0 - math.abs(f32(k)) / 13.0)
			rl.DrawRectangleRec({bx - 3, mid_y - amp, 6, amp * 2}, accent)
		}

		// Dramatic Comic Speech Bubble below portraits
		bub_x := panel_x + 34.0
		bub_y := py + p_sz + 24.0
		bub_w := panel_w - 68.0
		bub_h := panel_h - (p_sz + 94.0)
		rl.DrawRectangleRec({bub_x + 4, bub_y + 4, bub_w, bub_h}, {0, 0, 0, 185})
		rl.DrawRectangleRec({bub_x, bub_y, bub_w, bub_h}, {24, 28, 42, 248})
		rl.DrawRectangleLinesEx({bub_x, bub_y, bub_w, bub_h}, 3.0, accent)

		// Comic speech tail triangle pointing to active speaker
		tail_x := (left_x + p_sz * 0.5) if left_speaking else (right_x + p_sz * 0.5)
		rl.DrawTriangle({tail_x - 16, bub_y}, {tail_x + 16, bub_y}, {tail_x, bub_y - 18}, accent)
		rl.DrawTriangle({tail_x - 11, bub_y + 2}, {tail_x + 11, bub_y + 2}, {tail_x, bub_y - 12}, {24, 28, 42, 248})

		sp_c := fmt.ctprintf("%s:", STORY_PORTRAIT_NAMES[b.speaker])
		ui_draw_text(sp_c, i32(bub_x + 20), i32(bub_y + 12), 19, accent, .Display)
		speak_span := max(1.0, st.beat_dur - 0.55)
		vis_chars := i32(clamp(st.beat_timer / speak_span, 0.0, 1.0) * f32(len(b.line))) + 2
		draw_comic_word_wrapped(b.line, i32(bub_x + 20), i32(bub_y + 42), i32(bub_w - 40), 22, 28, vis_chars, rl.WHITE)
	}

	// Top Header Bar (Phase Tag + Episode Title + 3-Panel Progress Pips)
	phase_c := fmt.ctprintf("%s", sc.phase_tag)
	title_c := fmt.ctprintf("%s", sc.title)
	ui_draw_text(phase_c, 26, 10, 14, accent, .Pixel)
	ui_draw_text(title_c, 26, 28, 24, rl.WHITE, .Display)

	// 3 Panel Progress Pips + Smart Step / Skip Prompt on top-right
	pip_w: f32 = 42.0
	for pi in i32(0) ..< 3 {
		px := sw - 26.0 - f32(3 - pi) * (pip_w + 8.0)
		pcol := accent if pi <= st.beat_idx else rl.Color{58, 66, 84, 220}
		rl.DrawRectangleRec({px, 18, pip_w, 8}, pcol)
	}
	skip_c := fmt.ctprintf("[SPACE/CLICK] NEXT (%d/3)  |  [ESC] SKIP", st.beat_idx + 1)
	skw := ui_measure_text(skip_c, 14, .Pixel)
	ui_draw_text(skip_c, i32(sw - 26.0 - f32(skw)), 34, 14, {210, 220, 238, 225}, .Pixel)

	// White/Red Comic Impact Flash Overlay
	if st.flash_alpha > 0.01 {
		fa := u8(clamp(st.flash_alpha * 185.0, 0, 210))
		fcol := rl.Color{255, 195, 175, fa} if is_villain_beat else rl.Color{255, 250, 230, fa}
		rl.DrawRectangleRec({0, 0, sw, sh}, fcol)
	}
}
