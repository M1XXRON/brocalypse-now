package main

import "core:fmt"
import "core:os"
import rl "vendor:raylib"

// ============================================================================
// BROCALYPSE NOW — Custom 16-Bit Action-Arcade 2K Font System
// Combines 3 SIL OFL fonts for Metal Slug / Broforce arcade legibility:
//   - Display : Bungee-Regular.ttf   (Bold 80s arcade headers, banners, boss names)
//   - Pixel   : Silkscreen-Bold.ttf  (Crisp 16-bit keycaps, tags, HUD badges)
//   - UI      : ChakraPetch-Bold.ttf (Razor-sharp tactical HUD, Codex & comic copy)
// Safe automatic fallback to rl.GetFontDefault() in headless unit tests.
// ============================================================================

FONT_DISPLAY_PATH :: "assets/fonts/Bungee-Regular.ttf"
FONT_PIXEL_PATH   :: "assets/fonts/Silkscreen-Bold.ttf"
FONT_UI_PATH      :: "assets/fonts/ChakraPetch-Bold.ttf"

Font_Style :: enum u8 {
	UI      = 0, // ChakraPetch-Bold: clean, punchy, wide-legible arcade UI & comic dialogue
	Pixel   = 1, // Silkscreen-Bold: authentic 16-bit pixel buttons, keycaps & badges
	Display = 2, // Bungee-Regular: massive 80s action-arcade titles, banners & boss names
}

Font_Bank :: struct {
	loaded:         bool,
	display:        rl.Font,
	pixel:          rl.Font,
	ui:             rl.Font,
	display_loaded: bool,
	pixel_loaded:   bool,
	ui_loaded:      bool,
}

g_fonts: Font_Bank

fonts_init :: proc() {
	if os.exists(FONT_DISPLAY_PATH) {
		f := rl.LoadFontEx(FONT_DISPLAY_PATH, 64, nil, 95)
		if f.texture.id != 0 {
			rl.SetTextureFilter(f.texture, .BILINEAR)
			g_fonts.display = f
			g_fonts.display_loaded = true
		}
	}
	if os.exists(FONT_PIXEL_PATH) {
		f := rl.LoadFontEx(FONT_PIXEL_PATH, 48, nil, 95)
		if f.texture.id != 0 {
			rl.SetTextureFilter(f.texture, .POINT)
			g_fonts.pixel = f
			g_fonts.pixel_loaded = true
		}
	}
	if os.exists(FONT_UI_PATH) {
		f := rl.LoadFontEx(FONT_UI_PATH, 56, nil, 95)
		if f.texture.id != 0 {
			rl.SetTextureFilter(f.texture, .BILINEAR)
			g_fonts.ui = f
			g_fonts.ui_loaded = true
		}
	}
	g_fonts.loaded = g_fonts.display_loaded || g_fonts.pixel_loaded || g_fonts.ui_loaded
}

fonts_shutdown :: proc() {
	if g_fonts.display_loaded { rl.UnloadFont(g_fonts.display) }
	if g_fonts.pixel_loaded   { rl.UnloadFont(g_fonts.pixel) }
	if g_fonts.ui_loaded      { rl.UnloadFont(g_fonts.ui) }
	g_fonts = {}
}

@(private="file")
font_resolve :: proc(style: Font_Style, size: i32) -> (font: rl.Font, fsize: f32, spacing: f32, ok: bool) {
	switch style {
	case .Display:
		if g_fonts.display_loaded {
			return g_fonts.display, max(f32(10.0), f32(size) * 0.88), max(f32(0.8), f32(size) * 0.03), true
		}
	case .Pixel:
		if g_fonts.pixel_loaded {
			return g_fonts.pixel, max(f32(10.0), f32(size) * 0.84), max(f32(0.5), f32(size) * 0.02), true
		}
	case .UI:
		if g_fonts.ui_loaded {
			return g_fonts.ui, max(f32(11.0), f32(size) * 1.08), max(f32(0.5), f32(size) * 0.025), true
		}
	}
	if g_fonts.ui_loaded {
		return g_fonts.ui, max(f32(11.0), f32(size) * 1.05), 0.8, true
	}
	return {}, f32(size), 1.0, false
}

ui_measure_text :: proc(text: cstring, size: i32, style: Font_Style = .UI) -> i32 {
	if text == nil { return 0 }
	font, fsize, spacing, ok := font_resolve(style, size)
	if !ok {
		return rl.MeasureText(text, size)
	}
	v := rl.MeasureTextEx(font, text, fsize, spacing)
	return i32(v.x + 0.5)
}

ui_draw_text :: proc(text: cstring, x, y, size: i32, col: rl.Color, style: Font_Style = .UI, outline: bool = true) {
	if text == nil { return }
	font, fsize, spacing, ok := font_resolve(style, size)
	if !ok {
		if outline {
			off := max(i32(2), size / 18)
			rl.DrawText(text, x + off, y + off, size, {8, 8, 14, col.a})
		}
		rl.DrawText(text, x, y, size, col)
		return
	}

	pos := rl.Vector2{f32(x), f32(y)}
	if outline {
		out_a := u8(f32(col.a) * 0.92)
		out_col := rl.Color{8, 10, 16, out_a}
		sh_off := max(f32(2.0), fsize * 0.075)
		ol := max(f32(1.0), fsize * 0.045)
		// Crisp drop shadow + 4-way arcade black ink outline
		rl.DrawTextEx(font, text, {pos.x + sh_off, pos.y + sh_off}, fsize, spacing, {4, 6, 12, out_a})
		rl.DrawTextEx(font, text, {pos.x - ol, pos.y}, fsize, spacing, out_col)
		rl.DrawTextEx(font, text, {pos.x + ol, pos.y}, fsize, spacing, out_col)
		rl.DrawTextEx(font, text, {pos.x, pos.y - ol}, fsize, spacing, out_col)
		rl.DrawTextEx(font, text, {pos.x, pos.y + ol}, fsize, spacing, out_col)
	}
	rl.DrawTextEx(font, text, pos, fsize, spacing, col)
}

ui_draw_text_centered :: proc(text: cstring, cx, y, size: i32, col: rl.Color, style: Font_Style = .UI, outline: bool = true) {
	tw := ui_measure_text(text, size, style)
	ui_draw_text(text, cx - tw / 2, y, size, col, style, outline)
}

ui_draw_text_wrapped :: proc(text: string, x, y, max_w, size, line_h: i32, col: rl.Color, style: Font_Style = .UI, visible_chars: i32 = -1) {
	if len(text) == 0 { return }
	limit := len(text)
	if visible_chars >= 0 {
		limit = min(int(visible_chars), len(text))
	}
	if limit <= 0 { return }
	shown := text[:limit]

	cur_y := y
	line_start := 0
	for line_start < len(shown) {
		for line_start < len(shown) && shown[line_start] == ' ' { line_start += 1 }
		if line_start >= len(shown) { break }

		best_end := line_start
		i := line_start
		for i < len(shown) {
			word_end := i
			for word_end < len(shown) && shown[word_end] != ' ' { word_end += 1 }
			cand := shown[line_start:word_end]
			w := ui_measure_text(fmt.ctprintf("%s", cand), size, style)
			if w <= max_w || best_end == line_start {
				best_end = word_end
				i = word_end + 1
			} else {
				break
			}
		}
		if best_end <= line_start { best_end = len(shown) }
		line_str := fmt.ctprintf("%s", shown[line_start:best_end])
		ui_draw_text(line_str, x, cur_y, size, col, style, true)
		cur_y += line_h
		line_start = best_end + 1
	}
}
