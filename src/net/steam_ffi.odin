package netcode

import "core:c"
import "core:dynlib"
import "core:os"

// ============================================================================
// Steamworks SDK Dynamic FFI Bindings (macOS / Windows / Linux)
// Loads libsteam_api dynamically via core:dynlib at runtime so the binary
// compiles & runs cleanly both WITH and WITHOUT the SDK installed!
// ============================================================================

// Set this to your real Steamworks Partner AppID before uploading a Steam depot
// (0 = dev/DRM-free mode, skips SteamAPI_RestartAppIfNecessary so local testing works freely).
STEAM_PRODUCTION_APP_ID :: u32(0)

Steam_ID :: u64

// Flat C API function pointer signatures from Steamworks SDK (steam_api_flat.h)
Fn_RestartAppIfNecessary   :: proc "c" (unOwnAppID: u32) -> bool
Fn_SteamAPI_Init           :: proc "c" () -> bool
Fn_SteamAPI_InitFlat       :: proc "c" (err_msg: [^]u8) -> c.int
Fn_SteamAPI_Shutdown       :: proc "c" ()
Fn_SteamAPI_RunCallbacks   :: proc "c" ()
Fn_SteamAPI_SteamUser      :: proc "c" () -> rawptr
Fn_SteamAPI_SteamMatchmaking :: proc "c" () -> rawptr
Fn_SteamAPI_SteamFriends   :: proc "c" () -> rawptr
Fn_SteamAPI_SteamNetMsgs   :: proc "c" () -> rawptr
Fn_SteamAPI_SteamUserStats :: proc "c" () -> rawptr
Fn_GetSteamID              :: proc "c" (user: rawptr) -> Steam_ID
Fn_CreateLobby             :: proc "c" (mm: rawptr, lobby_type: c.int, max_members: c.int) -> u64
Fn_JoinLobby               :: proc "c" (mm: rawptr, lobby_id: Steam_ID) -> u64
Fn_LeaveLobby              :: proc "c" (mm: rawptr, lobby_id: Steam_ID)
Fn_GetNumLobbyMembers      :: proc "c" (mm: rawptr, lobby_id: Steam_ID) -> c.int
Fn_GetLobbyMemberByIndex   :: proc "c" (mm: rawptr, lobby_id: Steam_ID, idx: c.int) -> Steam_ID
Fn_GetLobbyOwner           :: proc "c" (mm: rawptr, lobby_id: Steam_ID) -> Steam_ID
Fn_InviteOverlay           :: proc "c" (friends: rawptr, lobby_id: Steam_ID)
Fn_SendMessageToUser       :: proc "c" (net_msgs: rawptr, identity: rawptr, data: rawptr, size: u32, flags: c.int, channel: c.int) -> c.int
Fn_ReceiveMessages         :: proc "c" (net_msgs: rawptr, channel: c.int, out_msgs: ^rawptr, max_msgs: c.int) -> c.int
Fn_AcceptSession           :: proc "c" (net_msgs: rawptr, identity: rawptr) -> bool
Fn_RequestCurrentStats     :: proc "c" (stats: rawptr) -> bool
Fn_SetAchievement          :: proc "c" (stats: rawptr, name: cstring) -> bool
Fn_GetAchievement          :: proc "c" (stats: rawptr, name: cstring, achieved: ^bool) -> bool
Fn_StoreStats              :: proc "c" (stats: rawptr) -> bool

SteamNetworkingIdentity :: struct {
	m_eType:     c.int, // 16 = k_ESteamNetworkingIdentityType_SteamID
	m_cbSize:    c.int,
	m_steamID64: u64,
	_pad:        [120]u8,
}

SteamNetworkingMessage_Head :: struct {
	m_pData:             rawptr,
	m_cbSize:            c.int,
	m_conn:              u32,
	m_identityPeer:      SteamNetworkingIdentity,
	m_nConnUserData:     i64,
	m_usecTimeReceived:  i64,
	m_nMessageNumber:    i64,
	m_pfnFreeData:       rawptr,
	m_pfnRelease:        proc "c" (msg: rawptr),
}

Steam_Context :: struct {
	lib:               dynlib.Library,
	loaded:            bool,
	initialized:       bool,
	local_steam_id:    Steam_ID,
	current_lobby_id:  Steam_ID,

	fn_init:           Fn_SteamAPI_Init,
	fn_init_flat:      Fn_SteamAPI_InitFlat,
	fn_shutdown:       Fn_SteamAPI_Shutdown,
	fn_run_callbacks:  Fn_SteamAPI_RunCallbacks,
	fn_steam_user:     Fn_SteamAPI_SteamUser,
	fn_matchmaking:    Fn_SteamAPI_SteamMatchmaking,
	fn_friends:        Fn_SteamAPI_SteamFriends,
	fn_net_msgs:       Fn_SteamAPI_SteamNetMsgs,
	fn_get_steam_id:   Fn_GetSteamID,
	fn_create_lobby:   Fn_CreateLobby,
	fn_join_lobby:     Fn_JoinLobby,
	fn_leave_lobby:    Fn_LeaveLobby,
	fn_num_members:    Fn_GetNumLobbyMembers,
	fn_member_by_idx:  Fn_GetLobbyMemberByIndex,
	fn_lobby_owner:    Fn_GetLobbyOwner,
	fn_invite_overlay: Fn_InviteOverlay,
	fn_send_msg:       Fn_SendMessageToUser,
	fn_recv_msgs:      Fn_ReceiveMessages,
	fn_accept_session: Fn_AcceptSession,
	fn_user_stats:     Fn_SteamAPI_SteamUserStats,
	fn_req_stats:      Fn_RequestCurrentStats,
	fn_set_ach:        Fn_SetAchievement,
	fn_get_ach:        Fn_GetAchievement,
	fn_store_stats:    Fn_StoreStats,

	iface_user:        rawptr,
	iface_mm:          rawptr,
	iface_friends:     rawptr,
	iface_net_msgs:    rawptr,
	iface_stats:       rawptr,
}

@(private="file")
steam_load_library :: proc() -> (lib: dynlib.Library, ok: bool) {
	when ODIN_OS == .Darwin {
		candidates := [3]string{
			"./libsteam_api.dylib",
			"third_party/steamworks/redistributable_bin/osx/libsteam_api.dylib",
			"libsteam_api.dylib",
		}
	} else when ODIN_OS == .Windows {
		candidates := [3]string{
			"./steam_api64.dll",
			"third_party/steamworks/redistributable_bin/win64/steam_api64.dll",
			"steam_api64.dll",
		}
	} else {
		candidates := [3]string{
			"./libsteam_api.so",
			"third_party/steamworks/redistributable_bin/linux64/libsteam_api.so",
			"libsteam_api.so",
		}
	}

	for path in candidates {
		if !os.exists(path) && path[0] != 'l' && path[0] != 's' { continue }
		l, loaded := dynlib.load_library(path)
		if loaded {
			return l, true
		}
	}
	return {}, false
}

// Call before InitWindow in production Steam builds (returns true if Steam is relaunching the app).
steam_check_restart_if_necessary :: proc(app_id: u32 = STEAM_PRODUCTION_APP_ID) -> bool {
	if app_id == 0 { return false }
	lib, ok := steam_load_library()
	if !ok { return false }
	defer dynlib.unload_library(lib)

	ptr, sym_ok := dynlib.symbol_address(lib, "SteamAPI_RestartAppIfNecessary")
	if !sym_ok || ptr == nil { return false }
	fn := cast(Fn_RestartAppIfNecessary)ptr
	return fn(app_id)
}

steam_try_init :: proc(ctx: ^Steam_Context) -> bool {
	lib, ok := steam_load_library()
	if !ok { return false }
	ctx.lib = lib
	ctx.loaded = true

	load_sym :: proc(lib: dynlib.Library, name: string, $T: typeid) -> T {
		ptr, ok := dynlib.symbol_address(lib, name)
		if !ok { return nil }
		return cast(T)ptr
	}

	ctx.fn_init           = load_sym(ctx.lib, "SteamAPI_Init", Fn_SteamAPI_Init)
	ctx.fn_init_flat      = load_sym(ctx.lib, "SteamAPI_InitFlat", Fn_SteamAPI_InitFlat)
	ctx.fn_shutdown       = load_sym(ctx.lib, "SteamAPI_Shutdown", Fn_SteamAPI_Shutdown)
	ctx.fn_run_callbacks  = load_sym(ctx.lib, "SteamAPI_RunCallbacks", Fn_SteamAPI_RunCallbacks)
	ctx.fn_steam_user     = load_sym(ctx.lib, "SteamAPI_SteamUser_v023", Fn_SteamAPI_SteamUser)
	if ctx.fn_steam_user == nil {
		ctx.fn_steam_user = load_sym(ctx.lib, "SteamAPI_SteamUser_v021", Fn_SteamAPI_SteamUser)
	}
	ctx.fn_matchmaking    = load_sym(ctx.lib, "SteamAPI_SteamMatchmaking_v009", Fn_SteamAPI_SteamMatchmaking)
	ctx.fn_friends        = load_sym(ctx.lib, "SteamAPI_SteamFriends_v017", Fn_SteamAPI_SteamFriends)
	ctx.fn_net_msgs       = load_sym(ctx.lib, "SteamAPI_SteamNetworkingMessages_SteamAPI_v002", Fn_SteamAPI_SteamNetMsgs)
	ctx.fn_get_steam_id   = load_sym(ctx.lib, "SteamAPI_ISteamUser_GetSteamID", Fn_GetSteamID)
	ctx.fn_create_lobby   = load_sym(ctx.lib, "SteamAPI_ISteamMatchmaking_CreateLobby", Fn_CreateLobby)
	ctx.fn_join_lobby     = load_sym(ctx.lib, "SteamAPI_ISteamMatchmaking_JoinLobby", Fn_JoinLobby)
	ctx.fn_leave_lobby    = load_sym(ctx.lib, "SteamAPI_ISteamMatchmaking_LeaveLobby", Fn_LeaveLobby)
	ctx.fn_num_members    = load_sym(ctx.lib, "SteamAPI_ISteamMatchmaking_GetNumLobbyMembers", Fn_GetNumLobbyMembers)
	ctx.fn_member_by_idx  = load_sym(ctx.lib, "SteamAPI_ISteamMatchmaking_GetLobbyMemberByIndex", Fn_GetLobbyMemberByIndex)
	ctx.fn_lobby_owner    = load_sym(ctx.lib, "SteamAPI_ISteamMatchmaking_GetLobbyOwner", Fn_GetLobbyOwner)
	ctx.fn_invite_overlay = load_sym(ctx.lib, "SteamAPI_ISteamFriends_ActivateGameOverlayInviteDialog", Fn_InviteOverlay)
	ctx.fn_send_msg       = load_sym(ctx.lib, "SteamAPI_ISteamNetworkingMessages_SendMessageToUser", Fn_SendMessageToUser)
	ctx.fn_recv_msgs      = load_sym(ctx.lib, "SteamAPI_ISteamNetworkingMessages_ReceiveMessagesOnChannel", Fn_ReceiveMessages)
	ctx.fn_accept_session = load_sym(ctx.lib, "SteamAPI_ISteamNetworkingMessages_AcceptSessionWithUser", Fn_AcceptSession)

	// ISteamUserStats (Achievements & Stats — supports SDK v1.55 through v1.61+)
	ctx.fn_user_stats = load_sym(ctx.lib, "SteamAPI_SteamUserStats_v013", Fn_SteamAPI_SteamUserStats)
	if ctx.fn_user_stats == nil {
		ctx.fn_user_stats = load_sym(ctx.lib, "SteamAPI_SteamUserStats_v012", Fn_SteamAPI_SteamUserStats)
	}
	if ctx.fn_user_stats == nil {
		ctx.fn_user_stats = load_sym(ctx.lib, "SteamAPI_SteamUserStats_v011", Fn_SteamAPI_SteamUserStats)
	}
	ctx.fn_req_stats   = load_sym(ctx.lib, "SteamAPI_ISteamUserStats_RequestCurrentStats", Fn_RequestCurrentStats)
	ctx.fn_set_ach     = load_sym(ctx.lib, "SteamAPI_ISteamUserStats_SetAchievement", Fn_SetAchievement)
	ctx.fn_get_ach     = load_sym(ctx.lib, "SteamAPI_ISteamUserStats_GetAchievement", Fn_GetAchievement)
	ctx.fn_store_stats = load_sym(ctx.lib, "SteamAPI_ISteamUserStats_StoreStats", Fn_StoreStats)

	init_ok := false
	if ctx.fn_init_flat != nil {
		err_buf: [1024]u8
		init_ok = (ctx.fn_init_flat(&err_buf[0]) == 0)
	} else if ctx.fn_init != nil {
		init_ok = ctx.fn_init()
	}

	if !init_ok {
		return false
	}

	ctx.initialized = true
	if ctx.fn_steam_user != nil  { ctx.iface_user = ctx.fn_steam_user() }
	if ctx.fn_matchmaking != nil { ctx.iface_mm = ctx.fn_matchmaking() }
	if ctx.fn_friends != nil     { ctx.iface_friends = ctx.fn_friends() }
	if ctx.fn_net_msgs != nil    { ctx.iface_net_msgs = ctx.fn_net_msgs() }
	if ctx.fn_user_stats != nil  {
		ctx.iface_stats = ctx.fn_user_stats()
		if ctx.iface_stats != nil && ctx.fn_req_stats != nil {
			_ = ctx.fn_req_stats(ctx.iface_stats)
		}
	}
	if ctx.iface_user != nil && ctx.fn_get_steam_id != nil {
		ctx.local_steam_id = ctx.fn_get_steam_id(ctx.iface_user)
	}
	return true
}

steam_unlock_achievement :: proc(ctx: ^Steam_Context, api_name: cstring) -> bool {
	if !steam_is_ready(ctx) || ctx.iface_stats == nil || ctx.fn_set_ach == nil || api_name == nil {
		return false
	}
	if ctx.fn_get_ach != nil {
		already := false
		if ctx.fn_get_ach(ctx.iface_stats, api_name, &already) && already {
			return true
		}
	}
	if !ctx.fn_set_ach(ctx.iface_stats, api_name) {
		return false
	}
	if ctx.fn_store_stats != nil {
		_ = ctx.fn_store_stats(ctx.iface_stats)
	}
	return true
}

steam_is_ready :: proc(ctx: ^Steam_Context) -> bool {
	return ctx.loaded && ctx.initialized
}

steam_shutdown :: proc(ctx: ^Steam_Context) {
	if ctx.initialized && ctx.fn_shutdown != nil {
		if ctx.current_lobby_id != 0 && ctx.iface_mm != nil && ctx.fn_leave_lobby != nil {
			ctx.fn_leave_lobby(ctx.iface_mm, ctx.current_lobby_id)
		}
		ctx.fn_shutdown()
	}
	if ctx.loaded {
		dynlib.unload_library(ctx.lib)
	}
	ctx^ = {}
}

steam_run_callbacks :: proc(ctx: ^Steam_Context) {
	if ctx.initialized && ctx.fn_run_callbacks != nil {
		ctx.fn_run_callbacks()
	}
}

steam_create_friends_lobby :: proc(ctx: ^Steam_Context, max_members: i32 = 3) -> bool {
	if !steam_is_ready(ctx) || ctx.iface_mm == nil || ctx.fn_create_lobby == nil { return false }
	// 1 = k_ELobbyTypeFriendsOnly
	_ = ctx.fn_create_lobby(ctx.iface_mm, 1, c.int(max_members))
	return true
}

steam_join_lobby :: proc(ctx: ^Steam_Context, lobby_id: Steam_ID) -> bool {
	if !steam_is_ready(ctx) || ctx.iface_mm == nil || ctx.fn_join_lobby == nil { return false }
	ctx.current_lobby_id = lobby_id
	_ = ctx.fn_join_lobby(ctx.iface_mm, lobby_id)
	return true
}

steam_open_invite_overlay :: proc(ctx: ^Steam_Context) {
	if !steam_is_ready(ctx) || ctx.iface_friends == nil || ctx.fn_invite_overlay == nil { return }
	ctx.fn_invite_overlay(ctx.iface_friends, ctx.current_lobby_id)
}

steam_send_to_peer :: proc(ctx: ^Steam_Context, peer_id: Steam_ID, data: []u8, reliable: bool) -> bool {
	if !steam_is_ready(ctx) || ctx.iface_net_msgs == nil || ctx.fn_send_msg == nil { return false }
	id := SteamNetworkingIdentity{
		m_eType     = 16,
		m_cbSize    = 8,
		m_steamID64 = peer_id,
	}
	// 0 = unreliable, 8 = reliable, 16 = auto_restart_broken_session
	flags: c.int = (8 | 16) if reliable else (0 | 16)
	res := ctx.fn_send_msg(ctx.iface_net_msgs, &id, raw_data(data), u32(len(data)), flags, 0)
	return res == 1
}

steam_poll_message :: proc(ctx: ^Steam_Context, out_buf: []u8) -> (n: int, sender: Steam_ID, got: bool) {
	if !steam_is_ready(ctx) || ctx.iface_net_msgs == nil || ctx.fn_recv_msgs == nil { return 0, 0, false }
	msg_ptr: rawptr = nil
	cnt := ctx.fn_recv_msgs(ctx.iface_net_msgs, 0, &msg_ptr, 1)
	if cnt <= 0 || msg_ptr == nil { return 0, 0, false }
	head := cast(^SteamNetworkingMessage_Head)msg_ptr
	sz := min(int(head.m_cbSize), len(out_buf))
	if sz > 0 && head.m_pData != nil {
		src := ([^]u8)(head.m_pData)[:sz]
		copy(out_buf[:sz], src)
	}
	from := head.m_identityPeer.m_steamID64
	if head.m_pfnRelease != nil {
		head.m_pfnRelease(msg_ptr)
	}
	return sz, from, sz > 0
}
