package main

import "core:fmt"
import "core:math"
import rl "vendor:raylib"

// ============================================================================
// BROCALYPSE NOW — AAA Options Screen & 4-Tab Bro Codex / Story Archive
// ============================================================================

@(private="file")
Codex_Enemy_Info :: struct {
	name:      string,
	role:      string,
	mechanic:  string,
	hp:        i32,
	flying:    bool,
}

@(private="file")
CODEX_ENEMIES := [Biome][Enemy_Kind]Codex_Enemy_Info{
	.Jungle = {
		.Mook     = {"JUNGLE TROOPER",     "INFANTRY",       "2-round assault rifle bursts; patrols outposts and bamboo villages.", 24, false},
		.Heavy    = {"HEAVY GUNNER",       "SUPPRESSION",    "Armored minigun juggernaut unleashing 5-round high-caliber salvos.",  88, false},
		.Kamikaze = {"JUNGLE SAPPER",      "DEMOLITIONS",    "Charges headlong with live C4; chain-detonates on death or impact!",  20, false},
		.Sniper   = {"RECON SNIPER",       "MARKSMAN",       "Tracks Bros with crimson laser sight before firing high-velocity slug.", 22, false},
		.Dog      = {"GUARD HOUND",        "RUSHER",         "Fast quadruped tracker that leaps obstacles to maul exposed Bros.",    18, false},
		.Turret   = {"SENTRY TURRET",      "FORTIFICATION",  "360-degree armored automated emplacement; explodes mechanically.",      65, false},
	},
	.Mountain = {
		.Mook     = {"ARCTIC TROOPER",     "ACT 2 INFANTRY", "Cold-weather shock soldier firing tight 3-round bursts in snowstorms.", 24, false},
		.Heavy    = {"CRYO JUGGERNAUT",    "CRYO HEAVY",     "Fires chilling Cryo Bolts slowing Bros to 52%; 2nd hit shatters solid!", 88, false},
		.Kamikaze = {"SKI SAPPER",         "ROCKET SKIER",   "Rocket-boosted alpine demolitions trooper leaping across snow ridges.",  20, false},
		.Sniper   = {"ALPINE SNIPER",      "CRYO MARKSMAN",  "Locks on with glacial blue laser and fires lethal frost-tipped bolts.",  22, false},
		.Dog      = {"CYBER WOLF",         "MECH BEAST",     "Armored arctic robo-hound with rapid sprint and aggressive pounce.",     18, false},
		.Turret   = {"CRYO TURRET",        "CRYO SENTRY",    "Twin-barrel frost defense cannon firing rapid freezing cryo bolts.",     65, false},
	},
	.Refinery = {
		.Mook     = {"DOCK BRUISER",       "ACT 3 INFANTRY", "Refinery enforcer blasting wide 3-pellet combat shotgun spreads.",      24, false},
		.Heavy    = {"PYRO FLAMER",        "INCENDIARY",     "Roaring 6-jet napalm flamethrower igniting both terrain and Bros!",     88, false},
		.Kamikaze = {"NAPALM SUICIDE",     "INFERNO BOMBER", "Sprints with volatile fuel tanks; blankets nearby ground in napalm!",   20, false},
		.Sniper   = {"THERMAL SNIPER",     "OPTIC MARKSMAN", "Amber thermal scope locks through smoke for high-damage rifle shots.",  22, false},
		.Dog      = {"SAWBLADE DRONE",     "FLYING AERIAL",  "Ignores gravity! Hovers and swoops down with spinning steel sawblades.", 18, true},
		.Turret   = {"NAPALM TURRET",      "FLAME SENTRY",   "Automated refinery fire-turret spewing scorching napalm bursts.",       65, false},
	},
	.Citadel = {
		.Mook     = {"CYBER COMMANDO",     "ACT 4 ELITE",    "Ironclaw's cybernetic guard firing rapid crimson high-energy lasers.",  24, false},
		.Heavy    = {"PLASMA TERMINATOR",  "SIEGE HEAVY",    "Fires cover-smashing plasma orbs that blast through destructible walls!", 88, false},
		.Kamikaze = {"LAVA KAMIKAZE DROID","JETPACK BOMBER", "Jetpack-assisted suicide droid with expanded 108px volcanic blast!",    20, false},
		.Sniper   = {"RAILGUN SNIPER",     "RAIL MARKSMAN",  "Violet railgun beam pierces right through 2 layers of thin cover!",     22, false},
		.Dog      = {"HELLHOUND MECH",     "CYBER PREDATOR", "Fiery molten-jaw robotic hound that self-destructs violently on kill.", 18, false},
		.Turret   = {"LASER MEGA-TURRET",  "CITADEL SENTRY", "Heavy citadel defense battery unleashing rapid crimson laser volleys.", 65, false},
	},
}

@(private="file")
Codex_Boss_Info :: struct {
	kind:    Boss_Kind,
	act_tag: string,
	hp:      i32,
	modules: string,
	desc:    string,
}

@(private="file")
CODEX_BOSSES := [8]Codex_Boss_Info{
	{.Jungle_Guntruck,    "ACT 1 // LV.5 MINI-BOSS",  540,  "TWIN MG TURRET  |  REAR MORTAR",                    "Armored jungle APC with spiked ramming plow, arcing mortars & troop drops."},
	{.Viper_Chopper,      "ACT 1 // LV.10 ACT BOSS",  780,  "CHIN MINIGUN  |  VIPER ROCKET POD",                 "Heavy Huey gunship sweeping the canopy with minigun strafes & paratroopers."},
	{.Ironclad_Tank,      "ACT 2 // LV.5 MINI-BOSS",  520,  "MAIN TURRET  |  COAX MG",                           "Alpine siege tank obeying full crater gravity; blast the floor beneath it!"},
	{.Avalanche_Mech,     "ACT 2 // LV.10 ACT BOSS",  980,  "CRYO MORTAR  |  ROTARY DRILL  |  FROST CORE",       "Glacier drill-walker ripping through cover with seismic cryo shockwaves."},
	{.Flame_Barge,        "ACT 3 // LV.5 MINI-BOSS",  680,  "DECK MINIGUN  |  NAPALM MORTAR",                    "Refinery war-crawler projecting blazing napalm flames across the harbor."},
	{.Apocalypse_Gunship, "ACT 3 // LV.10 ACT BOSS",  820,  "MINIGUN POD  |  ROCKET POD",                        "Twin-rotor super-gunship blanketing the midnight dockyard in missile fire."},
	{.Goliath_Railcannon, "ACT 4 // LV.5 MINI-BOSS",  860,  "FLAK TURRET  |  RAIL CAPACITOR",                    "Volcanic siege rail-crawler charging hypervelocity laser-locked rail slugs."},
	{.Omega_Mech,         "ACT 4 // LV.10 FINAL BOSS",1550, "ROCKET SHOULDER  |  GATLING ARM  |  PLASMA CORE",   "General Ironclaw's ultimate dreadnought: missiles, gatling & plasma sweep!"},
}

@(private="file")
codex_bro_portrait :: proc(b: Bro_Kind) -> Story_Portrait_Id {
	switch b {
	case .Rambro:    return .Rambro
	case .Commando:  return .Commando
	case .Brode:     return .Brode
	case .MacBrover: return .MacBrover
	case .Ash:       return .Ash
	case .Snibro:    return .Snibro
	}
	return .Rambro
}

@(private="file")
codex_boss_texture :: proc(kind: Boss_Kind) -> rl.Texture2D {
	switch kind {
	case .Jungle_Guntruck:    return g_sprites.act1_guntruck_2k
	case .Viper_Chopper:      return g_sprites.act1_viper_chopper_2k
	case .Ironclad_Tank:      return g_sprites.tank_2k
	case .Avalanche_Mech:     return g_sprites.act2_avalanche_2k
	case .Flame_Barge:        return g_sprites.act3_flame_barge_2k
	case .Apocalypse_Gunship: return g_sprites.act3_gunship_2k
	case .Goliath_Railcannon: return g_sprites.act4_goliath_2k
	case .Omega_Mech:         return g_sprites.act4_omega_mech_2k
	case .None:               return {}
	}
	return {}
}

// (AAA 4-Tab Options Screen now lives in src/options_ui.odin!)

// ============================================================================
// 2. FULL 4-TAB BRO CODEX (Bro Squad | Enemies & Bosses | Story Archive | Achievements)
// ============================================================================
ui_codex_screen :: proc(g: ^Game_State, sw, sh: f32, allow_input: bool) {
	bg_tex := g_sprites.usa_campaign_bg_2k if g_sprites.usa_campaign_bg_2k.id != 0 else g_sprites.menu_bg_2k
	if bg_tex.id != 0 {
		scale := max(sw / f32(bg_tex.width), sh / f32(bg_tex.height)) * 1.03
		dw, dh := f32(bg_tex.width) * scale, f32(bg_tex.height) * scale
		rl.DrawTexturePro(bg_tex, {0, 0, f32(bg_tex.width), f32(bg_tex.height)}, {(sw - dw) * 0.5, (sh - dh) * 0.5, dw, dh}, {0, 0}, 0, rl.WHITE)
		rl.DrawRectangleGradientV(0, 0, i32(sw), i32(sh), {10, 14, 24, 185}, {14, 10, 18, 222})
	} else {
		rl.DrawRectangle(0, 0, i32(sw), i32(sh), {12, 16, 26, 255})
	}

	s := max(0.72, sh / 900.0)
	t_now := f32(rl.GetTime())
	mx := f32(rl.GetMouseX())
	my := f32(rl.GetMouseY())
	mouse_click := allow_input && rl.IsMouseButtonPressed(.LEFT)

	pad := 40.0 * s
	full_w := sw - pad * 2

	// Top Header + 4 Tab Buttons
	draw_hibit_panel(pad, 20 * s, full_w, 72 * s, s, {255, 224, 72, 255}, {14, 20, 38, 240}, true)
	draw_usa_emblem(0, pad + 44 * s, 56 * s, 58 * s)
	ui_draw_text("BRO CODEX // WAR ARCHIVE", i32(pad + 86 * s), i32(36 * s), i32(28 * s), {255, 232, 82, 255}, .Display)
	back_c := cstring("[ESC] MAIN MENU")
	bw_top := ui_measure_text(back_c, i32(16 * s), .Pixel)
	back_x := pad + full_w - f32(bw_top) - 36 * s
	back_hov := mx >= back_x && mx <= pad + full_w - 10 * s && my >= 26 * s && my <= 86 * s
	ui_draw_text(back_c, i32(back_x + 10 * s), i32(46 * s), i32(16 * s), {255, 228, 76, 255} if back_hov else {210, 222, 240, 255}, .Pixel)

	if allow_input && (rl.IsKeyPressed(.ESCAPE) || (back_hov && mouse_click)) {
		audio_play(.Menu_Select, 1.0)
		g.screen = .Main_Menu
		return
	}

	// Tab Switcher Row
	ach_cnt := achievement_unlocked_count(g)
	tab_labels := [4]cstring{
		"[1] BRO SQUAD (6)",
		"[2] ENEMIES & BOSSES (32)",
		"[3] STORY ARCHIVE (41)",
		fmt.ctprintf("[4] ACHIEVEMENTS (%d/%d)", ach_cnt, ACHIEVEMENT_COUNT),
	}
	if allow_input {
		if rl.IsKeyPressed(.ONE)   { g.codex_tab = 0; g.codex_cursor = 0; g.codex_scroll = 0; audio_play(.Menu_Move, 1.05) }
		if rl.IsKeyPressed(.TWO)   { g.codex_tab = 1; g.codex_cursor = 0; g.codex_scroll = 0; audio_play(.Menu_Move, 1.05) }
		if rl.IsKeyPressed(.THREE) { g.codex_tab = 2; g.codex_cursor = 0; g.codex_scroll = 0; audio_play(.Menu_Move, 1.05) }
		if rl.IsKeyPressed(.FOUR)  { g.codex_tab = 3; g.codex_cursor = 0; g.codex_scroll = 0; audio_play(.Menu_Move, 1.05) }
		if rl.IsKeyPressed(.Q)     { g.codex_tab = (g.codex_tab + 3) % 4; g.codex_cursor = 0; g.codex_scroll = 0; audio_play(.Menu_Move, 1.0) }
		if rl.IsKeyPressed(.E)     { g.codex_tab = (g.codex_tab + 1) % 4; g.codex_cursor = 0; g.codex_scroll = 0; audio_play(.Menu_Move, 1.0) }
	}
	g.codex_tab = clamp(g.codex_tab, 0, 3)

	tab_y := 104.0 * s
	tab_h := 48.0 * s
	tab_gap := 12.0 * s
	tab_w := (full_w - tab_gap * 3.0) / 4.0
	for i in i32(0) ..< 4 {
		tx := pad + f32(i) * (tab_w + tab_gap)
		hov := mx >= tx && mx <= tx + tab_w && my >= tab_y && my <= tab_y + tab_h
		if allow_input && hov && mouse_click {
			g.codex_tab = i
			g.codex_cursor = 0
			g.codex_scroll = 0
			audio_play(.Menu_Select, 1.05)
		}
		sel := g.codex_tab == i
		draw_hibit_panel(tx, tab_y, tab_w, tab_h, s * 0.8,
			{255, 224, 72, 255} if sel else {74, 92, 128, 220},
			{184, 40, 32, 240} if sel else {18, 24, 40, 228}, sel)
		ui_draw_text_centered(tab_labels[i], i32(tx + tab_w * 0.5), i32(tab_y + 15 * s), i32(15 * s), rl.WHITE if sel else {198, 210, 228, 255}, .Pixel)
	}

	body_y := 164.0 * s
	body_h := sh - body_y - 28.0 * s

	switch g.codex_tab {
	case 0: codex_draw_bro_squad(g, pad, body_y, full_w, body_h, s, t_now, mx, my, mouse_click, allow_input)
	case 1: codex_draw_bestiary(g, pad, body_y, full_w, body_h, s, t_now, mx, my, mouse_click, allow_input)
	case 2: codex_draw_story_archive(g, pad, body_y, full_w, body_h, s, t_now, mx, my, mouse_click, allow_input)
	case 3: codex_draw_achievements(g, pad, body_y, full_w, body_h, s, t_now, mx, my, mouse_click, allow_input)
	}
}

// ============================================================================
// CODEX TAB 1: BRO SQUAD (Live 2K Animations, Portraits, Specs & Voice Audition)
// ============================================================================
@(private="file")
codex_draw_bro_squad :: proc(g: ^Game_State, x, y, w, h, s, t_now, mx, my: f32, mouse_click, allow_input: bool) {
	g.codex_cursor = clamp(g.codex_cursor, 0, i32(BRO_COUNT - 1))
	if allow_input {
		if rl.IsKeyPressed(.DOWN) || rl.IsKeyPressed(.S) { g.codex_cursor = (g.codex_cursor + 1) % i32(BRO_COUNT); audio_play(.Menu_Move, 1.0) }
		if rl.IsKeyPressed(.UP) || rl.IsKeyPressed(.W)   { g.codex_cursor = (g.codex_cursor + i32(BRO_COUNT) - 1) % i32(BRO_COUNT); audio_play(.Menu_Move, 1.0) }
		if rl.IsKeyPressed(.RIGHT) || rl.IsKeyPressed(.D) { g.codex_bro_anim_mode = (g.codex_bro_anim_mode + 1) % 6; audio_play(.Menu_Move, 1.1) }
		if rl.IsKeyPressed(.LEFT) || rl.IsKeyPressed(.A)  { g.codex_bro_anim_mode = (g.codex_bro_anim_mode + 5) % 6; audio_play(.Menu_Move, 0.95) }
	}

	lw := w * 0.34
	rx := x + lw + 20 * s
	rw := w - lw - 20 * s

	// Left Roster List
	draw_hibit_panel(x, y, lw, h, s, {105, 195, 255, 240}, {14, 20, 34, 236})
	row_h := (h - 32 * s) / f32(BRO_COUNT)
	for b in Bro_Kind {
		bi := i32(b)
		ry := y + 16 * s + f32(bi) * row_h
		rh := row_h - 8 * s
		hov := mx >= x + 14 * s && mx <= x + lw - 14 * s && my >= ry && my <= ry + rh
		if allow_input && hov && mouse_click {
			g.codex_cursor = bi
			audio_play(.Menu_Select, 1.05)
		}
		sel := g.codex_cursor == bi
		spec := BRO_SPECS[b]
		draw_hibit_panel(x + 14 * s, ry, lw - 28 * s, rh, s * 0.7,
			spec.bandana_color if sel else {64, 78, 108, 210},
			{34, 44, 72, 242} if sel else {18, 24, 40, 220})

		// Mini Portrait
		psz := rh - 14 * s
		if g_sprites.bro_models[b].id != 0 {
			rl.DrawTexturePro(g_sprites.bro_models[b], {16, 4, 112, 112}, {x + 22 * s, ry + 7 * s, psz, psz}, {0, 0}, 0, rl.WHITE)
		}
		ui_draw_text(fmt.ctprintf("%s", spec.name), i32(x + 30 * s + psz), i32(ry + rh * 0.20), i32(18 * s), {255, 232, 82, 255} if sel else rl.WHITE, .Display)
		ui_draw_text(fmt.ctprintf("%s", spec.weapon_name), i32(x + 30 * s + psz), i32(ry + rh * 0.56), i32(12 * s), {185, 216, 242, 240}, .UI)
	}

	// Right Showcase Card
	bro := Bro_Kind(g.codex_cursor)
	spec := BRO_SPECS[bro]
	draw_hibit_panel(rx, y, rw, h, s, spec.bandana_color, {14, 20, 36, 240}, true)

	// Top Hero Name + Tagline
	ui_draw_text(fmt.ctprintf("%s", spec.name), i32(rx + 28 * s), i32(y + 24 * s), i32(36 * s), {255, 232, 82, 255}, .Display)
	ui_draw_text(fmt.ctprintf("\"%s\"", spec.tagline), i32(rx + 28 * s), i32(y + 68 * s), i32(17 * s), {165, 228, 255, 255}, .Pixel)

	// 2K Comic Portrait Badge on top-right
	pid := codex_bro_portrait(bro)
	p_sz := 124.0 * s
	if g_sprites.story_portraits[pid].id != 0 {
		px0 := rx + rw - p_sz - 28 * s
		py0 := y + 24 * s
		rl.DrawRectangle(i32(px0 - 4), i32(py0 - 4), i32(p_sz + 8), i32(p_sz + 8), {8, 10, 18, 240})
		rl.DrawTexturePro(g_sprites.story_portraits[pid], {0, 0, f32(g_sprites.story_portraits[pid].width), f32(g_sprites.story_portraits[pid].height)},
			{px0, py0, p_sz, p_sz}, {0, 0}, 0, rl.WHITE)
		rl.DrawRectangleLinesEx({px0 - 4, py0 - 4, p_sz + 8, p_sz + 8}, 3.0, spec.bandana_color)
	}

	// Center-Left Live Animated 2K Sprite Stage
	stage_x := rx + 28 * s
	stage_y := y + 114 * s
	stage_w := rw * 0.44
	stage_h := h - 224 * s
	draw_hibit_panel(stage_x, stage_y, stage_w, stage_h, s * 0.8, {88, 108, 148, 225}, {10, 14, 26, 240})
	// Tactical floor line & contact shadow
	floor_y := stage_y + stage_h - 46 * s
	rl.DrawRectangle(i32(stage_x + 12 * s), i32(floor_y), i32(stage_w - 24 * s), 3, {92, 118, 162, 180})
	rl.DrawEllipse(i32(stage_x + stage_w * 0.5), i32(floor_y), 68 * s, 14 * s, {4, 6, 12, 200})

	// Pick live animation frame based on codex_bro_anim_mode
	anim_names := [6]cstring{"IDLE", "RUN", "FIRE", "MELEE", "SPECIAL", "VICTORY FLEX"}
	fr: i32 = 0
	switch g.codex_bro_anim_mode {
	case 0: fr = i32(math.floor(t_now * 2.5)) % 2
	case 1: fr = 2 + (i32(math.floor(t_now * 10.0)) % 6)
	case 2: fr = 11 if (i32(math.floor(t_now * 6.0)) % 2 == 0) else 0
	case 3: fr = 12 if (i32(math.floor(t_now * 5.0)) % 2 == 0) else 1
	case 4: fr = 13 if (i32(math.floor(t_now * 4.5)) % 2 == 0) else 0
	case 5: fr = 15
	}
	spr_sz := min(stage_w * 0.82, stage_h * 0.84)
	if g_sprites.bro_anims[bro].id != 0 {
		rl.DrawTexturePro(g_sprites.bro_anims[bro], anim_frame_src_rect(fr, 1.0),
			{stage_x + (stage_w - spr_sz) * 0.5, floor_y - spr_sz * 0.94, spr_sz, spr_sz}, {0, 0}, 0, rl.WHITE)
	} else if g_sprites.bro_models[bro].id != 0 {
		tex := g_sprites.bro_models[bro]
		rl.DrawTexturePro(tex, {0, 0, f32(tex.width), f32(tex.height)},
			{stage_x + (stage_w - spr_sz) * 0.5, floor_y - spr_sz * 0.94, spr_sz, spr_sz}, {0, 0}, 0, rl.WHITE)
	}
	ui_draw_text_centered(fmt.ctprintf("< POSE: %s >", anim_names[g.codex_bro_anim_mode]), i32(stage_x + stage_w * 0.5), i32(stage_y + stage_h - 30 * s), i32(13 * s), {255, 224, 76, 255}, .Pixel)

	// Right Arsenal & Stats Spec Sheet
	sx := stage_x + stage_w + 22 * s
	sw_box := rx + rw - sx - 28 * s
	sy := stage_y + 44 * s

	draw_hibit_panel(sx, sy, sw_box, 186 * s, s * 0.75, {86, 108, 146, 225}, {18, 25, 42, 232})
	ui_draw_text("ARSENAL LOADOUT", i32(sx + 16 * s), i32(sy + 14 * s), i32(16 * s), {255, 224, 76, 255}, .Display)
	ui_draw_text(fmt.ctprintf("PRIMARY : %s", spec.weapon_name),  i32(sx + 16 * s), i32(sy + 48 * s), i32(16 * s), rl.WHITE, .UI)
	ui_draw_text(fmt.ctprintf("SPECIAL : %s (%d)", spec.special_name, spec.max_special), i32(sx + 16 * s), i32(sy + 82 * s), i32(16 * s), {130, 245, 170, 255}, .UI)
	ui_draw_text(fmt.ctprintf("MELEE   : %s", spec.melee_name),   i32(sx + 16 * s), i32(sy + 116 * s), i32(16 * s), {130, 224, 255, 255}, .UI)
	ui_draw_text("DOUBLE JUMP : ACROBATIC FLIP + WALL CLIMB", i32(sx + 16 * s), i32(sy + 150 * s), i32(13 * s), {200, 214, 236, 235}, .UI)

	// Combat Stat Bars
	by_st := sy + 202 * s
	speed_pct := clamp((spec.move_speed - 200.0) / 110.0, 0.25, 1.0)
	rof_pct   := clamp(1.0 - (spec.fire_rate / 0.65), 0.20, 1.0)
	ammo_pct  := clamp(f32(spec.max_special) / 4.0, 0.25, 1.0)
	bars := [3]struct{lbl: cstring, pct: f32, col: rl.Color}{
		{"MOBILITY",     speed_pct, {108, 232, 255, 255}},
		{"FIRE RATE",    rof_pct,   {255, 188, 62, 255}},
		{"SPECIAL AMMO", ammo_pct,  {118, 255, 152, 255}},
	}
	for br, i in bars {
		y0 := by_st + f32(i) * 44.0 * s
		ui_draw_text(br.lbl, i32(sx + 4 * s), i32(y0), i32(13 * s), {208, 220, 238, 255}, .Pixel)
		rl.DrawRectangle(i32(sx), i32(y0 + 18 * s), i32(sw_box), i32(14 * s), {10, 14, 24, 235})
		rl.DrawRectangle(i32(sx + 2), i32(y0 + 20 * s), i32((sw_box - 4) * br.pct), i32(10 * s), br.col)
	}

	// Bottom Interactive Audition Buttons: [SPACE] VOICE TAUNT + [A/D] POSE
	btn_y := y + h - 84 * s
	btn_w := (rw - 76 * s) * 0.5
	btn_h := 58.0 * s
	b1x := rx + 28 * s
	b2x := b1x + btn_w + 20 * s
	b1_hov := mx >= b1x && mx <= b1x + btn_w && my >= btn_y && my <= btn_y + btn_h
	b2_hov := mx >= b2x && mx <= b2x + btn_w && my >= btn_y && my <= btn_y + btn_h

	draw_hibit_panel(b1x, btn_y, btn_w, btn_h, s * 0.8, {255, 224, 72, 255}, {184, 42, 34, 240} if b1_hov else {132, 32, 28, 232}, true)
	ui_draw_text_centered("[SPACE] PLAY BRO VOICE & TAUNT", i32(b1x + btn_w * 0.5), i32(btn_y + 20 * s), i32(15 * s), rl.WHITE, .Display)

	draw_hibit_panel(b2x, btn_y, btn_w, btn_h, s * 0.8, {112, 224, 255, 255}, {32, 92, 142, 240} if b2_hov else {20, 38, 62, 232})
	ui_draw_text_centered("[A/D] CYCLE ANIMATION POSE", i32(b2x + btn_w * 0.5), i32(btn_y + 20 * s), i32(15 * s), rl.WHITE, .Display)

	if allow_input && ((b1_hov && mouse_click) || rl.IsKeyPressed(.SPACE) || rl.IsKeyPressed(.ENTER)) {
		if rng_next(&g.rng_state) % 2 == 0 {
			audio_play_vo(audio_bro_announcer_id(bro), .Announcer_Critical)
		} else {
			audio_play_bro_taunt(bro)
		}
		g.codex_bro_anim_mode = 5 // Flex!
	}
	if allow_input && b2_hov && mouse_click {
		g.codex_bro_anim_mode = (g.codex_bro_anim_mode + 1) % 6
		audio_play(.Menu_Move, 1.1)
	}
}

// ============================================================================
// CODEX TAB 2: ENEMIES & BOSSES (24 Themed Act Enemies + 8 Unique 2K Bosses!)
// ============================================================================
@(private="file")
codex_draw_bestiary :: proc(g: ^Game_State, x, y, w, h, s, t_now, mx, my: f32, mouse_click, allow_input: bool) {
	g.codex_subtab = clamp(g.codex_subtab, 0, 4) // 0..3 = Act 1..4 enemies, 4 = 8 Bosses
	sub_labels := [5]cstring{"ACT 1: JUNGLE (6)", "ACT 2: IRON PEAK (6)", "ACT 3: REFINERY (6)", "ACT 4: CITADEL (6)", "WAR BOSSES (8)"}
	sub_cols := [5]rl.Color{{112, 245, 145, 255}, {122, 224, 255, 255}, {255, 168, 66, 255}, {255, 92, 82, 255}, {255, 224, 72, 255}}

	// Sub-tab bar
	sub_h := 40.0 * s
	sub_gap := 10.0 * s
	sub_w := (w - sub_gap * 4.0) / 5.0
	for i in i32(0) ..< 5 {
		sx := x + f32(i) * (sub_w + sub_gap)
		hov := mx >= sx && mx <= sx + sub_w && my >= y && my <= y + sub_h
		if allow_input && hov && mouse_click {
			g.codex_subtab = i
			g.codex_cursor = 0
			audio_play(.Menu_Select, 1.05)
		}
		sel := g.codex_subtab == i
		draw_hibit_panel(sx, y, sub_w, sub_h, s * 0.7, sub_cols[i] if sel else {68, 82, 114, 210},
			{34, 44, 72, 240} if sel else {16, 22, 36, 225})
		ui_draw_text_centered(sub_labels[i], i32(sx + sub_w * 0.5), i32(y + 12 * s), i32(13 * s), sub_cols[i] if sel else {192, 204, 222, 255}, .Pixel)
	}

	if allow_input {
		if rl.IsKeyPressed(.LEFT) || rl.IsKeyPressed(.A)  { g.codex_subtab = (g.codex_subtab + 4) % 5; g.codex_cursor = 0; audio_play(.Menu_Move, 0.95) }
		if rl.IsKeyPressed(.RIGHT) || rl.IsKeyPressed(.D) { g.codex_subtab = (g.codex_subtab + 1) % 5; g.codex_cursor = 0; audio_play(.Menu_Move, 1.05) }
	}

	cy := y + sub_h + 14 * s
	ch := h - sub_h - 14 * s
	item_cnt: i32 = 8 if g.codex_subtab == 4 else 6
	g.codex_cursor = clamp(g.codex_cursor, 0, item_cnt - 1)
	if allow_input {
		if rl.IsKeyPressed(.DOWN) || rl.IsKeyPressed(.S) { g.codex_cursor = (g.codex_cursor + 1) % item_cnt; audio_play(.Menu_Move, 1.0) }
		if rl.IsKeyPressed(.UP) || rl.IsKeyPressed(.W)   { g.codex_cursor = (g.codex_cursor + item_cnt - 1) % item_cnt; audio_play(.Menu_Move, 1.0) }
	}

	lw := w * 0.36
	rx := x + lw + 20 * s
	rw := w - lw - 20 * s
	acc := sub_cols[g.codex_subtab]

	draw_hibit_panel(x, cy, lw, ch, s, acc, {14, 20, 34, 236})
	row_h := (ch - 28 * s) / f32(item_cnt)

	if g.codex_subtab < 4 {
		biome := Biome(g.codex_subtab)
		for ek in Enemy_Kind {
			ei := i32(ek)
			ry := cy + 14 * s + f32(ei) * row_h
			rh := row_h - 8 * s
			hov := mx >= x + 14 * s && mx <= x + lw - 14 * s && my >= ry && my <= ry + rh
			if allow_input && hov && mouse_click {
				g.codex_cursor = ei
				audio_play(.Menu_Select, 1.05)
			}
			sel := g.codex_cursor == ei
			info := CODEX_ENEMIES[biome][ek]
			draw_hibit_panel(x + 14 * s, ry, lw - 28 * s, rh, s * 0.7, acc if sel else {64, 78, 108, 210}, {32, 42, 68, 240} if sel else {18, 24, 40, 220})
			ui_draw_text(fmt.ctprintf("%s", info.name), i32(x + 28 * s), i32(ry + rh * 0.20), i32(17 * s), acc if sel else rl.WHITE, .Display)
			ui_draw_text(fmt.ctprintf("%s  //  HP: %d", info.role, info.hp), i32(x + 28 * s), i32(ry + rh * 0.58), i32(12 * s), {185, 212, 238, 240}, .Pixel)
		}

		// Right Showcase: Selected Themed 2K Enemy (Live 8-Frame Animation!)
		ek := Enemy_Kind(g.codex_cursor)
		info := CODEX_ENEMIES[biome][ek]
		draw_hibit_panel(rx, cy, rw, ch, s, acc, {14, 20, 36, 240}, true)
		ui_draw_text(fmt.ctprintf("%s", info.name), i32(rx + 28 * s), i32(cy + 24 * s), i32(34 * s), acc, .Display)
		ui_draw_text(fmt.ctprintf("%s  //  BASE HP: %d  //  8-FRAME 2K HI-BIT", info.role, info.hp), i32(rx + 28 * s), i32(cy + 66 * s), i32(14 * s), {212, 228, 248, 255}, .Pixel)

		stage_x := rx + 28 * s
		stage_y := cy + 106 * s
		stage_w := rw - 56 * s
		stage_h := ch * 0.50
		draw_hibit_panel(stage_x, stage_y, stage_w, stage_h, s * 0.8, {82, 102, 138, 220}, {10, 14, 26, 240})

		// Biome background preview softly behind enemy stage
		bt := g_sprites.biomes[biome]
		if bt.bg_sky.id != 0 {
			rl.DrawTexturePro(bt.bg_sky, {0, 0, f32(bt.bg_sky.width), f32(bt.bg_sky.height)}, {stage_x + 4, stage_y + 4, stage_w - 8, stage_h - 8}, {0, 0}, 0, {150, 160, 180, 155})
		}

		tex := g_sprites.biome_enemy_anims[biome][ek]
		if tex.id == 0 { tex = g_sprites.enemy_anims[ek] }
		floor_y := stage_y + stage_h - 32 * s
		rl.DrawEllipse(i32(stage_x + stage_w * 0.5), i32(floor_y), 66 * s, 14 * s, {4, 6, 12, 195})
		if tex.id != 0 {
			// Cycle through Run (1..4) and Attack (5) so player sees lively 8-frame combat motion!
			seq := [6]i32{1, 2, 3, 4, 5, 0}
			fr := seq[i32(math.floor(t_now * 6.0)) % 6]
			src := grid4x2_src_rect(fr, ANIM_CELL_SZ)
			spr_sz := min(stage_h * 0.86, 240.0 * s)
			hover_y := math.sin(t_now * 5.0) * 12.0 * s if info.flying else 0.0
			rl.DrawTexturePro(tex, src, {stage_x + (stage_w - spr_sz) * 0.5, floor_y - spr_sz * 0.92 - (26 * s if info.flying else 0) + hover_y, spr_sz, spr_sz}, {0, 0}, 0, rl.WHITE)
		}

		desc_y := stage_y + stage_h + 22 * s
		draw_hibit_panel(stage_x, desc_y, stage_w, cy + ch - desc_y - 22 * s, s * 0.75, acc, {18, 26, 44, 232})
		ui_draw_text("TACTICAL INTEL & ACT MECHANIC", i32(stage_x + 18 * s), i32(desc_y + 14 * s), i32(16 * s), {255, 224, 76, 255}, .Display)
		ui_draw_text_wrapped(info.mechanic, i32(stage_x + 18 * s), i32(desc_y + 44 * s), i32(stage_w - 36 * s), i32(18 * s), i32(26 * s), rl.WHITE, .UI)
	} else {
		// BOSSES (8 Unique 2K War Machines!)
		for bi in i32(0) ..< 8 {
			info := CODEX_BOSSES[bi]
			ry := cy + 14 * s + f32(bi) * row_h
			rh := row_h - 6 * s
			hov := mx >= x + 14 * s && mx <= x + lw - 14 * s && my >= ry && my <= ry + rh
			if allow_input && hov && mouse_click {
				g.codex_cursor = bi
				audio_play(.Menu_Select, 1.05)
			}
			sel := g.codex_cursor == bi
			draw_hibit_panel(x + 14 * s, ry, lw - 28 * s, rh, s * 0.65, acc if sel else {64, 78, 108, 210}, {46, 24, 30, 242} if sel else {18, 24, 40, 220})
			ui_draw_text(fmt.ctprintf("%s", boss_name(info.kind)), i32(x + 24 * s), i32(ry + rh * 0.16), i32(14 * s), acc if sel else rl.WHITE, .Display)
			ui_draw_text(fmt.ctprintf("%s", info.act_tag), i32(x + 24 * s), i32(ry + rh * 0.56), i32(11 * s), {208, 218, 236, 230}, .Pixel)
		}

		info := CODEX_BOSSES[g.codex_cursor]
		draw_hibit_panel(rx, cy, rw, ch, s, {255, 78, 66, 255}, {18, 16, 28, 242}, true)
		ui_draw_text(fmt.ctprintf("%s", boss_name(info.kind)), i32(rx + 28 * s), i32(cy + 22 * s), i32(29 * s), {255, 228, 76, 255}, .Display)
		ui_draw_text(fmt.ctprintf("%s  //  HULL HP: %d", info.act_tag, info.hp), i32(rx + 28 * s), i32(cy + 60 * s), i32(14 * s), {255, 138, 112, 255}, .Pixel)

		stage_x := rx + 28 * s
		stage_y := cy + 94 * s
		stage_w := rw - 56 * s
		stage_h := ch * 0.48
		draw_hibit_panel(stage_x, stage_y, stage_w, stage_h, s * 0.8, {185, 68, 62, 220}, {10, 12, 22, 240})

		btex := codex_boss_texture(info.kind)
		if btex.id != 0 {
			spr_sz := min(stage_h * 0.90, 260.0 * s)
			bob := math.sin(t_now * 2.8) * 6.0 * s
			rl.DrawTexturePro(btex, {0, 0, f32(btex.width), f32(btex.height)},
				{stage_x + (stage_w - spr_sz) * 0.5, stage_y + (stage_h - spr_sz) * 0.5 + bob, spr_sz, spr_sz}, {0, 0}, 0, rl.WHITE)
		}

		desc_y := stage_y + stage_h + 16 * s
		ui_draw_text(fmt.ctprintf("DESTRUCTIBLE MODULES: %s", info.modules), i32(stage_x), i32(desc_y), i32(14 * s), {255, 218, 86, 255}, .Pixel)
		ui_draw_text_wrapped(info.desc, i32(stage_x), i32(desc_y + 26 * s), i32(stage_w), i32(17 * s), i32(23 * s), rl.WHITE, .UI)

		// Interactive Boss Monster Announcer Roar button!
		btn_y := cy + ch - 68 * s
		btn_h := 50.0 * s
		bhov := mx >= stage_x && mx <= stage_x + stage_w && my >= btn_y && my <= btn_y + btn_h
		draw_hibit_panel(stage_x, btn_y, stage_w, btn_h, s * 0.8, {255, 224, 72, 255}, {188, 38, 32, 242} if bhov else {128, 28, 28, 232}, true)
		ui_draw_text_centered("[SPACE / CLICK] PLAY MONSTER BOSS ANNOUNCEMENT!", i32(stage_x + stage_w * 0.5), i32(btn_y + 16 * s), i32(16 * s), rl.WHITE, .Display)

		if allow_input && ((bhov && mouse_click) || rl.IsKeyPressed(.SPACE) || rl.IsKeyPressed(.ENTER)) {
			audio_play_boss_engage(info.kind)
		}
	}
}

// ============================================================================
// CODEX TAB 3: STORY ARCHIVE (13 Major 2K Comics + All 41 Story Cutscenes!)
// ============================================================================
@(private="file")
codex_draw_story_archive :: proc(g: ^Game_State, x, y, w, h, s, t_now, mx, my: f32, mouse_click, allow_input: bool) {
	_ = t_now
	g.codex_subtab = clamp(g.codex_subtab, 0, 1) // 0 = Major Comics (13), 1 = All Scenes (41)
	sub_h := 40.0 * s
	bw_s := (w - 14 * s) * 0.5
	slabels := [2]cstring{"MAJOR 2K COMIC CUTSCENES (13)", "ALL CAMPAIGN EPISODES & EPILOGUE (41)"}
	for i in i32(0) ..< 2 {
		sx := x + f32(i) * (bw_s + 14 * s)
		hov := mx >= sx && mx <= sx + bw_s && my >= y && my <= y + sub_h
		if allow_input && hov && mouse_click {
			g.codex_subtab = i
			g.codex_cursor = 0
			g.codex_scroll = 0
			audio_play(.Menu_Select, 1.05)
		}
		sel := g.codex_subtab == i
		draw_hibit_panel(sx, y, bw_s, sub_h, s * 0.7, {255, 224, 72, 255} if sel else {68, 84, 118, 210}, {38, 48, 78, 240} if sel else {16, 22, 36, 225})
		ui_draw_text_centered(slabels[i], i32(sx + bw_s * 0.5), i32(y + 12 * s), i32(14 * s), {255, 232, 82, 255} if sel else {195, 208, 226, 255}, .Pixel)
	}
	if allow_input && (rl.IsKeyPressed(.LEFT) || rl.IsKeyPressed(.RIGHT) || rl.IsKeyPressed(.A) || rl.IsKeyPressed(.D)) {
		g.codex_subtab = 1 - g.codex_subtab
		g.codex_cursor = 0
		g.codex_scroll = 0
		audio_play(.Menu_Move, 1.0)
	}

	// Build filtered scene index table
	indices: [STORY_SCENE_COUNT]i32
	cnt: i32 = 0
	for si in i32(0) ..< i32(STORY_SCENE_COUNT) {
		if g.codex_subtab == 0 && STORY_SCENES[si].comic_idx < 0 { continue }
		indices[cnt] = si
		cnt += 1
	}

	g.codex_cursor = clamp(g.codex_cursor, 0, max(0, cnt - 1))
	visible_rows :: i32(10)
	if allow_input {
		if rl.IsKeyPressed(.DOWN) || rl.IsKeyPressed(.S) { g.codex_cursor = (g.codex_cursor + 1) % cnt; audio_play(.Menu_Move, 1.0) }
		if rl.IsKeyPressed(.UP) || rl.IsKeyPressed(.W)   { g.codex_cursor = (g.codex_cursor + cnt - 1) % cnt; audio_play(.Menu_Move, 1.0) }
		wheel := rl.GetMouseWheelMove()
		if wheel > 0.1  { g.codex_scroll = max(0, g.codex_scroll - 2) }
		if wheel < -0.1 { g.codex_scroll = min(max(0, cnt - visible_rows), g.codex_scroll + 2) }
	}
	if g.codex_cursor < g.codex_scroll { g.codex_scroll = g.codex_cursor }
	if g.codex_cursor >= g.codex_scroll + visible_rows { g.codex_scroll = g.codex_cursor - visible_rows + 1 }
	g.codex_scroll = clamp(g.codex_scroll, 0, max(0, cnt - visible_rows))

	cy := y + sub_h + 14 * s
	ch := h - sub_h - 14 * s
	lw := w * 0.37
	rx := x + lw + 20 * s
	rw := w - lw - 20 * s

	draw_hibit_panel(x, cy, lw, ch, s, {105, 195, 255, 235}, {14, 20, 34, 236})
	row_h := (ch - 28 * s) / f32(visible_rows)
	for vi in i32(0) ..< min(visible_rows, cnt) {
		idx := g.codex_scroll + vi
		si := indices[idx]
		sc := STORY_SCENES[si]
		ry := cy + 14 * s + f32(vi) * row_h
		rh := row_h - 5 * s
		hov := mx >= x + 12 * s && mx <= x + lw - 12 * s && my >= ry && my <= ry + rh
		if allow_input && hov && mouse_click {
			g.codex_cursor = idx
			audio_play(.Menu_Select, 1.05)
		}
		sel := g.codex_cursor == idx
		is_comic := sc.comic_idx >= 0
		bd := rl.Color{255, 224, 72, 255} if sel else (rl.Color{165, 128, 62, 200} if is_comic else rl.Color{58, 72, 102, 195})
		draw_hibit_panel(x + 12 * s, ry, lw - 24 * s, rh, s * 0.6, bd, {42, 34, 52, 240} if sel else {18, 24, 40, 220})

		tag := "2K COMIC" if is_comic else "MINI-CUT"
		tag_col := rl.Color{255, 222, 72, 255} if is_comic else rl.Color{120, 218, 255, 255}
		ui_draw_text(fmt.ctprintf("#%02d  %s", si + 1, sc.title), i32(x + 22 * s), i32(ry + rh * 0.16), i32(13 * s), rl.WHITE if sel else {215, 224, 240, 255}, .Display)
		ui_draw_text(fmt.ctprintf("%s  //  %s", tag, sc.phase_tag), i32(x + 22 * s), i32(ry + rh * 0.58), i32(10 * s), tag_col, .Pixel)
	}

	// Right Preview Panel
	sel_si := indices[g.codex_cursor]
	sc := STORY_SCENES[sel_si]
	draw_hibit_panel(rx, cy, rw, ch, s, {255, 224, 72, 255}, {14, 18, 32, 240}, true)
	ui_draw_text(fmt.ctprintf("%s", sc.phase_tag), i32(rx + 26 * s), i32(cy + 20 * s), i32(13 * s), {255, 224, 76, 255}, .Pixel)
	ui_draw_text(fmt.ctprintf("%s", sc.title), i32(rx + 26 * s), i32(cy + 38 * s), i32(28 * s), rl.WHITE, .Display)

	pv_x := rx + 26 * s
	pv_y := cy + 80 * s
	pv_w := rw - 52 * s
	pv_h := ch * 0.52
	rl.DrawRectangle(i32(pv_x), i32(pv_y), i32(pv_w), i32(pv_h), {8, 10, 16, 245})
	rl.DrawRectangleLinesEx({pv_x, pv_y, pv_w, pv_h}, 3.0, {255, 212, 68, 220})

	if sc.comic_idx >= 0 && g_sprites.story_comics[sc.comic_idx].id != 0 {
		tex := g_sprites.story_comics[sc.comic_idx]
		rl.DrawTexturePro(tex, {0, 0, f32(tex.width), f32(tex.height)}, {pv_x + 4, pv_y + 4, pv_w - 8, pv_h - 8}, {0, 0}, 0, rl.WHITE)
	} else {
		// Live Mini-Cut Dual-Portrait Preview!
		bt := g_sprites.biomes[sc.biome]
		if bt.bg_sky.id != 0 {
			rl.DrawTexturePro(bt.bg_sky, {0, 0, f32(bt.bg_sky.width), f32(bt.bg_sky.height)}, {pv_x + 4, pv_y + 4, pv_w - 8, pv_h - 8}, {0, 0}, 0, {160, 168, 188, 210})
		}
		p_sz := min(pv_h * 0.72, 168.0 * s)
		py0 := pv_y + (pv_h - p_sz) * 0.5
		if g_sprites.story_portraits[sc.left_actor].id != 0 {
			t := g_sprites.story_portraits[sc.left_actor]
			rl.DrawTexturePro(t, {0, 0, f32(t.width), f32(t.height)}, {pv_x + 36 * s, py0, p_sz, p_sz}, {0, 0}, 0, rl.WHITE)
			rl.DrawRectangleLinesEx({pv_x + 36 * s, py0, p_sz, p_sz}, 3.0, {255, 220, 68, 255})
		}
		if g_sprites.story_portraits[sc.right_actor].id != 0 {
			t := g_sprites.story_portraits[sc.right_actor]
			rl.DrawTexturePro(t, {0, 0, f32(t.width), f32(t.height)}, {pv_x + pv_w - p_sz - 36 * s, py0, p_sz, p_sz}, {0, 0}, 0, rl.WHITE)
			rl.DrawRectangleLinesEx({pv_x + pv_w - p_sz - 36 * s, py0, p_sz, p_sz}, 3.0, {255, 76, 68, 255})
		}
		ui_draw_text_centered("VS", i32(pv_x + pv_w * 0.5), i32(pv_y + pv_h * 0.5 - 16 * s), i32(32 * s), {255, 228, 76, 255}, .Display)
	}

	// Beat Transcript Preview
	tx_y := pv_y + pv_h + 14 * s
	ui_draw_text_wrapped(fmt.tprintf("BEAT 1: %s", sc.beats[0].line), i32(pv_x), i32(tx_y), i32(pv_w), i32(14 * s), i32(19 * s), {235, 240, 250, 255}, .UI)
	ui_draw_text_wrapped(fmt.tprintf("BEAT 2: %s", sc.beats[1].line), i32(pv_x), i32(tx_y + 40 * s), i32(pv_w), i32(14 * s), i32(19 * s), {195, 222, 248, 245}, .UI)

	// Watch Cutscene Button
	btn_y := cy + ch - 66 * s
	btn_h := 50.0 * s
	bhov := mx >= pv_x && mx <= pv_x + pv_w && my >= btn_y && my <= btn_y + btn_h
	draw_hibit_panel(pv_x, btn_y, pv_w, btn_h, s * 0.8, {255, 226, 72, 255}, {188, 42, 34, 242} if bhov else {38, 118, 62, 238}, true)
	ui_draw_text_centered("[ENTER / CLICK] WATCH ANIMATED CUTSCENE WITH VO", i32(pv_x + pv_w * 0.5), i32(btn_y + 16 * s), i32(16 * s), rl.WHITE, .Display)

	if allow_input && ((bhov && mouse_click) || rl.IsKeyPressed(.ENTER) || rl.IsKeyPressed(.SPACE)) {
		audio_play(.Menu_Select, 1.1)
		story_cutscene_start(g, sel_si, .Codex)
	}
}

// ============================================================================
// CODEX TAB 4: 20 ARCADE ACHIEVEMENTS & CAREER TROPHY ROOM
// ============================================================================
@(private="file")
codex_draw_achievements :: proc(g: ^Game_State, x, y, w, h, s, t_now, mx, my: f32, mouse_click, allow_input: bool) {
	_ = t_now; _ = mx; _ = my; _ = mouse_click; _ = allow_input

	unlocked := achievement_unlocked_count(g)
	pct := i32(math.round(f32(unlocked) / f32(ACHIEVEMENT_COUNT) * 100.0))

	// Top Progress Banner
	bar_h := 66.0 * s
	draw_hibit_panel(x, y, w, bar_h, s, {255, 224, 72, 255}, {16, 22, 40, 238}, true)
	draw_usa_emblem(2, x + 36 * s, y + bar_h * 0.5 + 2 * s, 44 * s)
	ui_draw_text(fmt.ctprintf("FREEDOM ACHIEVEMENTS: %d / %d (%d%%)", unlocked, ACHIEVEMENT_COUNT, pct), i32(x + 70 * s), i32(y + 18 * s), i32(20 * s), {255, 232, 82, 255}, .Display)
	stat_c := fmt.ctprintf("KILLS: %d  |  TILES: %d  |  BLASTS: %d  |  RESCUES: %d  |  FF: %d",
		g.save.total_kills, g.save.total_tiles_destroyed, g.save.total_explosions, g.save.total_bros_rescued, g.save.total_ff_kills)
	sw_t := ui_measure_text(stat_c, i32(13 * s), .Pixel)
	ui_draw_text(stat_c, i32(x + w - 20 * s) - sw_t, i32(y + 24 * s), i32(13 * s), {185, 224, 255, 255}, .Pixel)

	// Progress fill strip along bottom of banner
	rl.DrawRectangle(i32(x + 16 * s), i32(y + bar_h - 10 * s), i32(w - 32 * s), i32(5 * s), {8, 12, 22, 230})
	rl.DrawRectangle(i32(x + 16 * s), i32(y + bar_h - 10 * s), i32((w - 32 * s) * (f32(unlocked) / f32(ACHIEVEMENT_COUNT))), i32(5 * s), {255, 224, 72, 255})

	// 4 Columns × 5 Rows Grid = 20 Achievements!
	gy := y + bar_h + 14 * s
	gh := h - bar_h - 14 * s
	cols :: 4
	rows :: 5
	gap := 10.0 * s
	cw := (w - gap * f32(cols - 1)) / f32(cols)
	ch := (gh - gap * f32(rows - 1)) / f32(rows)

	for id in Achievement_Id {
		idx := i32(id)
		c := idx % cols
		r := idx / cols
		cx := x + f32(c) * (cw + gap)
		cy := gy + f32(r) * (ch + gap)
		spec := ACHIEVEMENT_SPECS[id]
		done := achievement_is_unlocked(g, id)

		bd := spec.accent if done else rl.Color{58, 68, 94, 190}
		bg := rl.Color{28, 34, 56, 238} if done else rl.Color{14, 18, 30, 218}
		draw_hibit_panel(cx, cy, cw, ch, s * 0.65, bd, bg)

		// Star Medal Icon
		star_tint := rl.WHITE if done else rl.Color{55, 62, 82, 155}
		draw_usa_emblem(2, cx + 28 * s, cy + ch * 0.5, 36 * s, 1.0, 0, star_tint)

		tx := i32(cx + 52 * s)
		ui_draw_text(fmt.ctprintf("%s", spec.title), tx, i32(cy + 10 * s), i32(13 * s), spec.accent if done else {148, 158, 178, 225}, .Display)
		ui_draw_text_wrapped(spec.desc, tx, i32(cy + 30 * s), i32(cw - 62 * s), i32(11 * s), i32(15 * s), rl.WHITE if done else {120, 132, 154, 210}, .UI)

		badge: cstring = "UNLOCKED" if done else "LOCKED"
		bcol := rl.Color{110, 255, 155, 255} if done else rl.Color{115, 126, 148, 200}
		bw_b := ui_measure_text(badge, i32(10 * s), .Pixel)
		ui_draw_text(badge, i32(cx + cw - 10 * s) - bw_b, i32(cy + ch - 18 * s), i32(10 * s), bcol, .Pixel)
	}
}
