package netcode

import "core:encoding/endian"
import "core:mem"

// ============================================================================
// Compact Binary Network Protocol for 2-3P Authoritative Host-Client Co-op
// ============================================================================

NET_MAGIC        :: u16(0xB80F)
DEFAULT_UDP_PORT :: 27015
MAX_PACKET_SIZE  :: 1200

Packet_Kind :: enum u8 {
	Join_Req     = 1, // Client -> Host
	Join_Ack     = 2, // Host -> Client (assigns slot 1..2)
	Lobby_State  = 3, // Host -> Clients (connected slots + selected mission/seed)
	Start_Match  = 4, // Host -> Clients (mission_idx + u64 seed + active mask)
	Client_Input = 5, // Client -> Host (tick + packed u16 input)
	Snapshot     = 6, // Host -> Clients (players, lives, boss, chopper, world events)
	Ping         = 7,
	Pong         = 8,
}

Writer :: struct {
	buf: []u8,
	pos: int,
}

Reader :: struct {
	buf: []u8,
	pos: int,
}

writer_init :: proc(buf: []u8) -> Writer {
	return Writer{buf = buf, pos = 0}
}

reader_init :: proc(buf: []u8) -> Reader {
	return Reader{buf = buf, pos = 0}
}

w_u8 :: proc(w: ^Writer, v: u8) {
	if w.pos + 1 <= len(w.buf) {
		w.buf[w.pos] = v
		w.pos += 1
	}
}

w_u16 :: proc(w: ^Writer, v: u16) {
	if w.pos + 2 <= len(w.buf) {
		endian.put_u16(w.buf[w.pos:w.pos + 2], .Little, v)
		w.pos += 2
	}
}

w_i16 :: proc(w: ^Writer, v: i16) {
	w_u16(w, transmute(u16)v)
}

w_u32 :: proc(w: ^Writer, v: u32) {
	if w.pos + 4 <= len(w.buf) {
		endian.put_u32(w.buf[w.pos:w.pos + 4], .Little, v)
		w.pos += 4
	}
}

w_u64 :: proc(w: ^Writer, v: u64) {
	if w.pos + 8 <= len(w.buf) {
		endian.put_u64(w.buf[w.pos:w.pos + 8], .Little, v)
		w.pos += 8
	}
}

w_f32 :: proc(w: ^Writer, v: f32) {
	w_u32(w, transmute(u32)v)
}

r_u8 :: proc(r: ^Reader) -> u8 {
	if r.pos + 1 > len(r.buf) { return 0 }
	v := r.buf[r.pos]
	r.pos += 1
	return v
}

r_u16 :: proc(r: ^Reader) -> u16 {
	if r.pos + 2 > len(r.buf) { return 0 }
	v, _ := endian.get_u16(r.buf[r.pos:r.pos + 2], .Little)
	r.pos += 2
	return v
}

r_i16 :: proc(r: ^Reader) -> i16 {
	return transmute(i16)r_u16(r)
}

r_u32 :: proc(r: ^Reader) -> u32 {
	if r.pos + 4 > len(r.buf) { return 0 }
	v, _ := endian.get_u32(r.buf[r.pos:r.pos + 4], .Little)
	r.pos += 4
	return v
}

r_u64 :: proc(r: ^Reader) -> u64 {
	if r.pos + 8 > len(r.buf) { return 0 }
	v, _ := endian.get_u64(r.buf[r.pos:r.pos + 8], .Little)
	r.pos += 8
	return v
}

r_f32 :: proc(r: ^Reader) -> f32 {
	return transmute(f32)r_u32(r)
}

write_header :: proc(w: ^Writer, kind: Packet_Kind) {
	w_u16(w, NET_MAGIC)
	w_u8(w, u8(kind))
}

read_header :: proc(r: ^Reader) -> (kind: Packet_Kind, ok: bool) {
	if len(r.buf) < 3 { return .Join_Req, false }
	magic := r_u16(r)
	if magic != NET_MAGIC { return .Join_Req, false }
	return Packet_Kind(r_u8(r)), true
}

_ :: mem.copy
