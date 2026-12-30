package main

import "core:fmt"
import "core:math"
import "core:os"
import "core:path/filepath"
import "core:time"
import rl "vendor:raylib"
import netcode "net"

// ============================================================================
// BROCALYPSE NOW — Main Entry Point, 2K Fullscreen Window, 60Hz Fixed Loop
// ============================================================================

world_view_zoom :: proc(g: ^Game_State) -> f32 {
	// Keeps 18 vertical tiles (~80px/tile on 2K 1440p!) scaled by user's Camera Zoom / FOV option!
	sh := f32(max(rl.GetScreenHeight(), 360))
	fov_mult := graphics_camera_zoom_mult(g.save.graphics.camera_zoom)
	return (sh / 576.0) * max(g.cam.zoom, 0.5) * fov_mult
}

toggle_2k_fullscreen :: proc(g: ^Game_State = nil) {
	if rl.IsWindowState({.BORDERLESS_WINDOWED_MODE}) || rl.IsWindowFullscreen() {
		graphics_apply_display_mode(.Windowed, 0 if g == nil else g.save.graphics.monitor_index, .Res_1280x720)
		if g != nil {
			g.save.graphics.display_mode = .Windowed
			graphics_sync_pending_from_saved(g)
		}
	} else {
		graphics_apply_display_mode(.Borderless_Fullscreen, 0 if g == nil else g.save.graphics.monitor_index, .Native)
		if g != nil {
			g.save.graphics.display_mode = .Borderless_Fullscreen
			graphics_sync_pending_from_saved(g)
		}
	}
}

// Resolve assets directory when launched by double-clicking Brocalypse Now.app on macOS
// (Finder launches .app bundles with cwd="/", while assets live in Contents/Resources/assets)
init_app_working_directory :: proc() {
	if os.exists("assets") {
		return
	}
	exe_path, err := os.get_executable_path(context.temp_allocator)
	if err != nil || len(exe_path) == 0 {
		return
	}
	exe_dir := filepath.dir(exe_path)

	// 1. Standard macOS .app bundle: Contents/MacOS/<bin> -> Contents/Resources/
	res_dir, _ := filepath.join({exe_dir, "..", "Resources"}, context.temp_allocator)
	res_assets, _ := filepath.join({res_dir, "assets"}, context.temp_allocator)
	if os.exists(res_assets) {
		_ = os.set_working_directory(res_dir)
		return
	}

	// 2. Fallback: assets placed directly next to executable (Windows & portable Linux)
	exe_assets, _ := filepath.join({exe_dir, "assets"}, context.temp_allocator)
	if os.exists(exe_assets) {
		_ = os.set_working_directory(exe_dir)
		return
	}

	// 3. Linux AppImage / FHS install: <prefix>/bin/brocalypse_now -> <prefix>/share/brocalypse-now/
	share_dir, _ := filepath.join({exe_dir, "..", "share", "brocalypse-now"}, context.temp_allocator)
	share_assets, _ := filepath.join({share_dir, "assets"}, context.temp_allocator)
	if os.exists(share_assets) {
		_ = os.set_working_directory(share_dir)
	}
}

main :: proc() {
	init_app_working_directory()
	force_lan := false
	start_windowed := false
	autotest_shots := false
	run_benchmark := false
	dev_mode := false
	when ODIN_DEBUG {
		dev_mode = true
	}
	for arg in os.args[1:] {
		if arg == "--lan" || arg == "--udp" {
			force_lan = true
		}
		if arg == "--windowed" || arg == "-w" {
			start_windowed = true
		}
		if arg == "--autotest-shots" {
			autotest_shots = true
			start_windowed = true
		}
		if arg == "--benchmark" || arg == "--bench" {
			run_benchmark = true
		}
		if arg == "--dev" || arg == "--debug-hotkeys" {
			dev_mode = true
		}
	}

	if run_benchmark {
		run_headless_benchmark()
		return
	}

	// Production Steamworks check: if STEAM_PRODUCTION_APP_ID > 0 and Steam needs to relaunch, exit cleanly!
	if !force_lan && !autotest_shots && !dev_mode && netcode.steam_check_restart_if_necessary() {
		return
	}

	flags := rl.ConfigFlags{.WINDOW_RESIZABLE, .WINDOW_HIGHDPI, .VSYNC_HINT}
	if !start_windowed {
		flags += {.BORDERLESS_WINDOWED_MODE}
	}
	rl.SetConfigFlags(flags)

	init_w: i32 = 1280 if start_windowed else SCREEN_W
	init_h: i32 = 720  if start_windowed else SCREEN_H
	rl.InitWindow(init_w, init_h, "BROCALYPSE NOW — 2K HI-BIT EDITION")
	defer rl.CloseWindow()

	// On macOS / Desktop, ensure full monitor resolution borderless 2K fullscreen on launch!
	if !start_windowed {
		mon := rl.GetCurrentMonitor()
		mw := rl.GetMonitorWidth(mon)
		mh := rl.GetMonitorHeight(mon)
		if mw > 0 && mh > 0 {
			rl.SetWindowSize(mw, mh)
			rl.SetWindowPosition(0, 0)
		}
	}

	rl.SetExitKey(.KEY_NULL)
	rl.SetTargetFPS(120)

	sprites_init()
	defer sprites_shutdown()
	defer graphics_shutdown()

	fonts_init()
	defer fonts_shutdown()

	g := new(Game_State)
	defer free(g)

	ns := new(Net_Session)
	defer free(ns)

	g.time_scale = 1.0
	g.rng_state = 0xCAFEBABE19850001
	g.debug.dev_mode = dev_mode

	save_load(g)
	graphics_apply_runtime_settings(g)
	graphics_sync_pending_from_saved(g)
	if !start_windowed && !autotest_shots && g.save.graphics.display_mode != .Borderless_Fullscreen {
		graphics_apply_display_mode(g.save.graphics.display_mode, g.save.graphics.monitor_index, g.save.graphics.resolution)
	}
	audio_init(g.save.sfx_volume, g.save.music_volume, g.save.vo_volume)
	defer audio_shutdown()

	net_session_init(g, ns, force_lan)
	defer net_session_shutdown(ns)

	if autotest_shots {
		run_autotest_visual_playthrough(g, ns)
		return
	}

	// Launch directly into the Live 2K Hi-Bit 6-Bro Action Intro Preview!
	intro_start(g)

	accum: f32 = 0

	for !rl.WindowShouldClose() && !g.should_quit {
		frame_dt := min(rl.GetFrameTime(), 0.05)

		// Smart Laptop / Steam Deck Background Power Saving & Focus Handling:
		// - Auto-pause Solo gameplay on Alt-Tab / Minimize (never pauses Online Co-op!)
		// - Respect MUTE IN BACKGROUND audio preference
		// - Throttle idle render loop to ~18-20 FPS when minimized or unfocused offline!
		is_minimized := rl.IsWindowMinimized()
		is_unfocused := is_minimized || !rl.IsWindowFocused()
		if is_unfocused && !g.bg_was_unfocused {
			if g.screen == .Playing && g.mode == .Solo_Campaign && ns.role == .None {
				g.screen = .Paused
				g.pause_cursor = 0
			}
		}
		g.bg_was_unfocused = is_unfocused
		audio_set_background_muted(is_unfocused && g.save.mute_in_background)

		if is_minimized {
			// Minimal background tick when minimized: keep network alive if in Co-op, otherwise sleep gently!
			if ns.role != .None {
				net_session_tick(g, ns, FIXED_DT)
			}
			rl.PollInputEvents()
			rl.WaitTime(0.05)
			continue
		}

		// Global Fullscreen 2K Toggle: F11, Alt+Enter, or macOS Cmd+F / Cmd+Enter; Cmd+Q quits on macOS
		cmd_held := rl.IsKeyDown(.LEFT_SUPER) || rl.IsKeyDown(.RIGHT_SUPER)
		when ODIN_OS == .Darwin {
			if cmd_held && rl.IsKeyPressed(.Q) {
				g.should_quit = true
				break
			}
		}
		if rl.IsKeyPressed(.F11) || ((rl.IsKeyDown(.LEFT_ALT) || rl.IsKeyDown(.RIGHT_ALT)) && rl.IsKeyPressed(.ENTER)) ||
			(cmd_held && (rl.IsKeyPressed(.F) || rl.IsKeyPressed(.ENTER))) {
			toggle_2k_fullscreen(g)
			save_write(g)
		}
		// Global F9: Cycle AAA Performance Telemetry Overlay (Off -> FPS -> Full Telemetry)
		if rl.IsKeyPressed(.F9) {
			g.save.graphics.perf_overlay = Perf_Overlay_Mode((i32(g.save.graphics.perf_overlay) + 1) % 3)
			save_write(g)
		}

		// Sample local input once per render frame for zero-latency edge detection
		screen_at_frame_start := g.screen
		if g.screen == .Playing {
			if rl.IsKeyPressed(.ESCAPE) {
				g.screen = .Paused
				g.pause_cursor = 0
				audio_play(.Menu_Move, 1.0)
			} else {
				debug_handle_hotkeys(g, ns)
				sampled := poll_local_input()
				lp := &g.players[g.local_slot]
				lp.input.move_x = sampled.move_x
				lp.input.move_y = sampled.move_y
				lp.input.jump_held = sampled.jump_held
				lp.input.fire_held = sampled.fire_held
				if sampled.jump_pressed    { lp.input.jump_pressed = true }
				if sampled.fire_pressed    { lp.input.fire_pressed = true }
				if sampled.special_pressed { lp.input.special_pressed = true }
				if sampled.melee_pressed   { lp.input.melee_pressed = true }
				if sampled.taunt_pressed   { lp.input.taunt_pressed = true }
			}
		}

		// Fixed 60 Hz simulation step with slow-mo & hitstop support
		accum += frame_dt
		for accum >= FIXED_DT {
			accum -= FIXED_DT
			net_session_tick(g, ns, FIXED_DT)

			if g.screen == .Intro_Preview {
				intro_update(g, FIXED_DT)
			} else if g.screen == .Story_Cutscene {
				story_cutscene_update(g, ns, FIXED_DT, true)
			} else if g.screen == .Playing {
				step_gameplay(g, ns, FIXED_DT)
			}
		}

		audio_sync_game_state(g, frame_dt)
		achievement_toast_update(g, frame_dt)
		perf_overlay_update(g, frame_dt)

		// Render Native 2K Fullscreen!
		rl.BeginDrawing()
		rl.ClearBackground({12, 14, 20, 255})

		sw_now := f32(rl.GetScreenWidth())
		sh_now := f32(rl.GetScreenHeight())

		if g.screen == .Story_Cutscene {
			story_cutscene_render(g)
		} else {
			if g.screen == .Intro_Preview || g.screen == .Playing || g.screen == .Paused ||
				(g.screen == .Options && g.options_return_screen == .Paused) ||
				g.screen == .Mission_Complete || g.screen == .Mission_Failed {
				render_world_and_hud(g)
			}
			if g.screen != .Playing {
				ui_update_and_draw(g, ns, g.screen == screen_at_frame_start)
			}
		}
		achievement_toast_render(g, sw_now, sh_now)
		render_brightness_overlay(g, sw_now, sh_now)
		perf_overlay_render(g, sw_now, sh_now)

		rl.EndDrawing()

		// Gentle power-save throttle when unfocused offline (~18-20 FPS to keep fans quiet on laptops & Deck!)
		if is_unfocused && ns.role == .None {
			rl.WaitTime(0.048)
		}
	}

	save_write(g)
}

start_mission_direct :: proc(g: ^Game_State, ns: ^Net_Session, mission_idx: i32, seed: u64) {
	_ = ns
	g.local_slot = 0
	generate_mission_level(g, mission_idx, seed)
	g.screen = .Playing
}

step_gameplay :: proc(g: ^Game_State, ns: ^Net_Session, real_dt: f32) {
	g.sim_tick += 1

	if g.banner_timer > 0 { g.banner_timer = max(0, g.banner_timer - real_dt) }

	if g.hitstop_timer > 0 {
		g.hitstop_timer -= real_dt
		update_camera(g, real_dt)
		return
	}

	if g.slowmo_timer > 0 {
		g.slowmo_timer -= real_dt
		if g.slowmo_timer <= 0 {
			g.time_scale = 1.0
		}
	} else {
		g.time_scale += (1.0 - g.time_scale) * min(1.0, real_dt * 6.0)
	}

	dt := real_dt * g.time_scale
	g.mission_timer += dt
	g.stats.elapsed_time = g.mission_timer

	is_authority := (ns.role != .Client)
	if is_authority {
		players_update(g, dt)
		world_update(g, dt)
		projectiles_update(g, dt)
		enemies_update(g, dt)
		boss_update(g, dt)
		chopper_update(g, dt)
	} else {
		for slot in 0 ..< MAX_PLAYERS {
			if g.players[slot].active && g.players[slot].alive {
				update_bandana(&g.players[slot], dt)
			}
		}
		if g.chopper.active { g.chopper.rotor_angle += dt * 32.0 }
	}

	particles_update(g, dt)
	update_camera(g, real_dt)

	lp := &g.players[g.local_slot]
	lp.input.jump_pressed = false
	lp.input.fire_pressed = false
	lp.input.special_pressed = false
	lp.input.melee_pressed = false
	lp.input.taunt_pressed = false
}

update_camera :: proc(g: ^Game_State, dt: f32) {
	lp := &g.players[g.local_slot]
	target := lp.pos + {lp.facing * 95.0, -28.0}
	if !lp.alive {
		target = g.world.checkpoint
		for slot in 0 ..< MAX_PLAYERS {
			if g.players[slot].active && g.players[slot].alive {
				target = g.players[slot].pos
				break
			}
		}
	}

	zoom := world_view_zoom(g)
	half_w := f32(rl.GetScreenWidth()) * 0.5 / zoom
	half_h := f32(rl.GetScreenHeight()) * 0.5 / zoom
	max_x := max(half_w, f32(g.world.w) * TILE_SIZE - half_w)
	max_y := max(half_h, f32(g.world.h) * TILE_SIZE - half_h)
	target.x = clamp(target.x, half_w, max_x)
	target.y = clamp(target.y, half_h * 0.5, max_y)

	g.cam.pos.x += (target.x - g.cam.pos.x) * min(1.0, dt * 7.5)
	g.cam.pos.y += (target.y - g.cam.pos.y) * min(1.0, dt * 6.5)

	if g.cam.shake > 0.1 {
		g.cam.shake_off = {
			rng_range(&g.rng_state, -g.cam.shake, g.cam.shake),
			rng_range(&g.rng_state, -g.cam.shake, g.cam.shake),
		}
		g.cam.shake *= math.pow(f32(0.002), dt)
	} else {
		g.cam.shake = 0
		g.cam.shake_off = {0, 0}
	}
}

// Headless 60Hz Performance Benchmark (--benchmark): measures heavy combat tick speed,
// O(1) sky heightmap cache lookups, and camera frustum culling ratio across a 200-tile level!
run_headless_benchmark :: proc() {
	g := new(Game_State)
	defer free(g)
	ns := new(Net_Session)
	defer free(ns)

	g.time_scale = 1.0
	g.rng_state = 0xCAFEBABE19850001
	g.save.graphics = graphics_defaults_for_height(1440)
	g.save.difficulty = .Classic_Bro

	// Act 4 Lv.10: heaviest 200-tile Citadel map + Omega-Mech Dreadnought + full enemy/prop density!
	generate_mission_level(g, 39, MISSIONS[39].default_seed)
	g.screen = .Playing
	g.boss.engaged = true
	for i in 0 ..< MAX_ENEMIES {
		if g.enemies[i].active { g.enemies[i].ai = .Alert }
	}
	// Trigger 10 simultaneous heavy explosions + fires to stress particles, gibs, lights & active tiles!
	for k in 0 ..< 10 {
		ex_x := (22.0 + f32(k) * 14.0) * TILE_SIZE
		create_explosion(g, {ex_x, 20.0 * TILE_SIZE}, 96.0, 120.0, 0, true)
	}

	TICKS :: 600 // 10 seconds of intense 60Hz combat simulation!
	t0 := time.now()
	for _ in 0 ..< TICKS {
		step_gameplay(g, ns, FIXED_DT)
	}
	sim_ms := time.duration_milliseconds(time.since(t0))
	avg_tick_ms := sim_ms / f64(TICKS)
	max_sim_fps := 1000.0 / max(avg_tick_ms, 0.0001)

	// Measure O(1) sky-above cache across 10 full passes of all 9,200 tiles
	sky_hits := 0
	t1 := time.now()
	for _ in 0 ..< 10 {
		for ty in i32(0) ..< g.world.h {
			for tx in i32(0) ..< g.world.w {
				if world_has_sky_above(&g.world, tx, ty) { sky_hits += 1 }
			}
		}
	}
	sky_ms := time.duration_milliseconds(time.since(t1))

	// Measure camera frustum culling ratio at 1080p/2K viewport
	vb := Render_View_Bounds{
		min_x = g.cam.pos.x - 512.0,
		max_x = g.cam.pos.x + 512.0,
		min_y = g.cam.pos.y - 288.0,
		max_y = g.cam.pos.y + 288.0,
	}
	drawn, culled: i32
	for i in 0 ..< MAX_DECORS {
		d := &g.decors[i]
		if !d.active { continue }
		if view_in_bounds(vb, d.pos, max(d.w, d.h) + 64.0) { drawn += 1 } else { culled += 1 }
	}
	for i in 0 ..< MAX_PROPS {
		pr := &g.props[i]
		if !pr.active { continue }
		if view_in_bounds(vb, pr.pos, 84.0) { drawn += 1 } else { culled += 1 }
	}
	for i in 0 ..< MAX_ENEMIES {
		e := &g.enemies[i]
		if !e.active { continue }
		if view_in_bounds(vb, e.pos, 120.0) { drawn += 1 } else { culled += 1 }
	}
	for i in 0 ..< MAX_GIBS {
		gb := &g.gibs[i]
		if !gb.active { continue }
		if view_in_bounds(vb, gb.pos, 48.0) { drawn += 1 } else { culled += 1 }
	}
	total_objs := drawn + culled
	cull_pct := f64(culled * 100) / f64(max(total_objs, 1))

	fmt.println("====================================================================")
	fmt.println("BROCALYPSE NOW — CROSS-PLATFORM ENGINE BENCHMARK (--benchmark)")
	fmt.println("====================================================================")
	fmt.printf("  Combat Stress (%d ticks @ 60Hz): %.2f ms total | %.4f ms/tick (%.0f sim FPS)\n",
		TICKS, sim_ms, avg_tick_ms, max_sim_fps)
	fmt.printf("  O(1) Sky Cache (10x full map)  : %.3f ms total (hits=%d)\n", sky_ms, sky_hits)
	fmt.printf("  Camera Frustum Culling         : %d culled / %d total (%.1f%% GPU draw calls saved)\n",
		culled, total_objs, cull_pct)
	fmt.printf("  Active Tile FX Bounds          : count=%d\n", g.world.active_fx_count)
	fmt.printf("  OS Save Path                   : %s\n", get_save_file_path(context.temp_allocator))
	fmt.println("====================================================================")
}

// Automated live playthrough & visual screenshot verification (--autotest-shots)
run_autotest_visual_playthrough :: proc(g: ^Game_State, ns: ^Net_Session) {
	_ = os.mkdir_all("build/autotest_shots")

	render_and_save :: proc(g: ^Game_State, ns: ^Net_Session, filename: string) {
		path := fmt.ctprintf("build/autotest_shots/%s", filename)
		for _ in 0 ..< 2 {
			rl.BeginDrawing()
			rl.ClearBackground({12, 14, 20, 255})
			if g.screen == .Story_Cutscene {
				story_cutscene_render(g)
			} else {
				if g.screen == .Intro_Preview || g.screen == .Playing || g.screen == .Paused ||
					(g.screen == .Options && g.options_return_screen == .Paused) ||
					g.screen == .Mission_Complete || g.screen == .Mission_Failed {
					render_world_and_hud(g)
				}
				if g.screen != .Playing {
					ui_update_and_draw(g, ns, false)
				}
			}
			sw_a := f32(rl.GetScreenWidth())
			sh_a := f32(rl.GetScreenHeight())
			achievement_toast_render(g, sw_a, sh_a)
			render_brightness_overlay(g, sw_a, sh_a)
			perf_overlay_render(g, sw_a, sh_a)
			rl.EndDrawing()
		}
		img := rl.LoadImageFromScreen()
		rl.ExportImage(img, path)
		rl.UnloadImage(img)
	}

	// 0a & 0b. Live 6-Bro Action Intro Preview (Mid-Assault + 2K Chrome-Fire Title Slam!)
	intro_start(g)
	for _ in 0 ..< 230 { intro_update(g, FIXED_DT) } // t ~ 3.83s: All 6 Bros storming, explosions, flip!
	render_and_save(g, ns, "autotest_00a_intro_assault.png")
	for _ in 0 ..< 220 { intro_update(g, FIXED_DT) } // t ~ 7.50s: Title Slam + Eagle + Flags + PRESS ANY KEY!
	render_and_save(g, ns, "autotest_00b_intro_title_slam.png")

	// 1. Main Menu (2K Key Art + New 2K Chrome-Fire Logo + Eagle + USA Flags + 6 Bros)
	g.screen = .Main_Menu
	render_and_save(g, ns, "autotest_01_main_menu.png")

	// 2. Solo Campaign Select (4-Act x 10-Level USA Campaign Map + Giant USA Eagle!)
	g.screen = .Solo_Select
	g.solo_act = 0
	g.solo_cursor = 4 // Highlight Act 1 Lv.5 Mini-Boss!
	set_seed_buf(g, MISSIONS[4].default_seed)
	// Temporarily preview sample stars on Lv.1-3 for visual check, then restore!
	saved_recs := [3]Save_Mission_Record{g.save.solo_records[0], g.save.solo_records[1], g.save.solo_records[2]}
	g.save.solo_records[0] = {completed = true, best_time = 78.4, most_destroyed = 310, stars = 3, best_rank = 5}
	g.save.solo_records[1] = {completed = true, best_time = 92.1, most_destroyed = 265, stars = 3, best_rank = 4}
	g.save.solo_records[2] = {completed = true, best_time = 114.6, most_destroyed = 240, stars = 2, best_rank = 2}
	render_and_save(g, ns, "autotest_02_usa_campaign.png")
	g.save.solo_records[0], g.save.solo_records[1], g.save.solo_records[2] = saved_recs[0], saved_recs[1], saved_recs[2]

	// 3. Controls & 6-Bro Roster (2K Keycaps + 144x144 Portraits!)
	g.screen = .Controls_Help
	render_and_save(g, ns, "autotest_03_controls_roster.png")

	// 4. Jungle Mission: Left edge (no steel wall!) + Live Gore Deluxe death burst + organic blood + transparent grass
	generate_mission_level(g, 0, 198501)
	g.screen = .Playing
	pl := &g.players[0]
	pl.input.move_x = -1
	for _ in 0 ..< 50 { step_gameplay(g, ns, FIXED_DT) }
	pl.input.move_x = 0
	pl.facing = 1
	// Spawn & kill enemies right in front of player to inspect live corpse burst + settled 2K gibs!
	e1 := spawn_enemy(g, .Mook, pl.pos + {90, -4})
	e2 := spawn_enemy(g, .Mook, pl.pos + {150, -4})
	e3 := spawn_enemy(g, .Mook, pl.pos + {210, -4})
	if e1 != nil { enemy_damage(g, e1, 500, 0, {120, -140}, .Standard) }
	if e2 != nil { enemy_damage(g, e2, 500, 0, {140, -150}, .Blade) }
	if e3 != nil { enemy_damage(g, e3, 500, 0, {80, -120}, .Fire) }
	for _ in 0 ..< 14 { step_gameplay(g, ns, FIXED_DT) }
	render_and_save(g, ns, "autotest_04_jungle_edge_gore.png")

	// 5. Underground Tunnel (verify NO grass inside tunnel!)
	tx: i32 = 22
	for x in tx - 4 ..= tx + 4 {
		world_set_tile(&g.world, x, 22, .Dirt)
		world_set_tile(&g.world, x, 23, .Empty)
		world_set_tile(&g.world, x, 24, .Empty)
		world_set_tile(&g.world, x, 25, .Empty)
		world_set_tile(&g.world, x, 26, .Dirt)
	}
	pl.pos = tile_to_center(tx, 25)
	g.cam.pos = pl.pos
	for _ in 0 ..< 25 { step_gameplay(g, ns, FIXED_DT) }
	render_and_save(g, ns, "autotest_05_tunnel_no_grass.png")

	// 6. Ironclad Tank Boss (Act 2 Lv.5 = index 14): Blast floor underneath -> verify Tank drops cleanly into crater!
	generate_mission_level(g, 14, 298505)
	g.screen = .Playing
	g.boss.engaged = true
	btx := i32(g.boss.pos.x / TILE_SIZE)
	for dx in i32(-3) ..= i32(3) {
		for ty in i32(22) ..< i32(25) {
			world_set_tile(&g.world, btx + dx, ty, .Empty)
		}
	}
	g.players[0].pos = g.boss.pos + {-180, -20}
	g.cam.pos = g.boss.pos + {-60, 0}
	for _ in 0 ..< 45 { step_gameplay(g, ns, FIXED_DT) }
	render_and_save(g, ns, "autotest_06_tank_crater_fall.png")

	// 7. Interactive Mission Accomplished Debriefing Screen
	generate_mission_level(g, 0, 198501)
	g.stats.elapsed_time = 94.35
	g.stats.enemies_killed = 26
	g.stats.tiles_destroyed = 515
	g.stats.bros_rescued = 4
	g.stats.total_deaths = 1
	g.screen = .Mission_Complete
	ui_victory_fast_forward(g, f32(rl.GetScreenWidth()), f32(rl.GetScreenHeight()))
	render_and_save(g, ns, "autotest_07_mission_complete.png")

	// 8. Live Gameplay: Funny Double Jump Mid-Air Flip + Animated Enemies!
	generate_mission_level(g, 0, 198501)
	g.screen = .Playing
	pl = &g.players[0]
	player_apply_bro(pl, .Rambro)
	for _ in 0 ..< 30 { step_gameplay(g, ns, FIXED_DT) }
	// Spawn showcase of animated enemies ahead: running Mook, firing Heavy, panicking Kamikaze, crouched Sniper, leaping Dog, Turret!
	ea := spawn_enemy(g, .Mook, pl.pos + {105, -2})
	eb := spawn_enemy(g, .Heavy, pl.pos + {165, -2})
	ec := spawn_enemy(g, .Kamikaze, pl.pos + {220, -2})
	ed := spawn_enemy(g, .Sniper, pl.pos + {285, -2})
	ee := spawn_enemy(g, .Dog, pl.pos + {65, -2})
	if ea != nil { ea.ai = .Alert; ea.vel.x = -115; ea.facing = -1 }
	if eb != nil { eb.ai = .Alert; eb.fire_anim_t = 0.4; eb.facing = -1 }
	if ec != nil { ec.ai = .Fire_Panic; ec.on_fire_timer = 3.0; ec.facing = -1 }
	if ed != nil { ed.ai = .Alert; ed.sniper_charge = 0.7; ed.facing = -1 }
	if ee != nil { ee.ai = .Alert; ee.vel.x = -210; ee.facing = -1 }
	// Trigger first jump -> mid-air funny double jump!
	pl.input.move_x = 1
	pl.input.jump_pressed = true
	pl.input.jump_held = true
	step_gameplay(g, ns, FIXED_DT)
	for _ in 0 ..< 14 { step_gameplay(g, ns, FIXED_DT) }
	pl.input.jump_pressed = true
	step_gameplay(g, ns, FIXED_DT)
	for _ in 0 ..< 6 { step_gameplay(g, ns, FIXED_DT) }
	render_and_save(g, ns, "autotest_08_funny_double_jump.png")

	// 9-11. Milestone 2.5 World Dressing Showcases: Checkpoint Camp, Command HQ Interior & Bamboo Village!
	generate_mission_level(g, 0, 198501)
	g.screen = .Playing
	pl = &g.players[0]
	player_apply_bro(pl, .Rambro)
	pl.input = {}
	// Shot 9: Opening Checkpoint Booth + Military Tent + Pillbox + Barbed Wire + Spotlight!
	pl.pos = {20.0 * TILE_SIZE, 20.0 * TILE_SIZE}
	g.cam.pos = pl.pos + {65, -26}
	for _ in 0 ..< 25 { step_gameplay(g, ns, FIXED_DT) }
	g.cam.pos = {22.5 * TILE_SIZE, 19.0 * TILE_SIZE}
	render_and_save(g, ns, "autotest_09_checkpoint_camp.png")

	// Shot 10: Command HQ Bunker with Vietnam Map Interior, Radio Desk, Weapon Rack & Rooftop Dish!
	pl.pos = {39.0 * TILE_SIZE, 18.0 * TILE_SIZE}
	for _ in 0 ..< 20 { step_gameplay(g, ns, FIXED_DT) }
	g.cam.pos = {40.0 * TILE_SIZE, 18.5 * TILE_SIZE}
	render_and_save(g, ns, "autotest_10_command_hq_interior.png")

	// Shot 11: Vietnamese Bamboo Stilt-Hut Village with Campfire, Hanging Vines & Panicking Chickens/Pigs!
	pl.pos = {56.0 * TILE_SIZE, 18.0 * TILE_SIZE}
	critters_panic_in_radius(g, pl.pos, 600.0)
	for _ in 0 ..< 22 { step_gameplay(g, ns, FIXED_DT) }
	g.cam.pos = {57.0 * TILE_SIZE, 18.5 * TILE_SIZE}
	render_and_save(g, ns, "autotest_11_bamboo_village_critters.png")

	// Shot 12: Act 1 Lv.5 Mini-Boss — IRON BOAR JUNGLE GUNTRUCK!
	generate_mission_level(g, 4, MISSIONS[4].default_seed)
	g.screen = .Playing
	pl = &g.players[0]
	player_apply_bro(pl, .Commando)
	g.boss.engaged = true
	pl.pos = {g.boss.pos.x - 195, g.boss.pos.y - 6}
	pl.facing = 1
	for _ in 0 ..< 38 { step_gameplay(g, ns, FIXED_DT) }
	g.cam.pos = {g.boss.pos.x - 85, g.boss.pos.y - 36}
	render_and_save(g, ns, "autotest_12_act1_lv5_guntruck_boss.png")

	// Shot 13: Act 1 Lv.10 Final Boss — VIPER HUEY WAR-CHOPPER!
	generate_mission_level(g, 9, MISSIONS[9].default_seed)
	g.screen = .Playing
	pl = &g.players[0]
	player_apply_bro(pl, .Rambro)
	g.boss.engaged = true
	pl.pos = {g.boss.pos.x - 150, 21.0 * TILE_SIZE}
	pl.facing = 1
	for _ in 0 ..< 42 { step_gameplay(g, ns, FIXED_DT) }
	g.cam.pos = {g.boss.pos.x - 55, g.boss.pos.y + 45}
	render_and_save(g, ns, "autotest_13_act1_lv10_viper_chopper.png")

	// Shot 14: Act 1 Lv.7 — NIGHT SEARCHLIGHT AMBUSH!
	generate_mission_level(g, 6, MISSIONS[6].default_seed)
	g.screen = .Playing
	pl = &g.players[0]
	player_apply_bro(pl, .Snibro)
	pl.pos = {22.0 * TILE_SIZE, 19.0 * TILE_SIZE}
	for _ in 0 ..< 25 { step_gameplay(g, ns, FIXED_DT) }
	g.cam.pos = {25.0 * TILE_SIZE, 18.5 * TILE_SIZE}
	render_and_save(g, ns, "autotest_14_act1_lv7_night_ambush.png")

	// Shot 15: Act 2 Lv.10 — IRON PEAK (Snowy Alpine Base + GLACIER DRILL-MECH AVALANCHE!)
	generate_mission_level(g, 19, MISSIONS[19].default_seed)
	g.screen = .Playing
	pl = &g.players[0]
	player_apply_bro(pl, .Rambro)
	g.boss.engaged = true
	pl.pos = {g.boss.pos.x - 210, 21.0 * TILE_SIZE}
	pl.facing = 1
	for _ in 0 ..< 38 { step_gameplay(g, ns, FIXED_DT) }
	g.cam.pos = {g.boss.pos.x - 95, g.boss.pos.y - 36}
	render_and_save(g, ns, "autotest_15_act2_iron_peak_avalanche.png")

	// Shot 16: Act 3 Lv.5 — MIDNIGHT REFINERY (Oil Rig & Port + FLAME-BARGE DESTROYER!)
	generate_mission_level(g, 24, MISSIONS[24].default_seed)
	g.screen = .Playing
	pl = &g.players[0]
	player_apply_bro(pl, .Ash)
	g.boss.engaged = true
	pl.pos = {g.boss.pos.x - 215, 21.0 * TILE_SIZE}
	pl.facing = 1
	for _ in 0 ..< 38 { step_gameplay(g, ns, FIXED_DT) }
	g.cam.pos = {g.boss.pos.x - 95, g.boss.pos.y - 36}
	render_and_save(g, ns, "autotest_16_act3_refinery_flame_barge.png")

	// Shot 17: Act 3 Lv.10 — MIDNIGHT REFINERY + APOCALYPSE GUNSHIP MK-II!
	generate_mission_level(g, 29, MISSIONS[29].default_seed)
	g.screen = .Playing
	pl = &g.players[0]
	player_apply_bro(pl, .Commando)
	g.boss.engaged = true
	pl.pos = {g.boss.pos.x - 160, 21.0 * TILE_SIZE}
	pl.facing = 1
	for _ in 0 ..< 38 { step_gameplay(g, ns, FIXED_DT) }
	g.cam.pos = {g.boss.pos.x - 60, g.boss.pos.y + 42}
	render_and_save(g, ns, "autotest_17_act3_apocalypse_gunship.png")

	// Shot 18: Act 4 Lv.5 — GENERAL'S CITADEL + SIEGE RAIL-CANNON GOLIATH!
	generate_mission_level(g, 34, MISSIONS[34].default_seed)
	g.screen = .Playing
	pl = &g.players[0]
	player_apply_bro(pl, .Brode)
	g.boss.engaged = true
	g.boss.laser_charge = 0.65
	pl.pos = {g.boss.pos.x - 220, 21.0 * TILE_SIZE}
	pl.facing = 1
	for _ in 0 ..< 28 { step_gameplay(g, ns, FIXED_DT) }
	g.cam.pos = {g.boss.pos.x - 95, g.boss.pos.y - 36}
	render_and_save(g, ns, "autotest_18_act4_citadel_goliath.png")

	// Shot 19: Act 4 Lv.10 — GENERAL'S CITADEL + OMEGA-MECH DREADNOUGHT!
	generate_mission_level(g, 39, MISSIONS[39].default_seed)
	g.screen = .Playing
	pl = &g.players[0]
	player_apply_bro(pl, .Rambro)
	g.boss.engaged = true
	pl.pos = {g.boss.pos.x - 215, 21.0 * TILE_SIZE}
	pl.facing = 1
	for _ in 0 ..< 38 { step_gameplay(g, ns, FIXED_DT) }
	g.cam.pos = {g.boss.pos.x - 85, g.boss.pos.y - 36}
	render_and_save(g, ns, "autotest_19_act4_omega_mech.png")

	// Shots 20-22: All 6 New Themed 2K Enemies in Live Action for Acts 2, 3, and 4!
	act_enemy_shots := [3]struct{mission: i32, bro: Bro_Kind, path: string}{
		{10, .Rambro,   "autotest_20_act2_enemies_combat.png"},
		{20, .Ash,      "autotest_21_act3_enemies_combat.png"},
		{30, .Commando, "autotest_22_act4_enemies_combat.png"},
	}
	for as in act_enemy_shots {
		generate_mission_level(g, as.mission, MISSIONS[as.mission].default_seed)
		g.screen = .Playing
		g.enemies = {}
		pl = &g.players[0]
		player_apply_bro(pl, as.bro)
		pl.pos = {15.0 * TILE_SIZE, 20.0 * TILE_SIZE}
		pl.facing = 1
		// Spawn all 6 unique biome enemies in a clean tactical lineup facing the Bro!
		all_kinds := [6]Enemy_Kind{.Mook, .Heavy, .Kamikaze, .Sniper, .Dog, .Turret}
		for ek, ki in all_kinds {
			ey := (19.0 if (ek == .Dog && g.world.biome == .Refinery) else 20.5) * TILE_SIZE
			ee := spawn_enemy(g, ek, {f32(20 + ki * 2) * TILE_SIZE, ey})
			if ee != nil { ee.ai = .Alert; ee.facing = -1 }
		}
		for _ in 0 ..< 22 { step_gameplay(g, ns, FIXED_DT) }
		g.cam.pos = {22.0 * TILE_SIZE, 19.5 * TILE_SIZE}
		render_and_save(g, ns, as.path)
	}

	// Shots 23-25: 2K Hi-Bit Story Comic Cutscenes (Major Comic + Tactical Mini-Cut + Grand Epilogue!)
	story_cutscene_start(g, 0, .Solo_Select)
	for _ in 0 ..< 95 { story_cutscene_update(g, ns, FIXED_DT, false) }
	render_and_save(g, ns, "autotest_23_story_comic_act1.png")

	story_cutscene_start(g, 12, .Solo_Select)
	for _ in 0 ..< 160 { story_cutscene_update(g, ns, FIXED_DT, false) }
	render_and_save(g, ns, "autotest_24_story_minicut_act2.png")

	story_cutscene_start(g, 40, .Solo_Select)
	for _ in 0 ..< 420 { story_cutscene_update(g, ns, FIXED_DT, false) }
	render_and_save(g, ns, "autotest_25_story_epilogue.png")

	// Shots 26-32: AAA 4-Tab Graphics Options ("Full Kit"), Live Engine Preview, 15s Display Modal, Codex & Perf Telemetry!
	saved_ach_mask := g.save.achievements_mask
	saved_gfx := g.save.graphics
	g.save.achievements_mask = 0x0001_57DF // Preview sample unlocked medals for QA visual check!
	g.options_preview_t = 1.65
	g.perf_smooth_fps = 120.0
	g.perf_frame_ms = 8.3

	g.screen = .Options
	g.options_return_screen = .Main_Menu
	g.options_tab = 0 // DISPLAY tab with pending * change & APPLY button!
	g.options_cursor = 2
	g.options_scroll = 0
	graphics_sync_pending_from_saved(g)
	g.display_pending.resolution = .Res_2560x1440
	g.display_pending.dirty = true
	render_and_save(g, ns, "autotest_26_options_display.png")

	g.display_pending.dirty = false
	g.options_tab = 1 // GRAPHICS tab with Live 2K Preview + Ultra 2K!
	g.options_cursor = 0
	g.options_scroll = 0
	render_and_save(g, ns, "autotest_26b_options_graphics.png")

	g.options_tab = 2 // AUDIO tab (3 independent sliders + Monster Announcer Roar test)
	g.options_cursor = 2
	g.options_scroll = 0
	render_and_save(g, ns, "autotest_26e_options_audio.png")

	g.options_tab = 3 // GAMEPLAY & HUD tab (Steam Accessibility + Camera FOV + HUD Scale)
	g.options_cursor = 1
	g.options_scroll = 0
	render_and_save(g, ns, "autotest_26c_options_gameplay.png")

	// 15-Second Display Confirmation Modal preview!
	g.options_tab = 0
	g.display_pending.confirm_open = true
	g.display_pending.confirm_timer = 12.4
	render_and_save(g, ns, "autotest_26d_options_confirm_modal.png")
	g.display_pending.confirm_open = false

	g.screen = .Codex
	g.codex_tab = 0
	g.codex_cursor = 0
	g.codex_bro_anim_mode = 5
	render_and_save(g, ns, "autotest_27_codex_bros.png")

	g.codex_tab = 1
	g.codex_subtab = 4 // Bosses showcase!
	g.codex_cursor = 7 // Omega-Mech Dreadnought
	render_and_save(g, ns, "autotest_28_codex_bosses.png")

	g.codex_tab = 2
	g.codex_subtab = 0 // Major 2K Comics Archive
	g.codex_cursor = 12 // Grand Epilogue comic preview
	render_and_save(g, ns, "autotest_29_codex_story_archive.png")

	g.codex_tab = 3 // 20 Arcade Achievements
	render_and_save(g, ns, "autotest_30_codex_achievements.png")

	// Live HUD + Boss Bar + Golden Achievement Unlocked Toast Popup!
	generate_mission_level(g, 4, MISSIONS[4].default_seed)
	g.screen = .Playing
	g.boss.engaged = true
	g.ach_toast = Achievement_Toast_State{active = true, current_id = .Iron_Boar, timer = 2.4}
	g.players[0].pos = {g.boss.pos.x - 195, g.boss.pos.y - 6}
	g.cam.pos = {g.boss.pos.x - 85, g.boss.pos.y - 36}
	render_and_save(g, ns, "autotest_31_achievement_toast_hud.png")

	// Shot 32: Live Full Performance Telemetry Overlay + Enemy Health Bars + Arcade Cabinet CRT!
	g.ach_toast = {}
	g.save.graphics.perf_overlay = .Full_Telemetry
	g.save.graphics.crt_mode = .Arcade_Cabinet
	g.save.graphics.enemy_hp_bars = .Always
	render_and_save(g, ns, "autotest_32_perf_telemetry_and_crt.png")

	g.save.graphics = saved_gfx
	g.save.achievements_mask = saved_ach_mask
	_ = fmt.tprintf("done")
}
