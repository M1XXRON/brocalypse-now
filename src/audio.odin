package main

import "core:fmt"
import "core:math"
import "core:os"
import rl "vendor:raylib"

// ============================================================================
// BROCALYPSE NOW — Combat Audio Engine (Module 4)
// - 4-Track Dynamic 80s Guitar-Synth Metal OST + Slow-Mo Pitch + Voice Ducking
// - 30 Polyphonic SFX Events (up to 3 variants × 3 voices via LoadSoundAlias)
// - 4 Sample-Accurate Seamless Machinery Loops (Chopper, Radar, Chainsaw, Propane)
// - 56 Voiceover Clips (Vietnam Sergeant Announcer, 6 Bros, Enemy Radio)
//   with Priority Arbitration, Anti-Spam Cooldowns & Procedural Fallbacks
// ============================================================================

AUDIO_SAMPLE_RATE      :: 22050
SFX_MAX_VARIANTS       :: 3
SFX_VOICES_PER_VARIANT :: 3
MUSIC_GAIN_BOOST       :: f32(1.30) // +30% punchier 80s Guitar-Synth Metal OST
ANNOUNCER_VO_MULT      :: f32(0.80) // -30% vs previous 1.15 so announcer sits cleanly in mix

Sfx_Id :: enum {
	// Weapons (12)
	MG_Shot,
	Shotgun,
	Bazooka,
	Mini_Rocket,
	Sniper,
	Katana,
	Katana_Deflect,
	Knife_Throw,
	Grenade_Bounce,
	Molotov_Smash,
	Turkey_Gobble,
	Airstrike_Whistle,

	// Explosions & Impacts (9)
	Exp_Small,
	Exp_Heavy,
	Tile_Dirt_Break,
	Tile_Wood_Break,
	Tile_Brick_Break,
	Hit_Steel_Ricochet,
	Hit_Flesh,
	Prop_Boulder_Crash,
	Prop_Cage_Break,

	// Tech & Enemies (4)
	Turret_Turn,
	Turret_Fire,
	Sniper_Charge,
	Dog_Bark,

	// UI & Signals (5)
	Menu_Move,
	Menu_Select,
	Alert,
	Checkpoint,
	Siren,
}

Loop_Id :: enum {
	Chopper_Rotor,
	Radar_Hum,
	Chainsaw,
	Propane_Hiss,
}

Music_Track :: enum {
	None,
	Intro,
	Menu,
	Jungle,
	Mountain,
	Refinery,
	Citadel,
	Boss_Evac,
	Victory,
	Story_Briefing,
	Story_Villain,
	Story_Arctic,
	Story_Inferno,
	Story_Finale,
}

Vo_Priority :: enum u8 {
	Enemy              = 1,
	Bro                = 2,
	Announcer          = 3,
	Announcer_Critical = 4,
}

Vo_Id :: enum {
	// Announcer (18)
	Ann_Mission_Start,
	Ann_Checkpoint,
	Ann_Bro_Rescued,
	Ann_Bro_Down,
	Ann_Friendly_Fire,
	Ann_All_Bros_Down,
	Ann_Radar_Alert,
	Ann_Chopper_Inbound,
	Ann_Mission_Accomplished,
	Ann_Double_Kill,
	Ann_Mega_Blast,
	Ann_Airstrike,
	Ann_Bro_Rambro,
	Ann_Bro_Commando,
	Ann_Bro_Brode,
	Ann_Bro_MacBrover,
	Ann_Bro_Ash,
	Ann_Bro_Snibro,
	Ann_Intro_Deploy,
	Ann_Intro_Title,
	Ann_Boss_Guntruck,
	Ann_Boss_Viper,
	Ann_Boss_Tank,
	Ann_Boss_Avalanche,
	Ann_Boss_Barge,
	Ann_Boss_Gunship,
	Ann_Boss_Goliath,
	Ann_Boss_Omega,
	Ann_Boss_Destroyed,
	Ann_Achievement,

	// 6 Bros × 4 lines (24)
	Bro_Rambro_Taunt,
	Bro_Rambro_Special,
	Bro_Rambro_Rescue,
	Bro_Rambro_Death,

	Bro_Commando_Taunt,
	Bro_Commando_Special,
	Bro_Commando_Rescue,
	Bro_Commando_Death,

	Bro_Brode_Taunt,
	Bro_Brode_Special,
	Bro_Brode_Rescue,
	Bro_Brode_Death,

	Bro_MacBrover_Taunt,
	Bro_MacBrover_Special,
	Bro_MacBrover_Rescue,
	Bro_MacBrover_Death,

	Bro_Ash_Taunt,
	Bro_Ash_Special,
	Bro_Ash_Rescue,
	Bro_Ash_Death,

	Bro_Snibro_Taunt,
	Bro_Snibro_Special,
	Bro_Snibro_Rescue,
	Bro_Snibro_Death,

	// Enemy Radio (14)
	En_Suspicious_1,
	En_Suspicious_2,
	En_Alert_1,
	En_Alert_2,
	En_Heavy_1,
	En_Heavy_2,
	En_Fire_1,
	En_Fire_2,
	En_Fire_3,
	En_Kami_1,
	En_Kami_2,
	En_Death_1,
	En_Death_2,
	En_Death_3,
}

Sfx_Spec :: struct {
	prefix:       string,
	variants:     int,
	min_interval: f32,
	vol_mult:     f32,
	pitch_jitter: f32,
}

SFX_SPECS := [Sfx_Id]Sfx_Spec{
	// Weapons
	.MG_Shot            = {"assets/audio/sfx/wpn_mg_shot",           3, 0.032, 0.88, 0.04},
	.Shotgun            = {"assets/audio/sfx/wpn_shotgun",           3, 0.060, 0.96, 0.03},
	.Bazooka            = {"assets/audio/sfx/wpn_bazooka",           3, 0.060, 0.96, 0.03},
	.Mini_Rocket        = {"assets/audio/sfx/wpn_mini_rocket",       3, 0.045, 0.84, 0.06},
	.Sniper             = {"assets/audio/sfx/wpn_sniper",            3, 0.080, 1.00, 0.02},
	.Katana             = {"assets/audio/sfx/wpn_katana",            3, 0.040, 0.86, 0.05},
	.Katana_Deflect     = {"assets/audio/sfx/wpn_katana_deflect",    3, 0.040, 0.95, 0.04},
	.Knife_Throw        = {"assets/audio/sfx/wpn_knife_throw",       3, 0.040, 0.82, 0.05},
	.Grenade_Bounce     = {"assets/audio/sfx/wpn_grenade_bounce",    3, 0.045, 0.78, 0.06},
	.Molotov_Smash      = {"assets/audio/sfx/wpn_molotov_smash",     2, 0.070, 0.94, 0.04},
	.Turkey_Gobble      = {"assets/audio/sfx/wpn_turkey_gobble",     2, 0.120, 0.92, 0.05},
	.Airstrike_Whistle  = {"assets/audio/sfx/wpn_airstrike_whistle", 1, 0.350, 0.95, 0.02},

	// Explosions & Impacts
	.Exp_Small          = {"assets/audio/sfx/exp_small",             3, 0.045, 0.94, 0.05},
	.Exp_Heavy          = {"assets/audio/sfx/exp_heavy",             3, 0.060, 1.00, 0.04},
	.Tile_Dirt_Break    = {"assets/audio/sfx/tile_dirt_break",       3, 0.045, 0.62, 0.07},
	.Tile_Wood_Break    = {"assets/audio/sfx/tile_wood_break",       3, 0.045, 0.68, 0.07},
	.Tile_Brick_Break   = {"assets/audio/sfx/tile_brick_break",      3, 0.045, 0.72, 0.06},
	.Hit_Steel_Ricochet = {"assets/audio/sfx/hit_steel_ricochet",    3, 0.055, 0.66, 0.08},
	.Hit_Flesh          = {"assets/audio/sfx/hit_flesh",             3, 0.045, 0.74, 0.07},
	.Prop_Boulder_Crash = {"assets/audio/sfx/prop_boulder_crash",    2, 0.090, 0.92, 0.04},
	.Prop_Cage_Break    = {"assets/audio/sfx/prop_cage_break",       1, 0.120, 0.96, 0.02},

	// Tech & Enemies
	.Turret_Turn        = {"assets/audio/sfx/tech_turret_turn",      2, 0.250, 0.72, 0.04},
	.Turret_Fire        = {"assets/audio/sfx/tech_turret_fire",      3, 0.050, 0.85, 0.04},
	.Sniper_Charge      = {"assets/audio/sfx/tech_sniper_charge",    1, 0.300, 0.78, 0.03},
	.Dog_Bark           = {"assets/audio/sfx/enemy_dog_bark",        3, 0.250, 0.82, 0.06},

	// UI & Signals
	.Menu_Move          = {"assets/audio/sfx/ui_menu_move",          2, 0.020, 0.72, 0.02},
	.Menu_Select        = {"assets/audio/sfx/ui_menu_select",        1, 0.040, 0.85, 0.00},
	.Alert              = {"assets/audio/sfx/sig_alert_enemy",       2, 0.180, 0.78, 0.05},
	.Checkpoint         = {"assets/audio/sfx/sig_checkpoint_flag",   1, 0.150, 0.92, 0.00},
	.Siren              = {"assets/audio/sfx/sig_evac_siren",        1, 0.400, 0.88, 0.00},
}

LOOP_PATHS := [Loop_Id]string{
	.Chopper_Rotor = "assets/audio/sfx/loop_chopper_rotor_01.wav",
	.Radar_Hum     = "assets/audio/sfx/loop_radar_hum_01.wav",
	.Chainsaw      = "assets/audio/sfx/loop_chainsaw_01.wav",
	.Propane_Hiss  = "assets/audio/sfx/loop_propane_hiss_01.wav",
}

MUSIC_PATHS := [Music_Track]string{
	.None           = "",
	.Intro          = "assets/audio/music/music_intro.wav",
	.Menu           = "assets/audio/music/music_menu.wav",
	.Jungle         = "assets/audio/music/music_jungle.wav",
	.Mountain       = "assets/audio/music/music_mountain.wav",
	.Refinery       = "assets/audio/music/music_refinery.wav",
	.Citadel        = "assets/audio/music/music_citadel.wav",
	.Boss_Evac      = "assets/audio/music/music_boss_evac.wav",
	.Victory        = "assets/audio/music/music_victory.wav",
	.Story_Briefing = "assets/audio/music/music_story_briefing.wav",
	.Story_Villain  = "assets/audio/music/music_story_villain.wav",
	.Story_Arctic   = "assets/audio/music/music_story_arctic.wav",
	.Story_Inferno  = "assets/audio/music/music_story_inferno.wav",
	.Story_Finale   = "assets/audio/music/music_story_finale.wav",
}

VO_PATHS := [Vo_Id]string{
	.Ann_Mission_Start        = "assets/audio/vo/ann_mission_start.wav",
	.Ann_Checkpoint           = "assets/audio/vo/ann_checkpoint.wav",
	.Ann_Bro_Rescued          = "assets/audio/vo/ann_bro_rescued.wav",
	.Ann_Bro_Down             = "assets/audio/vo/ann_bro_down.wav",
	.Ann_Friendly_Fire        = "assets/audio/vo/ann_friendly_fire.wav",
	.Ann_All_Bros_Down        = "assets/audio/vo/ann_all_bros_down.wav",
	.Ann_Radar_Alert          = "assets/audio/vo/ann_radar_alert.wav",
	.Ann_Chopper_Inbound      = "assets/audio/vo/ann_chopper_inbound.wav",
	.Ann_Mission_Accomplished = "assets/audio/vo/ann_mission_accomplished.wav",
	.Ann_Double_Kill          = "assets/audio/vo/ann_double_kill.wav",
	.Ann_Mega_Blast           = "assets/audio/vo/ann_mega_blast.wav",
	.Ann_Airstrike            = "assets/audio/vo/ann_airstrike.wav",
	.Ann_Bro_Rambro           = "assets/audio/vo/ann_bro_rambro.wav",
	.Ann_Bro_Commando         = "assets/audio/vo/ann_bro_commando.wav",
	.Ann_Bro_Brode            = "assets/audio/vo/ann_bro_brode.wav",
	.Ann_Bro_MacBrover        = "assets/audio/vo/ann_bro_macbrover.wav",
	.Ann_Bro_Ash              = "assets/audio/vo/ann_bro_ash.wav",
	.Ann_Bro_Snibro           = "assets/audio/vo/ann_bro_snibro.wav",
	.Ann_Intro_Deploy         = "assets/audio/vo/ann_intro_deploy.wav",
	.Ann_Intro_Title          = "assets/audio/vo/ann_intro_title.wav",
	.Ann_Boss_Guntruck        = "assets/audio/vo/ann_boss_guntruck.wav",
	.Ann_Boss_Viper           = "assets/audio/vo/ann_boss_viper.wav",
	.Ann_Boss_Tank            = "assets/audio/vo/ann_boss_tank.wav",
	.Ann_Boss_Avalanche       = "assets/audio/vo/ann_boss_avalanche.wav",
	.Ann_Boss_Barge           = "assets/audio/vo/ann_boss_barge.wav",
	.Ann_Boss_Gunship         = "assets/audio/vo/ann_boss_gunship.wav",
	.Ann_Boss_Goliath         = "assets/audio/vo/ann_boss_goliath.wav",
	.Ann_Boss_Omega           = "assets/audio/vo/ann_boss_omega.wav",
	.Ann_Boss_Destroyed       = "assets/audio/vo/ann_boss_destroyed.wav",
	.Ann_Achievement          = "assets/audio/vo/ann_achievement.wav",

	.Bro_Rambro_Taunt         = "assets/audio/vo/bro_rambro_taunt.wav",
	.Bro_Rambro_Special       = "assets/audio/vo/bro_rambro_special.wav",
	.Bro_Rambro_Rescue        = "assets/audio/vo/bro_rambro_rescue.wav",
	.Bro_Rambro_Death         = "assets/audio/vo/bro_rambro_death.wav",

	.Bro_Commando_Taunt       = "assets/audio/vo/bro_commando_taunt.wav",
	.Bro_Commando_Special     = "assets/audio/vo/bro_commando_special.wav",
	.Bro_Commando_Rescue      = "assets/audio/vo/bro_commando_rescue.wav",
	.Bro_Commando_Death       = "assets/audio/vo/bro_commando_death.wav",

	.Bro_Brode_Taunt          = "assets/audio/vo/bro_brode_taunt.wav",
	.Bro_Brode_Special        = "assets/audio/vo/bro_brode_special.wav",
	.Bro_Brode_Rescue         = "assets/audio/vo/bro_brode_rescue.wav",
	.Bro_Brode_Death          = "assets/audio/vo/bro_brode_death.wav",

	.Bro_MacBrover_Taunt      = "assets/audio/vo/bro_macbrover_taunt.wav",
	.Bro_MacBrover_Special    = "assets/audio/vo/bro_macbrover_special.wav",
	.Bro_MacBrover_Rescue     = "assets/audio/vo/bro_macbrover_rescue.wav",
	.Bro_MacBrover_Death      = "assets/audio/vo/bro_macbrover_death.wav",

	.Bro_Ash_Taunt            = "assets/audio/vo/bro_ash_taunt.wav",
	.Bro_Ash_Special          = "assets/audio/vo/bro_ash_special.wav",
	.Bro_Ash_Rescue           = "assets/audio/vo/bro_ash_rescue.wav",
	.Bro_Ash_Death            = "assets/audio/vo/bro_ash_death.wav",

	.Bro_Snibro_Taunt         = "assets/audio/vo/bro_snibro_taunt.wav",
	.Bro_Snibro_Special       = "assets/audio/vo/bro_snibro_special.wav",
	.Bro_Snibro_Rescue        = "assets/audio/vo/bro_snibro_rescue.wav",
	.Bro_Snibro_Death         = "assets/audio/vo/bro_snibro_death.wav",

	.En_Suspicious_1          = "assets/audio/vo/en_suspicious_1.wav",
	.En_Suspicious_2          = "assets/audio/vo/en_suspicious_2.wav",
	.En_Alert_1               = "assets/audio/vo/en_alert_1.wav",
	.En_Alert_2               = "assets/audio/vo/en_alert_2.wav",
	.En_Heavy_1               = "assets/audio/vo/en_heavy_1.wav",
	.En_Heavy_2               = "assets/audio/vo/en_heavy_2.wav",
	.En_Fire_1                = "assets/audio/vo/en_fire_1.wav",
	.En_Fire_2                = "assets/audio/vo/en_fire_2.wav",
	.En_Fire_3                = "assets/audio/vo/en_fire_3.wav",
	.En_Kami_1                = "assets/audio/vo/en_kami_1.wav",
	.En_Kami_2                = "assets/audio/vo/en_kami_2.wav",
	.En_Death_1               = "assets/audio/vo/en_death_1.wav",
	.En_Death_2               = "assets/audio/vo/en_death_2.wav",
	.En_Death_3               = "assets/audio/vo/en_death_3.wav",
}

Sfx_Bank :: struct {
	variant_count: int,
	voices:        [SFX_MAX_VARIANTS][SFX_VOICES_PER_VARIANT]rl.Sound,
	next_voice:    [SFX_MAX_VARIANTS]int,
	last_variant:  int,
	last_play_t:   f64,
}

Loop_Channel :: struct {
	loaded:     bool,
	stream:     rl.Music,
	playing:    bool,
	cur_vol:    f32,
	target_vol: f32,
	last_vol:   f32,
	last_pitch: f32,
}

Audio_Engine :: struct {
	initialized:      bool,
	sfx_vol:          f32,
	music_vol:        f32,
	vo_vol:           f32,
	clock:            f64,
	rng:              u64,
	warmup_frames:    int,

	// Polyphonic SFX banks
	sfx:              [Sfx_Id]Sfx_Bank,

	// Seamless machinery loops
	loops:            [Loop_Id]Loop_Channel,

	// 4-Track Dynamic OST + Procedural fallback
	music_streams:    [Music_Track]rl.Music,
	music_loaded:     [Music_Track]bool,
	cur_track:        Music_Track,
	music_last_pitch: f32,
	music_last_vol:   f32,
	fallback_music:   rl.Sound,
	use_fallback_m:   bool,
	music_duck:       f32, // 0..1 ducking multiplier while VO speaks
	music_fade:       f32, // 0..1 screen fade (fades out on Mission_Failed)

	// Dedicated Voiceover Channel (56 clips)
	vo_sounds:        [Vo_Id]rl.Sound,
	vo_loaded:        [Vo_Id]bool,
	main_vo_active:   bool,
	main_vo_id:       Vo_Id,
	main_vo_prio:     Vo_Priority,
	enemy_vo_active:  bool,
	enemy_vo_id:      Vo_Id,

	// Story Cutscene Dual-Voice Channel (23 clips: Monster Announcer + Cyborg General Ironclaw)
	story_beat_sounds: [STORY_SCENE_COUNT][STORY_BEATS_PER_SCENE]rl.Sound,
	story_beat_loaded: [STORY_SCENE_COUNT][STORY_BEATS_PER_SCENE]bool,
	story_beat_dur:    [STORY_SCENE_COUNT][STORY_BEATS_PER_SCENE]f32,
	story_vo_active:   bool,
	story_vo_scene:    i32,
	story_vo_beat:     i32,

	// Anti-spam cooldown timers
	last_enemy_vo_t:  f64,
	last_bro_spec_t:  f64,
	last_multikill_t: f64,
	last_death_vo_t:  f64,
}

g_audio: Audio_Engine

// ============================================================================
// Lifecycle: Init & Leak-Free Shutdown
// ============================================================================

audio_init :: proc(sfx_vol: f32 = 0.72, music_vol: f32 = 0.35, vo_vol: f32 = 0.90) {
	rl.InitAudioDevice()
	if !rl.IsAudioDeviceReady() { return }

	// Generous 16384-frame stream buffer (~341ms @ 48kHz) prevents underrun glitches during OS/GPU hiccups
	rl.SetAudioStreamBufferSizeDefault(16384)

	g_audio = Audio_Engine{
		initialized      = true,
		sfx_vol          = clamp(sfx_vol, 0.0, 1.0),
		music_vol        = clamp(music_vol, 0.0, 1.0),
		vo_vol           = clamp(vo_vol, 0.0, 1.0),
		rng              = 0xB40C41751985,
		music_duck       = 1.0,
		music_fade       = 1.0,
		cur_track        = .None,
		music_last_pitch = 1.0,
		music_last_vol   = -1.0,
	}

	// 1. Load SFX Variant Pools + Polyphony Aliases
	for id in Sfx_Id {
		spec := SFX_SPECS[id]
		bank := &g_audio.sfx[id]
		bank.last_variant = -1
		bank.last_play_t = -10.0

		loaded_cnt := 0
		max_v := min(spec.variants, SFX_MAX_VARIANTS)
		for v in 0 ..< max_v {
			path := fmt.tprintf("%s_%02d.wav", spec.prefix, v + 1)
			if os.exists(path) {
				base := rl.LoadSound(fmt.ctprintf("%s", path))
				if rl.IsSoundValid(base) {
					bank.voices[loaded_cnt][0] = base
					for a in 1 ..< SFX_VOICES_PER_VARIANT {
						bank.voices[loaded_cnt][a] = rl.LoadSoundAlias(base)
					}
					loaded_cnt += 1
				}
			}
		}

		// Procedural fallback if WAVs are absent
		if loaded_cnt == 0 {
			base := synth_sfx(id)
			bank.voices[0][0] = base
			for a in 1 ..< SFX_VOICES_PER_VARIANT {
				bank.voices[0][a] = rl.LoadSoundAlias(base)
			}
			loaded_cnt = 1
		}
		bank.variant_count = loaded_cnt
	}

	// 2. Load Seamless Machinery Loops as Looping Music Streams
	for lid in Loop_Id {
		path := LOOP_PATHS[lid]
		if os.exists(path) {
			m := rl.LoadMusicStream(fmt.ctprintf("%s", path))
			if rl.IsMusicValid(m) {
				m.looping = true
				g_audio.loops[lid] = Loop_Channel{
					loaded     = true,
					stream     = m,
					last_vol   = -1.0,
					last_pitch = 1.0,
				}
			}
		}
	}

	// 3. Load 4 Dynamic Music Tracks (started cleanly after first rendered frame, never mid-init!)
	any_music := false
	for tr in Music_Track {
		if tr == .None { continue }
		path := MUSIC_PATHS[tr]
		if len(path) > 0 && os.exists(path) {
			m := rl.LoadMusicStream(fmt.ctprintf("%s", path))
			if rl.IsMusicValid(m) {
				m.looping = (tr != .Victory)
				g_audio.music_streams[tr] = m
				g_audio.music_loaded[tr] = true
				any_music = true
			}
		}
	}
	if !any_music {
		g_audio.fallback_music = synth_80s_action_loop()
		g_audio.use_fallback_m = true
	}

	// 4. Load All 56 Voiceover Clips + 23 Story Cutscene Dual-Voice Clips
	for vid in Vo_Id {
		path := VO_PATHS[vid]
		if os.exists(path) {
			snd := rl.LoadSound(fmt.ctprintf("%s", path))
			if rl.IsSoundValid(snd) {
				g_audio.vo_sounds[vid] = snd
				g_audio.vo_loaded[vid] = true
			}
		}
	}
	// Preload all 123 exact per-beat story dialogue WAVs (41 scenes x 3 beats) with exact durations!
	for si in i32(0) ..< STORY_SCENE_COUNT {
		for bi in i32(0) ..< STORY_BEATS_PER_SCENE {
			path := fmt.tprintf("assets/audio/vo/story/s%02d_b%d.wav", si, bi)
			if os.exists(path) {
				wave := rl.LoadWave(fmt.ctprintf("%s", path))
				if wave.frameCount > 0 && wave.sampleRate > 0 {
					dur := f32(wave.frameCount) / f32(wave.sampleRate)
					snd := rl.LoadSoundFromWave(wave)
					rl.UnloadWave(wave)
					if rl.IsSoundValid(snd) {
						g_audio.story_beat_sounds[si][bi] = snd
						g_audio.story_beat_loaded[si][bi] = true
						g_audio.story_beat_dur[si][bi]    = dur
					}
				} else {
					rl.UnloadWave(wave)
				}
			}
		}
	}
}

audio_shutdown :: proc() {
	if !g_audio.initialized { return }

	// Unload SFX aliases BEFORE their base sounds (critical for 0 leaks!)
	for id in Sfx_Id {
		bank := &g_audio.sfx[id]
		for v in 0 ..< bank.variant_count {
			for a in 1 ..< SFX_VOICES_PER_VARIANT {
				if rl.IsSoundValid(bank.voices[v][a]) {
					rl.StopSound(bank.voices[v][a])
					rl.UnloadSoundAlias(bank.voices[v][a])
				}
			}
			if rl.IsSoundValid(bank.voices[v][0]) {
				rl.StopSound(bank.voices[v][0])
				rl.UnloadSound(bank.voices[v][0])
			}
		}
	}

	// Unload seamless loops
	for lid in Loop_Id {
		ch := &g_audio.loops[lid]
		if ch.loaded {
			rl.StopMusicStream(ch.stream)
			rl.UnloadMusicStream(ch.stream)
			ch.loaded = false
		}
	}

	// Unload 4 music streams or fallback
	for tr in Music_Track {
		if g_audio.music_loaded[tr] {
			rl.StopMusicStream(g_audio.music_streams[tr])
			rl.UnloadMusicStream(g_audio.music_streams[tr])
			g_audio.music_loaded[tr] = false
		}
	}
	if g_audio.use_fallback_m {
		rl.UnloadSound(g_audio.fallback_music)
	}

	// Unload voiceover clips
	for vid in Vo_Id {
		if g_audio.vo_loaded[vid] {
			rl.StopSound(g_audio.vo_sounds[vid])
			rl.UnloadSound(g_audio.vo_sounds[vid])
			g_audio.vo_loaded[vid] = false
		}
	}
	for si in i32(0) ..< STORY_SCENE_COUNT {
		for bi in i32(0) ..< STORY_BEATS_PER_SCENE {
			if g_audio.story_beat_loaded[si][bi] {
				rl.StopSound(g_audio.story_beat_sounds[si][bi])
				rl.UnloadSound(g_audio.story_beat_sounds[si][bi])
				g_audio.story_beat_loaded[si][bi] = false
				g_audio.story_beat_dur[si][bi] = 0
			}
		}
	}

	rl.CloseAudioDevice()
	g_audio.initialized = false
}

// ============================================================================
// Dynamic Music, Loop Automation & Voice Ducking Frame Sync
// ============================================================================

audio_set_music_track :: proc(track: Music_Track) {
	if !g_audio.initialized || g_audio.use_fallback_m { return }
	if track == g_audio.cur_track { return }

	if g_audio.cur_track != .None && g_audio.music_loaded[g_audio.cur_track] {
		rl.StopMusicStream(g_audio.music_streams[g_audio.cur_track])
	}

	g_audio.cur_track = track
	if track != .None && g_audio.music_loaded[track] {
		m := &g_audio.music_streams[track]
		m.looping = (track != .Victory)
		// Clean stop (rewinds decoder to 0 & clears ring buffer), start, then immediately refill buffer!
		rl.StopMusicStream(m^)
		vol := clamp(g_audio.music_vol * MUSIC_GAIN_BOOST * g_audio.music_duck * g_audio.music_fade, 0.0, 1.0)
		g_audio.music_last_pitch = 1.0
		g_audio.music_last_vol = vol
		rl.SetMusicPitch(m^, 1.0)
		rl.SetMusicVolume(m^, vol)
		rl.PlayMusicStream(m^)
		rl.UpdateMusicStream(m^)
	}
}

audio_sync_game_state :: proc(g: ^Game_State, real_dt: f32) {
	if !g_audio.initialized { return }
	dt := clamp(real_dt, 0.0001, 0.05)
	g_audio.clock += f64(dt)

	// Wait 2 rendered frames after window creation so Windows/GPU fullscreen flip completes before streaming music
	if g_audio.warmup_frames < 2 {
		g_audio.warmup_frames += 1
		return
	}

	// 1. Track voice playback status & compute music ducking target
	if g_audio.main_vo_active {
		if !g_audio.vo_loaded[g_audio.main_vo_id] || !rl.IsSoundPlaying(g_audio.vo_sounds[g_audio.main_vo_id]) {
			g_audio.main_vo_active = false
		}
	}
	if g_audio.enemy_vo_active {
		if !g_audio.vo_loaded[g_audio.enemy_vo_id] || !rl.IsSoundPlaying(g_audio.vo_sounds[g_audio.enemy_vo_id]) {
			g_audio.enemy_vo_active = false
		}
	}
	if g_audio.story_vo_active {
		si := g_audio.story_vo_scene
		bi := g_audio.story_vo_beat
		if si < 0 || si >= STORY_SCENE_COUNT || bi < 0 || bi >= STORY_BEATS_PER_SCENE ||
			!g_audio.story_beat_loaded[si][bi] || !rl.IsSoundPlaying(g_audio.story_beat_sounds[si][bi]) {
			g_audio.story_vo_active = false
		}
	}

	duck_target: f32 = 1.0
	if g_audio.story_vo_active {
		duck_target = 0.44
	} else if g_audio.main_vo_active {
		if g_audio.main_vo_prio >= .Announcer {
			duck_target = 0.50
		} else {
			duck_target = 0.65
		}
	} else if g_audio.enemy_vo_active {
		duck_target = 0.80
	}
	if g.screen == .Paused {
		duck_target *= 0.48
	}

	duck_rate: f32 = 14.0 if duck_target < g_audio.music_duck else 3.2
	g_audio.music_duck += (duck_target - g_audio.music_duck) * min(1.0, dt * duck_rate)

	// 2. Select appropriate Music_Track for current game state
	desired_track := Music_Track.Menu
	fade_target: f32 = 1.0

	switch g.screen {
	case .Intro_Preview:
		desired_track = .Intro
	case .Story_Cutscene:
		desired_track = STORY_SCENES[clamp(g.story.scene_idx, 0, i32(STORY_SCENE_COUNT - 1))].music
	case .Main_Menu, .Solo_Select, .Coop_Lobby, .Controls_Help, .Options, .Codex:
		desired_track = .Menu
	case .Mission_Complete:
		desired_track = .Victory
	case .Mission_Failed:
		desired_track = g_audio.cur_track
		fade_target = 0.12
	case .Playing, .Paused:
		if g.chopper.departing {
			desired_track = .Victory
		} else if (g.boss.active && g.boss.engaged && !g.boss.defeated) || g.chopper.summoned || g.world.core_dead {
			desired_track = .Boss_Evac
		} else {
			switch g.world.biome {
			case .Jungle:   desired_track = .Jungle
			case .Mountain: desired_track = .Mountain
			case .Refinery: desired_track = .Refinery
			case .Citadel:  desired_track = .Citadel
			}
		}
	}

	g_audio.music_fade += (fade_target - g_audio.music_fade) * min(1.0, dt * 3.5)
	if desired_track != g_audio.cur_track && desired_track != .None {
		audio_set_music_track(desired_track)
	}

	// 3. Update active music stream + cached pitch/volume (avoid resetting miniaudio resampler every frame!)
	ts: f32 = g.time_scale if g.screen == .Playing else 1.0
	if g_audio.use_fallback_m {
		rl.SetSoundPitch(g_audio.fallback_music, clamp(ts, 0.58, 1.0))
		rl.SetSoundVolume(g_audio.fallback_music, clamp(g_audio.music_vol * MUSIC_GAIN_BOOST * g_audio.music_duck * g_audio.music_fade, 0.0, 1.0))
		if !rl.IsSoundPlaying(g_audio.fallback_music) {
			rl.PlaySound(g_audio.fallback_music)
		}
	} else if g_audio.cur_track != .None && g_audio.music_loaded[g_audio.cur_track] {
		m := g_audio.music_streams[g_audio.cur_track]
		rl.UpdateMusicStream(m)
		pitch: f32 = 1.0
		if g_audio.cur_track == .Jungle || g_audio.cur_track == .Mountain || g_audio.cur_track == .Refinery || g_audio.cur_track == .Citadel || g_audio.cur_track == .Boss_Evac {
			pitch = clamp(ts, 0.56, 1.0)
		}
		if math.abs(pitch - g_audio.music_last_pitch) > 0.002 {
			rl.SetMusicPitch(m, pitch)
			g_audio.music_last_pitch = pitch
		}
		vol := clamp(g_audio.music_vol * MUSIC_GAIN_BOOST * g_audio.music_duck * g_audio.music_fade, 0.0, 1.0)
		if math.abs(vol - g_audio.music_last_vol) > 0.002 {
			rl.SetMusicVolume(m, vol)
			g_audio.music_last_vol = vol
		}
	}

	// 4. Compute dynamic targets for all 4 Seamless Machinery Loops
	chopper_target: f32 = 0.0
	radar_target: f32 = 0.0
	chainsaw_target: f32 = 0.0
	propane_target: f32 = 0.0

	if g.screen == .Intro_Preview {
		if g.intro.chopper_active && !g.intro.title_slammed {
			chopper_target = 0.42
		}
	} else if g.screen == .Playing {
		cam := g.cam.pos

		// Huey Evacuation Chopper or Apocalypse Gunship rotor loop
		if g.chopper.active {
			d := math.hypot(g.chopper.pos.x - cam.x, g.chopper.pos.y - cam.y)
			chopper_target = max(chopper_target, clamp(1.0 - d / 1350.0, 0.14, 1.0) * 0.56)
		}
		if g.boss.active && g.boss.engaged && !g.boss.defeated && (g.boss.kind == .Apocalypse_Gunship || g.boss.kind == .Viper_Chopper) {
			d := math.hypot(g.boss.pos.x - cam.x, g.boss.pos.y - cam.y)
			chopper_target = max(chopper_target, clamp(1.0 - d / 1100.0, 0.18, 1.0) * 0.52)
		}

		// Radar Core hum + proximity announcer callout (once per mission)
		if g.world.has_core_obj && !g.world.core_dead {
			d := math.hypot(g.world.objective_x - cam.x, g.world.objective_y - cam.y)
			if d < 720.0 {
				radar_target = clamp(1.0 - d / 720.0, 0.0, 1.0) * 0.44
			}
			if !g.world.radar_vo_played && d < 560.0 {
				g.world.radar_vo_played = true
				audio_play_vo(.Ann_Radar_Alert, .Announcer)
			}
		}

		// Ash Brolliams chainsaw revving loop
		for slot in 0 ..< MAX_PLAYERS {
			pl := &g.players[slot]
			if pl.active && pl.alive && pl.bro == .Ash && pl.melee_timer > 0 {
				chainsaw_target = 0.78
				break
			}
		}

		// Flying ignited Propane Rocket loop
		best_prop_d: f32 = 99999.0
		for i in 0 ..< MAX_PROPS {
			p := &g.props[i]
			if p.active && p.kind == .Propane_Blue && p.ignited {
				d := math.hypot(p.pos.x - cam.x, p.pos.y - cam.y)
				if d < best_prop_d { best_prop_d = d }
			}
		}
		if best_prop_d < 900.0 {
			propane_target = clamp(1.0 - best_prop_d / 900.0, 0.12, 1.0) * 0.65
		}
	}

	g_audio.loops[.Chopper_Rotor].target_vol = chopper_target
	g_audio.loops[.Radar_Hum].target_vol     = radar_target
	g_audio.loops[.Chainsaw].target_vol      = chainsaw_target
	g_audio.loops[.Propane_Hiss].target_vol  = propane_target

	for lid in Loop_Id {
		ch := &g_audio.loops[lid]
		if !ch.loaded { continue }
		fade_spd: f32 = 14.0 if (lid == .Chainsaw || lid == .Propane_Hiss) else 3.5
		ch.cur_vol += (ch.target_vol - ch.cur_vol) * min(1.0, dt * fade_spd)

		if ch.cur_vol > 0.008 {
			vol := clamp(ch.cur_vol * g_audio.sfx_vol, 0.0, 1.0)
			lpitch := clamp(ts, 0.60, 1.0)
			if !ch.playing {
				rl.StopMusicStream(ch.stream)
				rl.SetMusicPitch(ch.stream, lpitch)
				rl.SetMusicVolume(ch.stream, vol)
				rl.PlayMusicStream(ch.stream)
				rl.UpdateMusicStream(ch.stream)
				ch.last_pitch = lpitch
				ch.last_vol = vol
				ch.playing = true
			} else {
				rl.UpdateMusicStream(ch.stream)
				if math.abs(lpitch - ch.last_pitch) > 0.002 {
					rl.SetMusicPitch(ch.stream, lpitch)
					ch.last_pitch = lpitch
				}
				if math.abs(vol - ch.last_vol) > 0.002 {
					rl.SetMusicVolume(ch.stream, vol)
					ch.last_vol = vol
				}
			}
		} else if ch.playing {
			ch.cur_vol = 0
			ch.last_vol = -1.0
			rl.StopMusicStream(ch.stream)
			ch.playing = false
		}
	}
}

// ============================================================================
// Polyphonic SFX Playback
// ============================================================================

audio_pos_attenuation :: proc(g: ^Game_State, pos: Vec2, max_dist: f32 = 1050.0) -> f32 {
	if g == nil { return 1.0 }
	d := math.hypot(pos.x - g.cam.pos.x, pos.y - g.cam.pos.y)
	if d >= max_dist { return 0.0 }
	if d <= 260.0 { return 1.0 }
	return clamp(1.0 - (d - 260.0) / (max_dist - 260.0), 0.12, 1.0)
}

audio_play :: proc(id: Sfx_Id, pitch: f32 = 1.0, vol_scale: f32 = 1.0) {
	if !g_audio.initialized || vol_scale <= 0.01 { return }
	spec := SFX_SPECS[id]
	bank := &g_audio.sfx[id]
	if bank.variant_count <= 0 { return }

	// Rate-limit dense events (tile destruction cascades, simultaneous hits)
	if spec.min_interval > 0 && (g_audio.clock - bank.last_play_t) < f64(spec.min_interval) {
		return
	}
	bank.last_play_t = g_audio.clock

	// Pick variant without repeating previous variant when multiple exist
	v := 0
	if bank.variant_count > 1 {
		cand := int(rng_next(&g_audio.rng) % u64(bank.variant_count))
		if cand == bank.last_variant {
			cand = (cand + 1) % bank.variant_count
		}
		v = cand
	}
	bank.last_variant = v

	// Grab a free polyphony voice (or round-robin steal oldest voice)
	voice_idx := bank.next_voice[v]
	for k in 0 ..< SFX_VOICES_PER_VARIANT {
		idx := (bank.next_voice[v] + k) % SFX_VOICES_PER_VARIANT
		if !rl.IsSoundPlaying(bank.voices[v][idx]) {
			voice_idx = idx
			break
		}
	}
	bank.next_voice[v] = (voice_idx + 1) % SFX_VOICES_PER_VARIANT

	snd := bank.voices[v][voice_idx]
	jitter: f32 = 0.0
	if spec.pitch_jitter > 0 {
		jitter = rng_range(&g_audio.rng, -spec.pitch_jitter, spec.pitch_jitter)
	}
	rl.SetSoundPitch(snd, clamp(pitch + jitter, 0.45, 2.0))
	rl.SetSoundVolume(snd, clamp(g_audio.sfx_vol * spec.vol_mult * vol_scale, 0.0, 1.0))
	rl.PlaySound(snd)
}

audio_play_at :: proc(g: ^Game_State, pos: Vec2, id: Sfx_Id, pitch: f32 = 1.0, vol_scale: f32 = 1.0, max_dist: f32 = 1050.0) {
	atten := audio_pos_attenuation(g, pos, max_dist)
	if atten <= 0.02 { return }
	audio_play(id, pitch, vol_scale * atten)
}

// ============================================================================
// Voiceover Channel & Game Event Helpers
// ============================================================================

audio_play_vo :: proc(id: Vo_Id, prio: Vo_Priority, vol_scale: f32 = 1.0) -> bool {
	if !g_audio.initialized || !g_audio.vo_loaded[id] { return false }

	// Enemy radio uses separate low-priority channel & never talks over Announcer
	if prio == .Enemy {
		if g_audio.main_vo_active && g_audio.main_vo_prio >= .Announcer { return false }
		if g_audio.enemy_vo_active {
			if rl.IsSoundPlaying(g_audio.vo_sounds[g_audio.enemy_vo_id]) { return false }
			g_audio.enemy_vo_active = false
		}
		if g_audio.clock - g_audio.last_enemy_vo_t < 2.2 { return false }
		g_audio.last_enemy_vo_t = g_audio.clock
		g_audio.enemy_vo_id = id
		g_audio.enemy_vo_active = true
		snd := g_audio.vo_sounds[id]
		rl.SetSoundPitch(snd, 1.0)
		rl.SetSoundVolume(snd, clamp(g_audio.vo_vol * 0.72 * vol_scale, 0.0, 1.0))
		rl.PlaySound(snd)
		return true
	}

	// Main Voice Channel (Bros & Announcer)
	if g_audio.main_vo_active {
		if !rl.IsSoundPlaying(g_audio.vo_sounds[g_audio.main_vo_id]) {
			g_audio.main_vo_active = false
		} else {
			// Only interrupt if higher priority, or both are Critical Announcer
			can_interrupt := (prio > g_audio.main_vo_prio) || (prio == .Announcer_Critical)
			if !can_interrupt { return false }
			rl.StopSound(g_audio.vo_sounds[g_audio.main_vo_id])
		}
	}

	// Silence enemy chatter when Announcer yells
	if prio >= .Announcer && g_audio.enemy_vo_active {
		rl.StopSound(g_audio.vo_sounds[g_audio.enemy_vo_id])
		g_audio.enemy_vo_active = false
	}

	g_audio.main_vo_id = id
	g_audio.main_vo_prio = prio
	g_audio.main_vo_active = true

	vol_mult: f32 = ANNOUNCER_VO_MULT if prio >= .Announcer else 0.95
	snd := g_audio.vo_sounds[id]
	rl.SetSoundPitch(snd, 1.0)
	rl.SetSoundVolume(snd, clamp(g_audio.vo_vol * vol_mult * vol_scale, 0.0, 1.0))
	rl.PlaySound(snd)
	return true
}

audio_set_volumes :: proc(sfx_vol, music_vol, vo_vol: f32) {
	g_audio.sfx_vol   = clamp(sfx_vol, 0.0, 1.0)
	g_audio.music_vol = clamp(music_vol, 0.0, 1.0)
	g_audio.vo_vol    = clamp(vo_vol, 0.0, 1.0)
	g_audio.music_last_vol = -1.0 // Force immediate stream volume update
}

@(private="file")
g_audio_bg_muted: bool

audio_set_background_muted :: proc(muted: bool) {
	if !g_audio.initialized { return }
	if g_audio_bg_muted == muted { return }
	g_audio_bg_muted = muted
	rl.SetMasterVolume(0.0 if muted else 1.0)
}

audio_boss_vo_id :: proc(kind: Boss_Kind) -> (Vo_Id, bool) {
	switch kind {
	case .Jungle_Guntruck:    return .Ann_Boss_Guntruck, true
	case .Viper_Chopper:      return .Ann_Boss_Viper, true
	case .Ironclad_Tank:      return .Ann_Boss_Tank, true
	case .Avalanche_Mech:     return .Ann_Boss_Avalanche, true
	case .Flame_Barge:        return .Ann_Boss_Barge, true
	case .Apocalypse_Gunship: return .Ann_Boss_Gunship, true
	case .Goliath_Railcannon: return .Ann_Boss_Goliath, true
	case .Omega_Mech:         return .Ann_Boss_Omega, true
	case .None:               return .Ann_Mission_Start, false
	}
	return .Ann_Mission_Start, false
}

audio_play_boss_engage :: proc(kind: Boss_Kind) {
	if vid, ok := audio_boss_vo_id(kind); ok {
		audio_play_vo(vid, .Announcer_Critical)
	}
}

audio_play_boss_destroyed :: proc() {
	audio_play_vo(.Ann_Boss_Destroyed, .Announcer_Critical)
}

audio_bro_announcer_id :: proc(bro: Bro_Kind) -> Vo_Id {
	switch bro {
	case .Rambro:    return .Ann_Bro_Rambro
	case .Commando:  return .Ann_Bro_Commando
	case .Brode:     return .Ann_Bro_Brode
	case .MacBrover: return .Ann_Bro_MacBrover
	case .Ash:       return .Ann_Bro_Ash
	case .Snibro:    return .Ann_Bro_Snibro
	}
	return .Ann_Bro_Rambro
}

audio_play_bro_taunt :: proc(bro: Bro_Kind) {
	switch bro {
	case .Rambro:    audio_play_vo(.Bro_Rambro_Taunt, .Bro)
	case .Commando:  audio_play_vo(.Bro_Commando_Taunt, .Bro)
	case .Brode:     audio_play_vo(.Bro_Brode_Taunt, .Bro)
	case .MacBrover: audio_play_vo(.Bro_MacBrover_Taunt, .Bro)
	case .Ash:       audio_play_vo(.Bro_Ash_Taunt, .Bro)
	case .Snibro:    audio_play_vo(.Bro_Snibro_Taunt, .Bro)
	}
}

audio_play_bro_special :: proc(bro: Bro_Kind) {
	if !g_audio.initialized { return }
	if g_audio.clock - g_audio.last_bro_spec_t < 3.2 { return }
	ok := false
	switch bro {
	case .Rambro:    ok = audio_play_vo(.Bro_Rambro_Special, .Bro)
	case .Commando:  ok = audio_play_vo(.Bro_Commando_Special, .Bro)
	case .Brode:     ok = audio_play_vo(.Bro_Brode_Special, .Bro)
	case .MacBrover: ok = audio_play_vo(.Bro_MacBrover_Special, .Bro)
	case .Ash:       ok = audio_play_vo(.Bro_Ash_Special, .Bro)
	case .Snibro:    ok = audio_play_vo(.Bro_Snibro_Special, .Bro)
	}
	if ok { g_audio.last_bro_spec_t = g_audio.clock }
}

audio_play_bro_rescue :: proc(bro: Bro_Kind, prefer_announcer: bool = false) {
	if !g_audio.initialized { return }
	if prefer_announcer {
		r := rng_next(&g_audio.rng) % 3
		if r == 0 {
			if audio_play_vo(.Ann_Bro_Rescued, .Announcer) { return }
		} else if r == 1 {
			if audio_play_vo(audio_bro_announcer_id(bro), .Announcer) { return }
		}
	} else {
		if (rng_next(&g_audio.rng) % 2) == 0 {
			if audio_play_vo(audio_bro_announcer_id(bro), .Announcer) { return }
		}
	}
	switch bro {
	case .Rambro:    audio_play_vo(.Bro_Rambro_Rescue, .Bro)
	case .Commando:  audio_play_vo(.Bro_Commando_Rescue, .Bro)
	case .Brode:     audio_play_vo(.Bro_Brode_Rescue, .Bro)
	case .MacBrover: audio_play_vo(.Bro_MacBrover_Rescue, .Bro)
	case .Ash:       audio_play_vo(.Bro_Ash_Rescue, .Bro)
	case .Snibro:    audio_play_vo(.Bro_Snibro_Rescue, .Bro)
	}
}

audio_play_bro_death :: proc(bro: Bro_Kind, friendly_fire: bool) {
	if !g_audio.initialized { return }
	if friendly_fire {
		audio_play_vo(.Ann_Friendly_Fire, .Announcer)
		return
	}
	if g_audio.clock - g_audio.last_death_vo_t < 1.2 { return }
	g_audio.last_death_vo_t = g_audio.clock
	if (rng_next(&g_audio.rng) % 2) == 0 {
		if audio_play_vo(.Ann_Bro_Down, .Announcer) { return }
	}
	switch bro {
	case .Rambro:    audio_play_vo(.Bro_Rambro_Death, .Bro)
	case .Commando:  audio_play_vo(.Bro_Commando_Death, .Bro)
	case .Brode:     audio_play_vo(.Bro_Brode_Death, .Bro)
	case .MacBrover: audio_play_vo(.Bro_MacBrover_Death, .Bro)
	case .Ash:       audio_play_vo(.Bro_Ash_Death, .Bro)
	case .Snibro:    audio_play_vo(.Bro_Snibro_Death, .Bro)
	}
}

audio_play_multikill :: proc(killed_count: int) {
	if !g_audio.initialized || killed_count < 2 { return }
	if g_audio.clock - g_audio.last_multikill_t < 5.5 { return }
	ok := false
	if killed_count >= 3 {
		ok = audio_play_vo(.Ann_Mega_Blast, .Announcer)
	} else {
		ok = audio_play_vo(.Ann_Double_Kill, .Announcer)
	}
	if ok { g_audio.last_multikill_t = g_audio.clock }
}

audio_play_enemy_vo :: proc(g: ^Game_State, pos: Vec2, kind: Enemy_Kind, event: enum { Suspicious, Alert, Heavy_Fire, Fire_Panic, Death }) {
	if !g_audio.initialized { return }
	if kind == .Dog || kind == .Turret { return }
	atten := audio_pos_attenuation(g, pos, 820.0)
	if atten <= 0.15 { return }

	vid: Vo_Id
	switch event {
	case .Suspicious:
		vid = .En_Suspicious_1 if (rng_next(&g_audio.rng) % 2 == 0) else .En_Suspicious_2
	case .Alert:
		if kind == .Kamikaze {
			vid = .En_Kami_1 if (rng_next(&g_audio.rng) % 2 == 0) else .En_Kami_2
		} else if kind == .Heavy {
			vid = .En_Heavy_1 if (rng_next(&g_audio.rng) % 2 == 0) else .En_Heavy_2
		} else {
			vid = .En_Alert_1 if (rng_next(&g_audio.rng) % 2 == 0) else .En_Alert_2
		}
	case .Heavy_Fire:
		vid = .En_Heavy_1 if (rng_next(&g_audio.rng) % 2 == 0) else .En_Heavy_2
	case .Fire_Panic:
		r := rng_next(&g_audio.rng) % 3
		vid = .En_Fire_1 if r == 0 else (.En_Fire_2 if r == 1 else .En_Fire_3)
	case .Death:
		// Don't talk on every single mook death
		if (rng_next(&g_audio.rng) % 100) >= 38 { return }
		r := rng_next(&g_audio.rng) % 3
		vid = .En_Death_1 if r == 0 else (.En_Death_2 if r == 1 else .En_Death_3)
	}
	audio_play_vo(vid, .Enemy, atten)
}

audio_on_mission_start :: proc() {
	if !g_audio.initialized { return }
	g_audio.last_enemy_vo_t = -10.0
	g_audio.last_bro_spec_t = -10.0
	g_audio.last_multikill_t = -10.0
	g_audio.last_death_vo_t = -10.0
	g_audio.music_fade = 1.0
	audio_set_music_track(.Jungle)
	audio_play_vo(.Ann_Mission_Start, .Announcer_Critical)
}

// ============================================================================
// Procedural Fallbacks (if WAV assets are missing on disk)
// ============================================================================

@(private="file")
make_sound_from_samples :: proc(samples: []i16) -> rl.Sound {
	wave := rl.Wave{
		frameCount = u32(len(samples)),
		sampleRate = AUDIO_SAMPLE_RATE,
		sampleSize = 16,
		channels   = 1,
		data       = raw_data(samples),
	}
	return rl.LoadSoundFromWave(wave)
}

@(private="file")
synth_sfx :: proc(id: Sfx_Id) -> rl.Sound {
	dur: f32 = 0.20
	switch id {
	case .MG_Shot, .Turret_Fire:                                       dur = 0.12
	case .Shotgun:                                                     dur = 0.26
	case .Bazooka, .Mini_Rocket:                                       dur = 0.36
	case .Sniper:                                                      dur = 0.28
	case .Katana, .Knife_Throw:                                        dur = 0.15
	case .Katana_Deflect, .Hit_Steel_Ricochet:                         dur = 0.22
	case .Exp_Small, .Molotov_Smash:                                   dur = 0.50
	case .Exp_Heavy, .Prop_Boulder_Crash:                              dur = 0.72
	case .Grenade_Bounce, .Tile_Dirt_Break, .Tile_Wood_Break, .Tile_Brick_Break, .Hit_Flesh: dur = 0.11
	case .Turkey_Gobble, .Dog_Bark, .Turret_Turn, .Sniper_Charge:      dur = 0.28
	case .Airstrike_Whistle, .Siren:                                   dur = 0.75
	case .Prop_Cage_Break, .Checkpoint:                                dur = 0.45
	case .Alert:                                                       dur = 0.18
	case .Menu_Move:                                                   dur = 0.05
	case .Menu_Select:                                                 dur = 0.14
	}

	n := int(f32(AUDIO_SAMPLE_RATE) * dur)
	buf := make([]i16, n)
	defer delete(buf)

	seed: u64 = u64(id) * 918273 + 12345
	phase: f32 = 0
	lp: f32 = 0

	for i in 0 ..< n {
		t := f32(i) / f32(AUDIO_SAMPLE_RATE)
		u := f32(i) / f32(max(n, 1))
		noise := rng_f32(&seed) * 2.0 - 1.0
		val: f32 = 0

		switch id {
		case .MG_Shot, .Turret_Fire:
			env := math.pow(1.0 - u, 2.2)
			f := 210.0 * (1.0 - u * 0.7)
			phase += f / f32(AUDIO_SAMPLE_RATE)
			val = (noise * 0.75 + math.sin(phase * math.TAU) * 0.5) * env

		case .Shotgun:
			env := math.pow(1.0 - u, 1.8)
			lp = lp * 0.68 + noise * 0.32
			f := 130.0 * (1.0 - u * 0.75)
			phase += f / f32(AUDIO_SAMPLE_RATE)
			val = (lp * 1.4 + math.sin(phase * math.TAU) * 0.65) * env

		case .Bazooka, .Mini_Rocket:
			env := math.sin(min(1.0, u * 6.0) * math.PI * 0.5) * math.pow(1.0 - u, 1.4)
			lp = lp * 0.84 + noise * 0.16
			f := 145.0 * (1.0 - u * 0.6)
			phase += f / f32(AUDIO_SAMPLE_RATE)
			val = (lp * 1.8 + math.sin(phase * math.TAU) * 0.45) * env

		case .Sniper:
			env := math.pow(1.0 - u, 2.4)
			f := 520.0 * math.pow(0.18, u)
			phase += f / f32(AUDIO_SAMPLE_RATE)
			val = (noise * 0.65 + math.sin(phase * math.TAU) * 0.75) * env

		case .Katana, .Knife_Throw:
			env := math.pow(1.0 - u, 1.6)
			f := 920.0 + u * 640.0
			phase += f / f32(AUDIO_SAMPLE_RATE)
			val = (math.sin(phase * math.TAU) * 0.55 + noise * 0.35) * env

		case .Katana_Deflect, .Hit_Steel_Ricochet:
			env := math.pow(1.0 - u, 2.2)
			f := 1650.0 * math.pow(0.55, u)
			phase += f / f32(AUDIO_SAMPLE_RATE)
			val = math.sin(phase * math.TAU) * env * 0.65

		case .Exp_Small, .Exp_Heavy, .Molotov_Smash, .Prop_Boulder_Crash:
			env := math.pow(1.0 - u, 1.45)
			lp = lp * 0.90 + noise * 0.10
			f := 92.0 * math.pow(0.28, u)
			phase += f / f32(AUDIO_SAMPLE_RATE)
			val = clamp((lp * 2.8 + math.sin(phase * math.TAU) * 0.75) * env, -1.0, 1.0)

		case .Grenade_Bounce, .Tile_Dirt_Break, .Tile_Wood_Break, .Tile_Brick_Break, .Hit_Flesh:
			env := math.pow(1.0 - u, 2.5)
			lp = lp * 0.75 + noise * 0.25
			val = lp * 1.4 * env

		case .Prop_Cage_Break, .Checkpoint:
			notes := [3]f32{440.0, 554.37, 659.25}
			if id == .Prop_Cage_Break { notes = {523.25, 659.25, 783.99} }
			ni := min(2, int(u * 3.0))
			phase += notes[ni] / f32(AUDIO_SAMPLE_RATE)
			sq: f32 = 1.0 if math.sin(phase * math.TAU) >= 0 else -1.0
			val = sq * 0.42 * (1.0 - u * 0.35)

		case .Alert, .Turkey_Gobble, .Dog_Bark, .Turret_Turn, .Sniper_Charge:
			env := 1.0 - u * 0.5
			f: f32 = 520.0 if u < 0.45 else 880.0
			phase += f / f32(AUDIO_SAMPLE_RATE)
			val = (1.0 if math.sin(phase * math.TAU) >= 0 else -1.0) * 0.4 * env

		case .Siren, .Airstrike_Whistle:
			f := 460.0 + math.sin(t * 14.0) * 240.0
			phase += f / f32(AUDIO_SAMPLE_RATE)
			val = math.sin(phase * math.TAU) * 0.45 * (1.0 - u * 0.25)

		case .Menu_Move:
			phase += 620.0 / f32(AUDIO_SAMPLE_RATE)
			val = math.sin(phase * math.TAU) * (1.0 - u) * 0.35

		case .Menu_Select:
			f: f32 = 520.0 if u < 0.4 else 780.0
			phase += f / f32(AUDIO_SAMPLE_RATE)
			val = (1.0 if math.sin(phase * math.TAU) >= 0 else -1.0) * (1.0 - u * 0.4) * 0.38
		}

		buf[i] = i16(clamp(val, -0.98, 0.98) * 30000.0)
	}

	return make_sound_from_samples(buf)
}

@(private="file")
synth_80s_action_loop :: proc() -> rl.Sound {
	bpm: f32 = 132.0
	step_sec := 60.0 / bpm / 4.0
	steps :: 64
	total_sec := step_sec * f32(steps)
	n := int(total_sec * f32(AUDIO_SAMPLE_RATE))
	buf := make([]i16, n)
	defer delete(buf)

	bass_seq := [16]f32{
		73.42, 73.42, 146.83, 73.42,  73.42, 73.42, 130.81, 73.42,
		58.27, 58.27, 116.54, 58.27,  65.41, 65.41, 130.81, 82.41,
	}
	lead_seq := [32]f32{
		293.66, 0, 349.23, 0,  440.0, 0, 392.0, 349.23,
		329.63, 0, 293.66, 0,  261.63, 0, 293.66, 0,
		440.0,  0, 523.25, 0,  587.33, 0, 523.25, 440.0,
		392.0,  0, 349.23, 0,  329.63, 392.0, 329.63, 0,
	}

	b_phase: f32 = 0
	l_phase: f32 = 0
	seed: u64 = 808080

	for i in 0 ..< n {
		t := f32(i) / f32(AUDIO_SAMPLE_RATE)
		step_f := t / step_sec
		step := int(step_f) % steps
		local_u := step_f - math.floor(step_f)

		bf := bass_seq[step % 16]
		b_phase += bf / f32(AUDIO_SAMPLE_RATE)
		b_saw := 2.0 * (b_phase - math.floor(b_phase)) - 1.0
		bass := b_saw * (1.0 - local_u * 0.55) * 0.34

		lf := lead_seq[(step / 2) % 32]
		lead: f32 = 0
		if lf > 0 {
			l_phase += lf / f32(AUDIO_SAMPLE_RATE)
			l_sq: f32 = 1.0 if (l_phase - math.floor(l_phase)) < 0.35 else -1.0
			lead = l_sq * math.pow(1.0 - local_u * 0.5, 1.2) * 0.16
		}

		kick: f32 = 0
		if step % 4 == 0 {
			kf := 125.0 * math.pow(0.25, local_u)
			kick = math.sin(local_u * step_sec * kf * math.TAU) * math.pow(1.0 - local_u, 2.2) * 0.48
		}
		snare: f32 = 0
		if step % 8 == 4 {
			noise := rng_f32(&seed) * 2.0 - 1.0
			snare = noise * math.pow(1.0 - local_u, 2.4) * 0.32
		}

		mix := clamp(bass + lead + kick + snare, -0.95, 0.95)
		buf[i] = i16(mix * 24000.0)
	}

	return make_sound_from_samples(buf)
}

audio_play_story_beat :: proc(scene_idx, beat_idx: i32) {
	if !g_audio.initialized { return }
	audio_stop_story_vo()
	if scene_idx < 0 || scene_idx >= STORY_SCENE_COUNT || beat_idx < 0 || beat_idx >= STORY_BEATS_PER_SCENE {
		return
	}
	if !g_audio.story_beat_loaded[scene_idx][beat_idx] { return }
	snd := g_audio.story_beat_sounds[scene_idx][beat_idx]
	rl.SetSoundVolume(snd, clamp(g_audio.vo_vol * 0.98, 0.0, 1.0))
	rl.SetSoundPitch(snd, 1.0)
	rl.PlaySound(snd)
	g_audio.story_vo_active = true
	g_audio.story_vo_scene  = scene_idx
	g_audio.story_vo_beat   = beat_idx
}

audio_get_story_beat_duration :: proc(scene_idx, beat_idx: i32) -> f32 {
	if scene_idx < 0 || scene_idx >= STORY_SCENE_COUNT || beat_idx < 0 || beat_idx >= STORY_BEATS_PER_SCENE {
		return 0
	}
	if g_audio.story_beat_loaded[scene_idx][beat_idx] {
		return g_audio.story_beat_dur[scene_idx][beat_idx]
	}
	return 0
}

audio_is_story_vo_playing :: proc() -> bool {
	if !g_audio.initialized || !g_audio.story_vo_active { return false }
	si := g_audio.story_vo_scene
	bi := g_audio.story_vo_beat
	if si < 0 || si >= STORY_SCENE_COUNT || bi < 0 || bi >= STORY_BEATS_PER_SCENE { return false }
	return g_audio.story_beat_loaded[si][bi] && rl.IsSoundPlaying(g_audio.story_beat_sounds[si][bi])
}

audio_stop_story_vo :: proc() {
	if !g_audio.initialized { return }
	if g_audio.story_vo_active {
		si := g_audio.story_vo_scene
		bi := g_audio.story_vo_beat
		if si >= 0 && si < STORY_SCENE_COUNT && bi >= 0 && bi < STORY_BEATS_PER_SCENE && g_audio.story_beat_loaded[si][bi] {
			rl.StopSound(g_audio.story_beat_sounds[si][bi])
		}
	}
	g_audio.story_vo_active = false
}
