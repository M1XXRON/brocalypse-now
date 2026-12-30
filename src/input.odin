package main

import rl "vendor:raylib"

// Sample local player input (Keyboard + Gamepad 0)
poll_local_input :: proc() -> Input_State {
	inp: Input_State

	// Horizontal movement
	left := rl.IsKeyDown(.A) || rl.IsKeyDown(.LEFT)
	right := rl.IsKeyDown(.D) || rl.IsKeyDown(.RIGHT)
	up := rl.IsKeyDown(.W) || rl.IsKeyDown(.UP)
	down := rl.IsKeyDown(.S) || rl.IsKeyDown(.DOWN)

	// Jump / Fire / Special / Melee / Taunt
	jump_held := rl.IsKeyDown(.SPACE) || rl.IsKeyDown(.Z) || rl.IsKeyDown(.K)
	jump_pressed := rl.IsKeyPressed(.SPACE) || rl.IsKeyPressed(.Z) || rl.IsKeyPressed(.K)

	fire_held := rl.IsKeyDown(.J) || rl.IsKeyDown(.X) || rl.IsKeyDown(.F)
	fire_pressed := rl.IsKeyPressed(.J) || rl.IsKeyPressed(.X) || rl.IsKeyPressed(.F)

	special_pressed := rl.IsKeyPressed(.L) || rl.IsKeyPressed(.C) || rl.IsKeyPressed(.E)
	melee_pressed := rl.IsKeyPressed(.H) || rl.IsKeyPressed(.V) || rl.IsKeyPressed(.LEFT_SHIFT) || rl.IsKeyPressed(.RIGHT_SHIFT)
	taunt_pressed := rl.IsKeyPressed(.Q) || rl.IsKeyPressed(.T)

	// Gamepad 0 support
	if rl.IsGamepadAvailable(0) {
		ax := rl.GetGamepadAxisMovement(0, .LEFT_X)
		ay := rl.GetGamepadAxisMovement(0, .LEFT_Y)
		if ax < -0.35 || rl.IsGamepadButtonDown(0, .LEFT_FACE_LEFT)  { left = true }
		if ax >  0.35 || rl.IsGamepadButtonDown(0, .LEFT_FACE_RIGHT) { right = true }
		if ay < -0.35 || rl.IsGamepadButtonDown(0, .LEFT_FACE_UP)    { up = true }
		if ay >  0.35 || rl.IsGamepadButtonDown(0, .LEFT_FACE_DOWN)  { down = true }

		if rl.IsGamepadButtonDown(0, .RIGHT_FACE_DOWN)    { jump_held = true }
		if rl.IsGamepadButtonPressed(0, .RIGHT_FACE_DOWN) { jump_pressed = true }

		if rl.IsGamepadButtonDown(0, .RIGHT_FACE_LEFT) || rl.GetGamepadAxisMovement(0, .RIGHT_TRIGGER) > 0.25 {
			fire_held = true
		}
		if rl.IsGamepadButtonPressed(0, .RIGHT_FACE_LEFT) || rl.IsGamepadButtonPressed(0, .RIGHT_TRIGGER_2) {
			fire_pressed = true
		}
		if rl.IsGamepadButtonPressed(0, .RIGHT_FACE_UP) || rl.IsGamepadButtonPressed(0, .RIGHT_TRIGGER_1) {
			special_pressed = true
		}
		if rl.IsGamepadButtonPressed(0, .RIGHT_FACE_RIGHT) || rl.IsGamepadButtonPressed(0, .LEFT_TRIGGER_1) {
			melee_pressed = true
		}
		if rl.IsGamepadButtonPressed(0, .LEFT_TRIGGER_2) {
			taunt_pressed = true
		}
	}

	if left && !right  { inp.move_x = -1 }
	if right && !left  { inp.move_x =  1 }
	if up && !down     { inp.move_y = -1 }
	if down && !up     { inp.move_y =  1 }

	inp.jump_held = jump_held
	inp.jump_pressed = jump_pressed
	inp.fire_held = fire_held
	inp.fire_pressed = fire_pressed
	inp.special_pressed = special_pressed
	inp.melee_pressed = melee_pressed
	inp.taunt_pressed = taunt_pressed

	return inp
}

// Pack Input_State into 2 bytes for compact 60 Hz networking
pack_input :: proc(inp: Input_State) -> u16 {
	bits: u16 = 0
	if inp.move_x < 0       { bits |= 1 << 0 }
	if inp.move_x > 0       { bits |= 1 << 1 }
	if inp.move_y < 0       { bits |= 1 << 2 }
	if inp.move_y > 0       { bits |= 1 << 3 }
	if inp.jump_held        { bits |= 1 << 4 }
	if inp.jump_pressed     { bits |= 1 << 5 }
	if inp.fire_held        { bits |= 1 << 6 }
	if inp.fire_pressed     { bits |= 1 << 7 }
	if inp.special_pressed  { bits |= 1 << 8 }
	if inp.melee_pressed    { bits |= 1 << 9 }
	if inp.taunt_pressed    { bits |= 1 << 10 }
	return bits
}

unpack_input :: proc(bits: u16) -> Input_State {
	inp: Input_State
	if (bits & (1 << 0)) != 0 { inp.move_x -= 1 }
	if (bits & (1 << 1)) != 0 { inp.move_x += 1 }
	if (bits & (1 << 2)) != 0 { inp.move_y -= 1 }
	if (bits & (1 << 3)) != 0 { inp.move_y += 1 }
	inp.jump_held       = (bits & (1 << 4)) != 0
	inp.jump_pressed    = (bits & (1 << 5)) != 0
	inp.fire_held       = (bits & (1 << 6)) != 0
	inp.fire_pressed    = (bits & (1 << 7)) != 0
	inp.special_pressed = (bits & (1 << 8)) != 0
	inp.melee_pressed   = (bits & (1 << 9)) != 0
	inp.taunt_pressed   = (bits & (1 << 10)) != 0
	return inp
}
