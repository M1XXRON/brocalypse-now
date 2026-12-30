package main

import "core:fmt"
import "core:net"
import "core:strconv"
import netcode "net"

// ============================================================================
// High-Level Online Co-op Session Manager (Host-Client over Steamworks or UDP)
// ============================================================================

Net_Role :: enum {
	None,
	Host,
	Client,
}

Net_Session :: struct {
	role:           Net_Role,
	use_steam:      bool,
	steam:          netcode.Steam_Context,
	udp:            netcode.UDP_Transport,

	slot_connected: [MAX_PLAYERS]bool,
	peer_udp:       [MAX_PLAYERS]net.Endpoint,
	peer_steam:     [MAX_PLAYERS]netcode.Steam_ID,

	snapshot_accum: f32,
	join_retry_t:   f32,
	packets_sent:   u32,
	packets_recv:   u32,
	ping_ms:        f32,
}

net_session_init :: proc(g: ^Game_State, ns: ^Net_Session, force_lan: bool) {
	ns^ = {}
	steam_ok := false
	if !force_lan {
		steam_ok = netcode.steam_try_init(&ns.steam)
	}
	ns.use_steam = steam_ok

	// Default IP input for easy local UDP testing
	def_ip := "127.0.0.1:27015"
	for i in 0 ..< len(def_ip) { g.ip_buf[i] = def_ip[i] }
	g.ip_buf[len(def_ip)] = 0
	g.ip_len = i32(len(def_ip))

	if steam_ok {
		achievements_bind_steam(&ns.steam)
		achievements_sync_to_steam(g)
		set_lobby_status(g, fmt.tprintf("Steamworks Ready! ID: %d", ns.steam.local_steam_id))
	} else {
		achievements_bind_steam(nil)
		set_lobby_status(g, "UDP/LAN Ready (drop libsteam_api in third_party/steamworks/ for Steam)")
	}
}

net_session_shutdown :: proc(ns: ^Net_Session) {
	achievements_bind_steam(nil)
	net_disconnect(ns)
	netcode.steam_shutdown(&ns.steam)
}

net_disconnect :: proc(ns: ^Net_Session) {
	netcode.udp_close(&ns.udp)
	ns.role = .None
	for i in 0 ..< MAX_PLAYERS { ns.slot_connected[i] = false }
}

net_host_lobby :: proc(g: ^Game_State, ns: ^Net_Session) {
	net_disconnect(ns)
	if ns.use_steam && netcode.steam_is_ready(&ns.steam) {
		if netcode.steam_create_friends_lobby(&ns.steam, MAX_PLAYERS) {
			ns.role = .Host
			ns.slot_connected[0] = true
			g.local_slot = 0
			set_lobby_status(g, "Steam Friends Lobby Created! Invite friends via Steam Overlay.")
			netcode.steam_open_invite_overlay(&ns.steam)
			return
		}
	}
	t, ok := netcode.udp_open_host(netcode.DEFAULT_UDP_PORT)
	if ok {
		ns.udp = t
		ns.use_steam = false
		ns.role = .Host
		ns.slot_connected[0] = true
		g.local_slot = 0
		set_lobby_status(g, "Hosting UDP Lobby on Port 27015! Waiting for Bros...")
	} else {
		set_lobby_status(g, "Failed to bind UDP port 27015 (already in use?)")
	}
}

net_join_lobby :: proc(g: ^Game_State, ns: ^Net_Session, target: string) {
	net_disconnect(ns)
	if ns.use_steam && netcode.steam_is_ready(&ns.steam) {
		if lobby_id, ok := strconv.parse_u64(target); ok && lobby_id > 0 {
			netcode.steam_join_lobby(&ns.steam, lobby_id)
			ns.role = .Client
			set_lobby_status(g, fmt.tprintf("Joining Steam Lobby %d...", lobby_id))
			return
		}
	}
	t, ok := netcode.udp_open_client(target)
	if ok {
		ns.udp = t
		ns.use_steam = false
		ns.role = .Client
		ns.join_retry_t = 0
		set_lobby_status(g, fmt.tprintf("Connecting via UDP to %s...", target))
	} else {
		set_lobby_status(g, "Failed to open UDP client socket!")
	}
}

net_host_start_mission :: proc(g: ^Game_State, ns: ^Net_Session, mission_idx: i32, seed: u64) {
	if ns.role != .Host { return }
	mask: u8 = 0
	for slot in 0 ..< MAX_PLAYERS {
		g.players[slot].active = ns.slot_connected[slot]
		if ns.slot_connected[slot] { mask |= u8(1 << u32(slot)) }
	}
	g.local_slot = 0
	generate_mission_level(g, mission_idx, seed)
	g.screen = .Playing

	// Broadcast Start_Match (only 12 bytes to sync the entire procedural world!)
	buf: [64]u8
	w := netcode.writer_init(buf[:])
	netcode.write_header(&w, .Start_Match)
	netcode.w_u8(&w, u8(mission_idx))
	netcode.w_u64(&w, seed)
	netcode.w_u8(&w, mask)
	net_send_to_all_clients(ns, buf[:w.pos], true)
}

net_send_to_all_clients :: proc(ns: ^Net_Session, data: []u8, reliable: bool) {
	for slot in 1 ..< MAX_PLAYERS {
		if !ns.slot_connected[slot] { continue }
		if ns.use_steam {
			netcode.steam_send_to_peer(&ns.steam, ns.peer_steam[slot], data, reliable)
		} else {
			netcode.udp_send(&ns.udp, data, ns.peer_udp[slot])
		}
		ns.packets_sent += 1
	}
}

net_send_to_host :: proc(ns: ^Net_Session, data: []u8, reliable: bool) {
	if ns.use_steam {
		netcode.steam_send_to_peer(&ns.steam, ns.peer_steam[0], data, reliable)
	} else {
		netcode.udp_send(&ns.udp, data, ns.udp.host_ep)
	}
	ns.packets_sent += 1
}

net_session_tick :: proc(g: ^Game_State, ns: ^Net_Session, dt: f32) {
	netcode.steam_run_callbacks(&ns.steam)
	if ns.role == .None { return }

	// 1. Poll incoming packets (UDP or Steam)
	pkt_buf: [netcode.MAX_PACKET_SIZE]u8
	for _ in 0 ..< 32 {
		n: int
		from_udp: net.Endpoint
		from_steam: netcode.Steam_ID
		got := false

		if ns.use_steam {
			n, from_steam, got = netcode.steam_poll_message(&ns.steam, pkt_buf[:])
		} else {
			n, from_udp, got = netcode.udp_recv(&ns.udp, pkt_buf[:])
		}
		if !got { break }
		ns.packets_recv += 1
		net_handle_packet(g, ns, pkt_buf[:n], from_udp, from_steam)
	}

	// 2. Client periodic Join_Req while in lobby, or 60Hz Input while playing
	if ns.role == .Client {
		if g.screen == .Coop_Lobby {
			ns.join_retry_t -= dt
			if ns.join_retry_t <= 0 {
				ns.join_retry_t = 0.5
				buf: [16]u8
				w := netcode.writer_init(buf[:])
				netcode.write_header(&w, .Join_Req)
				net_send_to_host(ns, buf[:w.pos], true)
			}
		} else if g.screen == .Playing {
			buf: [16]u8
			w := netcode.writer_init(buf[:])
			netcode.write_header(&w, .Client_Input)
			netcode.w_u8(&w, g.local_slot)
			netcode.w_u32(&w, g.sim_tick)
			netcode.w_u16(&w, pack_input(g.players[g.local_slot].input))
			net_send_to_host(ns, buf[:w.pos], false)
		}
	}

	// 3. Host broadcasts Lobby_State (5 Hz) or Authoritative Gameplay Snapshot (25 Hz)
	if ns.role == .Host {
		ns.snapshot_accum += dt
		if g.screen == .Coop_Lobby && ns.snapshot_accum >= 0.2 {
			ns.snapshot_accum = 0
			buf: [32]u8
			w := netcode.writer_init(buf[:])
			netcode.write_header(&w, .Lobby_State)
			mask: u8 = 0
			for s in 0 ..< MAX_PLAYERS { if ns.slot_connected[s] { mask |= u8(1 << u32(s)) } }
			netcode.w_u8(&w, mask)
			netcode.w_u8(&w, u8(COOP_MISSION_OFFSET + g.coop_mission_idx))
			net_send_to_all_clients(ns, buf[:w.pos], false)
		} else if g.screen == .Playing && ns.snapshot_accum >= 0.04 {
			ns.snapshot_accum = 0
			net_host_send_snapshot(g, ns)
		}
	}
}

@(private="file")
net_host_send_snapshot :: proc(g: ^Game_State, ns: ^Net_Session) {
	buf: [netcode.MAX_PACKET_SIZE]u8
	w := netcode.writer_init(buf[:])
	netcode.write_header(&w, .Snapshot)
	netcode.w_u32(&w, g.sim_tick)
	netcode.w_u8(&w, u8(clamp(g.lives, 0, 255)))
	netcode.w_u8(&w, u8(g.screen))

	// Serialize all 3 players
	for s in 0 ..< MAX_PLAYERS {
		pl := &g.players[s]
		flags: u8 = 0
		if pl.active          { flags |= 1 }
		if pl.alive           { flags |= 2 }
		if pl.facing > 0      { flags |= 4 }
		if pl.boarded_chopper { flags |= 8 }
		netcode.w_u8(&w, flags)
		netcode.w_u8(&w, u8(pl.bro))
		netcode.w_u8(&w, u8(clamp(pl.special_ammo, 0, 255)))
		netcode.w_f32(&w, pl.pos.x)
		netcode.w_f32(&w, pl.pos.y)
		netcode.w_f32(&w, pl.vel.x)
		netcode.w_f32(&w, pl.vel.y)
	}

	// Boss & Chopper summary
	netcode.w_u8(&w, 1 if g.boss.active else 0)
	netcode.w_f32(&w, g.boss.pos.x)
	netcode.w_f32(&w, g.boss.pos.y)
	netcode.w_f32(&w, g.boss.hp)

	netcode.w_u8(&w, (1 if g.chopper.active else 0) | (2 if g.chopper.arrived else 0) | (4 if g.chopper.departing else 0))
	netcode.w_f32(&w, g.chopper.pos.x)
	netcode.w_f32(&w, g.chopper.pos.y)

	// World destruction & explosion events accumulated since last snapshot!
	ev_cnt := min(g.net_event_count, 32)
	netcode.w_u8(&w, u8(ev_cnt))
	for i in 0 ..< ev_cnt {
		ev := g.net_events[i]
		netcode.w_u8(&w, u8(ev.kind))
		netcode.w_i16(&w, ev.a)
		netcode.w_i16(&w, ev.b)
		netcode.w_f32(&w, ev.val)
	}
	g.net_event_count = 0

	net_send_to_all_clients(ns, buf[:w.pos], false)
}

@(private="file")
net_handle_packet :: proc(g: ^Game_State, ns: ^Net_Session, data: []u8, from_udp: net.Endpoint, from_steam: netcode.Steam_ID) {
	r := netcode.reader_init(data)
	kind, ok := netcode.read_header(&r)
	if !ok { return }

	switch kind {
	case .Join_Req:
		if ns.role != .Host { return }
		// Find existing or open slot (1 or 2)
		assigned: i32 = -1
		for s in 1 ..< MAX_PLAYERS {
			if ns.slot_connected[s] {
				if (ns.use_steam && ns.peer_steam[s] == from_steam) || (!ns.use_steam && ns.peer_udp[s] == from_udp) {
					assigned = i32(s)
					break
				}
			}
		}
		if assigned < 0 {
			for s in 1 ..< MAX_PLAYERS {
				if !ns.slot_connected[s] {
					ns.slot_connected[s] = true
					ns.peer_udp[s] = from_udp
					ns.peer_steam[s] = from_steam
					assigned = i32(s)
					set_lobby_status(g, fmt.tprintf("Player %d joined the squad!", s + 1))
					audio_play(.Checkpoint, 1.1)
					break
				}
			}
		}
		if assigned >= 1 {
			ack: [16]u8
			w := netcode.writer_init(ack[:])
			netcode.write_header(&w, .Join_Ack)
			netcode.w_u8(&w, u8(assigned))
			if ns.use_steam {
				netcode.steam_send_to_peer(&ns.steam, from_steam, ack[:w.pos], true)
			} else {
				netcode.udp_send(&ns.udp, ack[:w.pos], from_udp)
			}
		}

	case .Join_Ack:
		if ns.role != .Client { return }
		slot := netcode.r_u8(&r)
		if slot < MAX_PLAYERS {
			g.local_slot = slot
			ns.slot_connected[0] = true
			ns.slot_connected[slot] = true
			set_lobby_status(g, fmt.tprintf("Connected as PLAYER %d! Waiting for Host to deploy...", slot + 1))
		}

	case .Lobby_State:
		if ns.role != .Client { return }
		mask := netcode.r_u8(&r)
		mid := netcode.r_u8(&r)
		for s in 0 ..< MAX_PLAYERS {
			ns.slot_connected[s] = (mask & u8(1 << u32(s))) != 0
		}
		if mid >= u8(COOP_MISSION_OFFSET) && mid < u8(TOTAL_MISSIONS) {
			g.coop_mission_idx = i32(mid) - COOP_MISSION_OFFSET
		}

	case .Start_Match:
		if ns.role != .Client { return }
		mid := i32(netcode.r_u8(&r))
		seed := netcode.r_u64(&r)
		mask := netcode.r_u8(&r)
		for s in 0 ..< MAX_PLAYERS {
			g.players[s].active = (mask & u8(1 << u32(s))) != 0
			ns.slot_connected[s] = g.players[s].active
		}
		generate_mission_level(g, mid, seed)
		g.screen = .Playing

	case .Client_Input:
		if ns.role != .Host { return }
		slot := netcode.r_u8(&r)
		_ = netcode.r_u32(&r) // client tick
		bits := netcode.r_u16(&r)
		if slot >= 1 && slot < MAX_PLAYERS {
			g.players[slot].input = unpack_input(bits)
		}

	case .Snapshot:
		if ns.role != .Client || g.screen != .Playing { return }
		_ = netcode.r_u32(&r)
		g.lives = i32(netcode.r_u8(&r))
		host_screen := Screen_State(netcode.r_u8(&r))
		if host_screen == .Mission_Complete || host_screen == .Mission_Failed {
			g.screen = host_screen
		}

		for s in 0 ..< MAX_PLAYERS {
			pl := &g.players[s]
			flags := netcode.r_u8(&r)
			pl.active          = (flags & 1) != 0
			pl.alive           = (flags & 2) != 0
			pl.facing          = 1 if (flags & 4) != 0 else -1
			pl.boarded_chopper = (flags & 8) != 0
			pl.bro             = Bro_Kind(min(netcode.r_u8(&r), u8(BRO_COUNT - 1)))
			pl.special_ammo    = i32(netcode.r_u8(&r))
			nx := netcode.r_f32(&r)
			ny := netcode.r_f32(&r)
			pl.vel.x = netcode.r_f32(&r)
			pl.vel.y = netcode.r_f32(&r)
			// Smooth reconciliation
			pl.pos.x += (nx - pl.pos.x) * 0.55
			pl.pos.y += (ny - pl.pos.y) * 0.55
		}

		b_act := netcode.r_u8(&r) != 0
		g.boss.active = b_act
		g.boss.pos.x = netcode.r_f32(&r)
		g.boss.pos.y = netcode.r_f32(&r)
		g.boss.hp = netcode.r_f32(&r)

		cf := netcode.r_u8(&r)
		g.chopper.active    = (cf & 1) != 0
		g.chopper.arrived   = (cf & 2) != 0
		g.chopper.departing = (cf & 4) != 0
		g.chopper.pos.x = netcode.r_f32(&r)
		g.chopper.pos.y = netcode.r_f32(&r)

		ev_cnt := netcode.r_u8(&r)
		for _ in 0 ..< ev_cnt {
			ek := Net_World_Event_Kind(netcode.r_u8(&r))
			a := netcode.r_i16(&r)
			b := netcode.r_i16(&r)
			val := netcode.r_f32(&r)
			switch ek {
			case .Tile_Break:
				if world_in_bounds(&g.world, i32(a), i32(b)) {
					g.world.tiles[b][a].kind = .Empty
					if g.world.sky_cache_valid {
						world_recompute_sky_column(&g.world, i32(a))
					}
				}
			case .Tile_Fire:
				if world_in_bounds(&g.world, i32(a), i32(b)) {
					g.world.tiles[b][a].fire_timer = val
					world_mark_tile_fx_active(&g.world, i32(a), i32(b))
				}
			case .Explosion:
				spawn_light(g, {f32(a), f32(b)}, val * 2.0, {255, 195, 75, 255}, 0.22)
				spawn_explosion_fx(g, {f32(a), f32(b)}, val)
				spawn_particle(g, .Shockwave, {f32(a), f32(b)}, {0, 0}, val, {255, 230, 150, 220}, 0.22)
				audio_play_at(g, {f32(a), f32(b)}, .Exp_Heavy if val >= 92.0 else .Exp_Small, 1.0, 1.0, 1400.0)
				add_camera_shake(g, 8.0)
			case .Tile_Blood, .Sfx_Cue, .Banner_Msg:
			}
		}

	case .Ping, .Pong:
	}
}
