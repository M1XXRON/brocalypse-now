package netcode

import "core:net"

// ============================================================================
// Cross-Platform Non-Blocking UDP / LAN Transport (core:net)
// Allows immediate 2-3 window testing on 1 Mac OR across LAN / Tailscale / IP!
// ============================================================================

UDP_Transport :: struct {
	sock:     net.UDP_Socket,
	active:   bool,
	is_host:  bool,
	host_ep:  net.Endpoint,
}

udp_open_host :: proc(port: int = DEFAULT_UDP_PORT) -> (t: UDP_Transport, ok: bool) {
	sock, err := net.make_bound_udp_socket(net.IP4_Any, port)
	if err != nil {
		return {}, false
	}
	_ = net.set_blocking(sock, false)
	t.sock = sock
	t.active = true
	t.is_host = true
	return t, true
}

udp_open_client :: proc(target_ip_port: string) -> (t: UDP_Transport, ok: bool) {
	ep, ep_ok := net.parse_endpoint(target_ip_port)
	if !ep_ok {
		// Allow plain IP without port (default 27015)
		addr, a_ok := net.parse_ip4_address(target_ip_port)
		if !a_ok {
			ep = net.Endpoint{address = net.IP4_Loopback, port = DEFAULT_UDP_PORT}
		} else {
			ep = net.Endpoint{address = addr, port = DEFAULT_UDP_PORT}
		}
	}
	sock, err := net.make_unbound_udp_socket(.IP4)
	if err != nil {
		return {}, false
	}
	_ = net.set_blocking(sock, false)
	t.sock = sock
	t.active = true
	t.is_host = false
	t.host_ep = ep
	return t, true
}

udp_close :: proc(t: ^UDP_Transport) {
	if !t.active { return }
	net.close(t.sock)
	t.active = false
}

udp_send :: proc(t: ^UDP_Transport, data: []u8, to: net.Endpoint) -> bool {
	if !t.active { return false }
	_, err := net.send_udp(t.sock, data, to)
	return err == nil
}

udp_recv :: proc(t: ^UDP_Transport, buf: []u8) -> (n: int, from: net.Endpoint, got: bool) {
	if !t.active { return 0, {}, false }
	bytes, ep, err := net.recv_udp(t.sock, buf)
	if err != nil || bytes <= 0 {
		return 0, {}, false
	}
	return bytes, ep, true
}
