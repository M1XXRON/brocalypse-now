package main

import "core:fmt"
import "core:math"
import rl "vendor:raylib"
import netcode "net"

// ============================================================================
// BROCALYPSE NOW — 20 Arcade Achievements & Live 80s Golden Toast Popup System
// Bitmask persisted in Save_Data.achievements_mask (backward-compatible JSON).
// ============================================================================

Achievement_Id :: enum u8 {
	First_Blood       = 0,
	Demolition_Man    = 1,
	Bro_Savior        = 2,
	Cryo_Shattered    = 3,
	Drone_Swatter     = 4,
	Iron_Boar         = 5,
	Viper_Down        = 6,
	Tank_Buster       = 7,
	Avalanche_Melted  = 8,
	Barge_Sunk        = 9,
	Sky_Reaper        = 10,
	Goliath_Felled    = 11,
	Omega_Slayer      = 12,
	Cool_Guys         = 13,
	Katana_Master     = 14,
	Flawless_Victory  = 15,
	Rank_S_Plus       = 16,
	Hardcore_Hero     = 17,
	Friendly_Fire_MVP = 18,
	Centurion         = 19,
}

ACHIEVEMENT_COUNT :: len(Achievement_Id)

Achievement_Spec :: struct {
	steam_api_name: cstring,
	title:          string,
	desc:           string,
	category:       string,
	accent:         rl.Color,
}

ACHIEVEMENT_SPECS := [Achievement_Id]Achievement_Spec{
	.First_Blood       = {"ACH_FIRST_BLOOD",       "FIRST BLOOD",          "Eliminate your first enemy soldier in combat.",            "COMBAT",   {255, 118, 86, 255}},
	.Demolition_Man    = {"ACH_TOTAL_DEMOLITION",  "TOTAL DEMOLITION",     "Destroy 500+ terrain tiles across your career.",           "MAYHEM",   {255, 178, 62, 255}},
	.Bro_Savior        = {"ACH_LIBERATION_SQUAD",  "LIBERATION SQUAD",     "Rescue 5 Bros from enemy POW cages.",                      "CAMPAIGN", {105, 255, 152, 255}},
	.Cryo_Shattered    = {"ACH_CRYO_SHATTERED",    "CRYO SHATTERED",       "Defeat an Act 2 Cryo unit or survive a cryo freeze.",      "ACT II",   {118, 224, 255, 255}},
	.Drone_Swatter     = {"ACH_DRONE_SWATTER",     "DRONE SWATTER",        "Blast an Act 3 Flying Sawblade Drone out of the sky.",     "ACT III",  {255, 165, 68, 255}},
	.Iron_Boar         = {"ACH_IRON_BOAR",         "IRON BOAR SCRAPPED",   "Destroy the Act 1 Iron Boar Armored Guntruck.",            "BOSS",     {255, 212, 72, 255}},
	.Viper_Down        = {"ACH_VIPER_DOWN",        "CHOPPER DOWN",         "Shoot down the Act 1 Viper Huey War-Chopper.",             "BOSS",     {255, 212, 72, 255}},
	.Tank_Buster       = {"ACH_IRONCLAD_CRUSHED",  "IRONCLAD CRUSHED",     "Obliterate the Act 2 Ironclad Tank MK-IV.",                "BOSS",     {128, 225, 255, 255}},
	.Avalanche_Melted  = {"ACH_AVALANCHE_MELTED",  "AVALANCHE MELTED",     "Shatter Glacier Drill-Mech Avalanche in Act 2.",           "BOSS",     {128, 225, 255, 255}},
	.Barge_Sunk        = {"ACH_FLAME_BARGE_SUNK",  "FLAME-BARGE SUNK",     "Sink the Act 3 Flame-Barge Destroyer.",                    "BOSS",     {255, 148, 62, 255}},
	.Sky_Reaper        = {"ACH_SKY_REAPER",        "SKY REAPER",           "Bring down the Apocalypse Gunship MK-II.",                 "BOSS",     {255, 148, 62, 255}},
	.Goliath_Felled    = {"ACH_GOLIATH_FELLED",    "GOLIATH FELLED",       "Silence Siege Rail-Cannon Goliath in Act 4.",              "BOSS",     {255, 86, 86, 255}},
	.Omega_Slayer      = {"ACH_OMEGA_SLAYER",      "OMEGA SLAYER",         "Defeat Omega-Mech Dreadnought & General Ironclaw!",        "FINALE",   {255, 232, 72, 255}},
	.Cool_Guys         = {"ACH_COOL_GUYS",         "COOL GUYS DON'T LOOK", "Trigger 25+ massive explosions across your career.",       "MAYHEM",   {255, 140, 48, 255}},
	.Katana_Master     = {"ACH_DEFLECT_MASTER",    "DEFLECT MASTER",       "Deflect an enemy projectile with The Brode's Katana.",     "SKILL",    {145, 232, 255, 255}},
	.Flawless_Victory  = {"ACH_UNTOUCHABLE_BRO",   "UNTOUCHABLE BRO",      "Complete any mission without losing a single Bro.",        "SKILL",    {115, 255, 165, 255}},
	.Rank_S_Plus       = {"ACH_RANK_S_PLUS",       "S+ FREEDOM LEGEND",    "Earn the legendary S+ Rank on any mission.",               "MASTERY",  {255, 234, 72, 255}},
	.Hardcore_Hero     = {"ACH_HARDCORE_HERO",     "HARDCORE HERO",        "Complete any mission on HARDCORE difficulty.",             "MASTERY",  {255, 72, 72, 255}},
	.Friendly_Fire_MVP = {"ACH_FRIENDLY_FIRE_MVP", "FRIENDLY FIRE MVP",    "Accidentally blast a fellow Bro in friendly fire.",        "CO-OP",    {255, 96, 128, 255}},
	.Centurion         = {"ACH_ONE_MAN_ARMY",      "ONE-MAN ARMY",         "Rack up 100 career enemy eliminations.",                   "COMBAT",   {255, 222, 82, 255}},
}

@(private="file")
g_steam_ach_ctx: ^netcode.Steam_Context

achievements_bind_steam :: proc(ctx: ^netcode.Steam_Context) {
	g_steam_ach_ctx = ctx
}

achievements_sync_to_steam :: proc(g: ^Game_State) {
	if g_steam_ach_ctx == nil || !netcode.steam_is_ready(g_steam_ach_ctx) { return }
	for id in Achievement_Id {
		if achievement_is_unlocked(g, id) {
			_ = netcode.steam_unlock_achievement(g_steam_ach_ctx, ACHIEVEMENT_SPECS[id].steam_api_name)
		}
	}
}

ACH_TOAST_QUEUE_MAX :: 6
ACH_TOAST_DURATION  :: f32(3.8)

Achievement_Toast_State :: struct {
	active:      bool,
	current_id:  Achievement_Id,
	timer:       f32,
	queue:       [ACH_TOAST_QUEUE_MAX]Achievement_Id,
	queue_count: i32,
}

achievement_is_unlocked :: proc(g: ^Game_State, id: Achievement_Id) -> bool {
	bit := u32(1) << u32(id)
	return (g.save.achievements_mask & bit) != 0
}

achievement_unlocked_count :: proc(g: ^Game_State) -> i32 {
	cnt: i32 = 0
	for id in Achievement_Id {
		if achievement_is_unlocked(g, id) { cnt += 1 }
	}
	return cnt
}

achievement_unlock :: proc(g: ^Game_State, id: Achievement_Id, play_vo: bool = true) -> bool {
	if achievement_is_unlocked(g, id) { return false }
	g.save.achievements_mask |= (u32(1) << u32(id))

	// Mirror unlocked achievement straight into Steamworks ISteamUserStats (if active)!
	if g_steam_ach_ctx != nil && netcode.steam_is_ready(g_steam_ach_ctx) {
		_ = netcode.steam_unlock_achievement(g_steam_ach_ctx, ACHIEVEMENT_SPECS[id].steam_api_name)
	}

	// Enqueue 80s golden toast popup
	ts := &g.ach_toast
	if !ts.active {
		ts.active = true
		ts.current_id = id
		ts.timer = ACH_TOAST_DURATION
	} else if ts.queue_count < ACH_TOAST_QUEUE_MAX {
		ts.queue[ts.queue_count] = id
		ts.queue_count += 1
	}

	if play_vo {
		audio_play(.Checkpoint, 1.18, 0.92)
		audio_play_vo(.Ann_Achievement, .Announcer)
	}
	return true
}

achievement_check_boss_kill :: proc(g: ^Game_State, kind: Boss_Kind) {
	switch kind {
	case .Jungle_Guntruck:    achievement_unlock(g, .Iron_Boar)
	case .Viper_Chopper:      achievement_unlock(g, .Viper_Down)
	case .Ironclad_Tank:      achievement_unlock(g, .Tank_Buster)
	case .Avalanche_Mech:     achievement_unlock(g, .Avalanche_Melted)
	case .Flame_Barge:        achievement_unlock(g, .Barge_Sunk)
	case .Apocalypse_Gunship: achievement_unlock(g, .Sky_Reaper)
	case .Goliath_Railcannon: achievement_unlock(g, .Goliath_Felled)
	case .Omega_Mech:         achievement_unlock(g, .Omega_Slayer)
	case .None:
	}
}

achievement_toast_update :: proc(g: ^Game_State, dt: f32) {
	ts := &g.ach_toast
	if !ts.active { return }
	ts.timer -= dt
	if ts.timer <= 0 {
		if ts.queue_count > 0 {
			ts.current_id = ts.queue[0]
			for i in 1 ..< ts.queue_count {
				ts.queue[i - 1] = ts.queue[i]
			}
			ts.queue_count -= 1
			ts.timer = ACH_TOAST_DURATION
			audio_play(.Checkpoint, 1.18, 0.85)
		} else {
			ts.active = false
		}
	}
}

achievement_toast_render :: proc(g: ^Game_State, sw, sh: f32) {
	ts := &g.ach_toast
	if !ts.active { return }

	s := max(0.75, sh / 900.0)
	spec := ACHIEVEMENT_SPECS[ts.current_id]

	// Slide in (0.35s) -> hold -> slide out (0.35s)
	elapsed := ACH_TOAST_DURATION - ts.timer
	slide: f32 = 1.0
	if elapsed < 0.35 {
		u := clamp(elapsed / 0.35, 0.0, 1.0)
		slide = 1.0 - math.pow(1.0 - u, 3.0)
	} else if ts.timer < 0.35 {
		u := clamp(ts.timer / 0.35, 0.0, 1.0)
		slide = u * u
	}

	pw := 430.0 * s
	ph := 84.0 * s
	px := sw - (pw + 22.0 * s) * slide
	py := 118.0 * s

	// Golden 80s Action-Arcade Achievement Toast Banner
	draw_hibit_panel(px, py, pw, ph, s * 0.85, {255, 224, 72, 255}, {18, 22, 38, 244}, true)
	draw_usa_emblem(2, px + 40 * s, py + ph * 0.5 + 3 * s, 54 * s, 1.0, math.sin(elapsed * 5.0) * 6.0)

	hdr := cstring("ACHIEVEMENT UNLOCKED!")
	ui_draw_text(hdr, i32(px + 78 * s), i32(py + 15 * s), i32(13 * s), {255, 226, 78, 255}, .Pixel)
	title_c := fmt.ctprintf("%s", spec.title)
	ui_draw_text(title_c, i32(px + 78 * s), i32(py + 33 * s), i32(21 * s), rl.WHITE, .Display)
	desc_c := fmt.ctprintf("%s", spec.desc)
	ui_draw_text(desc_c, i32(px + 78 * s), i32(py + 58 * s), i32(13 * s), {192, 222, 248, 255}, .UI)
}
