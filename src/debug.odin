package main

import "core:fmt"
import rl "vendor:raylib"

// ============================================================================
// Developer Debug Overlay & Hotkeys (F1 - F5)
// ============================================================================

debug_handle_hotkeys :: proc(g: ^Game_State, ns: ^Net_Session) {
	if g.screen != .Playing { return }

	// F6: Cycle Retro 80s CRT Mode (OFF -> SCANLINES -> ARCADE CABINET -> OFF)
	if rl.IsKeyPressed(.F6) {
		g.save.graphics.crt_mode = Crt_Mode((i32(g.save.graphics.crt_mode) + 1) % 3)
		g.save.crt_scanlines = (g.save.graphics.crt_mode != .Off)
		g.debug.crt_scanlines = g.save.crt_scanlines
		save_write(g)
		msg := "CRT OVERLAY: OFF"
		if g.save.graphics.crt_mode == .Scanlines      { msg = "CRT OVERLAY: SCANLINES" }
		if g.save.graphics.crt_mode == .Arcade_Cabinet { msg = "CRT OVERLAY: ARCADE CABINET" }
		set_banner(g, msg, {130, 235, 255, 255}, 1.2)
	}

	// F1-F5 Developer Cheats & Telemetry are strictly gated to ODIN_DEBUG builds or --dev flag!
	if !g.debug.dev_mode { return }

	// F1: Toggle Debug Overlay (Hitboxes, FPS, Net Telemetry)
	if rl.IsKeyPressed(.F1) {
		g.debug.show_overlay = !g.debug.show_overlay
	}

	// F2: Swap local player to next Bro on the fly!
	if rl.IsKeyPressed(.F2) {
		pl := &g.players[g.local_slot]
		if pl.active && pl.alive {
			next_bro := Bro_Kind((int(pl.bro) + 1) % int(BRO_COUNT))
			player_apply_bro(pl, next_bro)
			spec := BRO_SPECS[next_bro]
			spawn_float_text(g, pl.pos + {0, -34}, spec.name, {255, 230, 80, 255}, 1.2)
			set_banner(g, spec.name, {255, 220, 75, 255}, 1.2)
			audio_play_bro_rescue(next_bro, false)
		}
	}

	// F3: Toggle God Mode
	if rl.IsKeyPressed(.F3) {
		g.debug.god_mode = !g.debug.god_mode
		set_banner(g, "GOD MODE: ON" if g.debug.god_mode else "GOD MODE: OFF", {110, 255, 160, 255}, 1.3)
	}

	// F4: Warp straight to Boss Arena / Evacuation Zone!
	if rl.IsKeyPressed(.F4) {
		pl := &g.players[g.local_slot]
		if pl.active && pl.alive {
			if g.chopper.active {
				pl.pos = {g.world.evac_x - 80, g.world.evac_y - 40}
			} else {
				pl.pos = {g.world.boss_arena_x + 96, 18 * TILE_SIZE}
			}
			pl.vel = {0, 0}
			set_banner(g, "WARPED TO ARENA!", {120, 225, 255, 255}, 1.2)
		}
	}

	// F5: Regenerate current mission with a brand-new random seed!
	if rl.IsKeyPressed(.F5) && ns.role != .Client {
		new_seed := rng_next(&g.rng_state) % 9999999 + 1000
		if ns.role == .Host {
			net_host_start_mission(g, ns, g.mission_idx, new_seed)
		} else {
			generate_mission_level(g, g.mission_idx, new_seed)
		}
	}
}

render_debug_world :: proc(g: ^Game_State) {
	// Player hitboxes
	for slot in 0 ..< MAX_PLAYERS {
		pl := &g.players[slot]
		if !pl.active || !pl.alive { continue }
		rl.DrawRectangleLines(i32(pl.pos.x - pl.w * 0.5), i32(pl.pos.y - pl.h * 0.5), i32(pl.w), i32(pl.h), rl.LIME)
	}
	// Enemy hitboxes
	for i in 0 ..< MAX_ENEMIES {
		e := &g.enemies[i]
		if !e.active { continue }
		rl.DrawRectangleLines(i32(e.pos.x - e.w * 0.5), i32(e.pos.y - e.h * 0.5), i32(e.w), i32(e.h), rl.RED)
	}
	// Boss & module hitboxes
	if g.boss.active && !g.boss.defeated {
		b := &g.boss
		rl.DrawRectangleLines(i32(b.pos.x - b.w * 0.5), i32(b.pos.y - b.h * 0.5), i32(b.w), i32(b.h), rl.MAGENTA)
		for pi in 0 ..< b.part_count {
			pt := &b.parts[pi]
			if !pt.alive { continue }
			pp := b.pos + pt.offset
			rl.DrawRectangleLines(i32(pp.x - pt.w * 0.5), i32(pp.y - pt.h * 0.5), i32(pt.w), i32(pt.h), rl.YELLOW)
		}
	}
}

render_debug_hud :: proc(g: ^Game_State, sw, sh: f32) {
	lp := &g.players[g.local_slot]
	rl.DrawRectangle(14, 114, 340, 124, {8, 12, 18, 210})
	rl.DrawRectangleLinesEx({14, 114, 340, 124}, 1.5, {100, 255, 160, 255})
	ui_draw_text(fmt.ctprintf("DEBUG [F1]  FPS: %d  GOD[F3]: %v", rl.GetFPS(), g.debug.god_mode), 22, 122, 14, {100, 255, 160, 255}, .UI)
	ui_draw_text(fmt.ctprintf("POS: (%.1f, %.1f)  VEL: (%.0f, %.0f)", lp.pos.x, lp.pos.y, lp.vel.x, lp.vel.y), 22, 144, 13, rl.WHITE, .UI)
	ui_draw_text(fmt.ctprintf("GROUND:%v  WALL:%d  LADDER:%v", lp.on_ground, lp.on_wall, lp.on_ladder), 22, 164, 13, rl.WHITE, .UI)
	ui_draw_text(fmt.ctprintf("SEED: %d  TICK: %d  SLOWMO: %.2f", g.current_seed, g.sim_tick, g.time_scale), 22, 184, 13, {255, 225, 95, 255}, .UI)
	ui_draw_text("[F2] Swap Bro  [F4] Warp Boss  [F5] New Seed  [F6] CRT", 22, 208, 12, {180, 215, 245, 255}, .UI)
	_ = sw
	_ = sh
}
