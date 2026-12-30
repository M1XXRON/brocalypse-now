package main

import "core:encoding/json"
import "core:os"
import "core:path/filepath"

SAVE_FILE_PATH :: "brocalypse_save.json"

get_save_file_path :: proc(allocator := context.temp_allocator) -> string {
	when ODIN_OS == .Darwin {
		home := os.get_env("HOME", allocator)
		if len(home) > 0 {
			dir, _ := filepath.join({home, "Library", "Application Support", "BrocalypseNow"}, allocator)
			_ = os.mkdir_all(dir)
			full, _ := filepath.join({dir, SAVE_FILE_PATH}, allocator)
			return full
		}
	} else when ODIN_OS == .Windows {
		appdata := os.get_env("APPDATA", allocator)
		if len(appdata) == 0 {
			appdata = os.get_env("LOCALAPPDATA", allocator)
		}
		if len(appdata) > 0 {
			dir, _ := filepath.join({appdata, "BrocalypseNow"}, allocator)
			_ = os.mkdir_all(dir)
			full, _ := filepath.join({dir, SAVE_FILE_PATH}, allocator)
			return full
		}
	} else when ODIN_OS == .Linux {
		xdg := os.get_env("XDG_DATA_HOME", allocator)
		if len(xdg) > 0 {
			dir, _ := filepath.join({xdg, "BrocalypseNow"}, allocator)
			_ = os.mkdir_all(dir)
			full, _ := filepath.join({dir, SAVE_FILE_PATH}, allocator)
			return full
		}
		home := os.get_env("HOME", allocator)
		if len(home) > 0 {
			dir, _ := filepath.join({home, ".local", "share", "BrocalypseNow"}, allocator)
			_ = os.mkdir_all(dir)
			full, _ := filepath.join({dir, SAVE_FILE_PATH}, allocator)
			return full
		}
	}
	return SAVE_FILE_PATH
}

// Legacy 4-mission save schema for seamless backward-compatible migration!
@(private="file")
Legacy_Save_Record :: struct {
	completed:      bool,
	best_time:      f32,
	most_destroyed: i32,
	best_seed:      u64,
}

@(private="file")
Legacy_Save_Data :: struct {
	solo_records:     [4]Legacy_Save_Record,
	coop_records:     [3]Legacy_Save_Record,
	total_kills:      i32,
	total_ff_kills:   i32,
	total_explosions: i32,
	sfx_volume:       f32,
	music_volume:     f32,
}

save_load :: proc(g: ^Game_State) {
	def_gfx := graphics_detect_defaults()
	g.save = Save_Data{
		sfx_volume           = 0.72,
		music_volume         = 0.32,
		vo_volume            = 0.90,
		difficulty           = .Classic_Bro,
		shake_level          = .Full,
		gore_level           = .Maximum,
		crt_scanlines        = false,
		mute_in_background   = true,
		bg_mute_initialized  = true,
		settings_initialized = true,
		graphics_initialized = true,
		graphics             = def_gfx,
	}
	save_path := get_save_file_path(context.temp_allocator)
	data, err := os.read_entire_file(save_path, context.allocator)
	if err != nil && save_path != SAVE_FILE_PATH {
		data, err = os.read_entire_file(SAVE_FILE_PATH, context.allocator)
	}
	if err != nil { return }
	defer delete(data)

	parsed: Save_Data
	if err := json.unmarshal(data, &parsed); err == nil {
		if !parsed.settings_initialized {
			if parsed.sfx_volume <= 0   { parsed.sfx_volume = 0.72 }
			if parsed.music_volume <= 0 { parsed.music_volume = 0.32 }
			parsed.vo_volume = 0.90
			parsed.difficulty = .Classic_Bro
			parsed.shake_level = .Full
			parsed.gore_level = .Maximum
			parsed.settings_initialized = true
		} else {
			parsed.sfx_volume   = clamp(parsed.sfx_volume, 0.0, 1.0)
			parsed.music_volume = clamp(parsed.music_volume, 0.0, 1.0)
			parsed.vo_volume    = clamp(parsed.vo_volume, 0.0, 1.0)
		}
		if !parsed.graphics_initialized {
			parsed.graphics = def_gfx
			if parsed.crt_scanlines {
				parsed.graphics.crt_mode = .Scanlines
			}
			parsed.graphics_initialized = true
		} else {
			graphics_sanitize(&parsed.graphics)
		}
		if !parsed.bg_mute_initialized {
			parsed.mute_in_background = true
			parsed.bg_mute_initialized = true
		}
		parsed.crt_scanlines = (parsed.graphics.crt_mode != .Off)
		g.save = parsed
		g.debug.crt_scanlines = (g.save.graphics.crt_mode != .Off)
		return
	}

	// Fallback: migrate legacy 4-mission save into 40-mission campaign!
	legacy: Legacy_Save_Data
	if err := json.unmarshal(data, &legacy); err == nil {
		for i in 0 ..< 4 {
			lr := legacy.solo_records[i]
			if lr.completed {
				g.save.solo_records[i * LEVELS_PER_ACT] = Save_Mission_Record{
					completed      = true,
					best_time      = lr.best_time,
					most_destroyed = lr.most_destroyed,
					best_seed      = lr.best_seed,
					stars          = 2,
					best_rank      = 3,
				}
			}
		}
		for i in 0 ..< 3 {
			lr := legacy.coop_records[i]
			g.save.coop_records[i] = Save_Mission_Record{
				completed      = lr.completed,
				best_time      = lr.best_time,
				most_destroyed = lr.most_destroyed,
				best_seed      = lr.best_seed,
				stars          = 2 if lr.completed else 0,
				best_rank      = 3 if lr.completed else 0,
			}
		}
		g.save.total_kills = legacy.total_kills
		g.save.total_ff_kills = legacy.total_ff_kills
		g.save.total_explosions = legacy.total_explosions
		if legacy.sfx_volume > 0 { g.save.sfx_volume = legacy.sfx_volume }
		if legacy.music_volume > 0 { g.save.music_volume = legacy.music_volume }
	}
}

save_write :: proc(g: ^Game_State) {
	data, err := json.marshal(g.save, {pretty = true})
	if err != nil { return }
	defer delete(data)
	_ = os.write_entire_file(get_save_file_path(context.temp_allocator), data)
}

compute_mission_stars_and_rank :: proc(g: ^Game_State) -> (stars: u8, rank_id: u8) {
	def := MISSIONS[clamp(g.mission_idx, 0, TOTAL_MISSIONS - 1)]
	par := def.par_time if def.par_time > 10 else 110.0
	t := g.stats.elapsed_time
	time_bonus := max(i32(0), i32((par * 1.4 - t) * 18.0))
	score := g.stats.enemies_killed * 120 + g.stats.tiles_destroyed * 4 + g.stats.bros_rescued * 350 + time_bonus - g.stats.total_deaths * 250
	if g.save.difficulty == .Hardcore {
		score = i32(f32(score) * 1.30)
	}
	if score < 100 { score = 100 }

	if score >= 5200 && g.stats.total_deaths == 0 {
		return 3, 5 // S+
	} else if score >= 4200 {
		return 3, 4 // S
	} else if score >= 3000 {
		return 3, 3 // A
	} else if score >= 1900 {
		return 2, 2 // B
	}
	return 1, 1 // C
}

record_mission_victory :: proc(g: ^Game_State) {
	g.stats.elapsed_time = g.mission_timer
	stars, rank_id := compute_mission_stars_and_rank(g)

	if g.mission_idx >= 0 && g.mission_idx < SOLO_LEVEL_COUNT {
		rec := &g.save.solo_records[g.mission_idx]
		if !rec.completed || g.mission_timer < rec.best_time {
			rec.best_time = g.mission_timer
			rec.best_seed = g.current_seed
		}
		if g.stats.tiles_destroyed > rec.most_destroyed {
			rec.most_destroyed = g.stats.tiles_destroyed
		}
		if stars > rec.stars { rec.stars = stars }
		if rank_id > rec.best_rank { rec.best_rank = rank_id }
		rec.completed = true
	} else if g.mission_idx >= COOP_MISSION_OFFSET && g.mission_idx < TOTAL_MISSIONS {
		rec := &g.save.coop_records[g.mission_idx - COOP_MISSION_OFFSET]
		if !rec.completed || g.mission_timer < rec.best_time {
			rec.best_time = g.mission_timer
			rec.best_seed = g.current_seed
		}
		if g.stats.tiles_destroyed > rec.most_destroyed {
			rec.most_destroyed = g.stats.tiles_destroyed
		}
		if stars > rec.stars { rec.stars = stars }
		if rank_id > rec.best_rank { rec.best_rank = rank_id }
		rec.completed = true
	}

	// Evaluate end-of-mission achievements!
	if g.stats.total_deaths == 0 {
		achievement_unlock(g, .Flawless_Victory, false)
	}
	if rank_id >= 5 {
		achievement_unlock(g, .Rank_S_Plus, false)
	}
	if g.save.difficulty == .Hardcore {
		achievement_unlock(g, .Hardcore_Hero, false)
	}
	save_write(g)
}
