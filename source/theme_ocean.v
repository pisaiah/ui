module iui

import gg

// Ocean - A Cross Platform Theme
pub fn theme_ocean() &Theme {
	mut th := theme_default()
	th.name = 'Ocean'
	th.accent_fill = gg.rgb(143, 184, 218)
	th.button_fill_fn = ocean_button_fill_fn
	th.bar_fill_fn = ocean_bar_fill_fn
	th.setup_fn = ocean_setup
	th.menu_bar_fill_fn = ocean_menubar_fill_fn

	return th
}

pub fn cache_image(id string, mut g GraphicsContext, buf &u8, bufsize int) int {
	mut img := g.gg.create_image_from_memory(buf, bufsize) or { panic(err) }
	if img.simg.id == 0 && g.line_height > 0 {
		img.init_sokol_image()
	}
	val := g.gg.cache_image(img)
	g.icon_cache[id] = val
	return val
}

pub fn ocean_setup(mut win Window) {
	// mut g := win.graphics_context
	// mut img0 := $embed_file('assets/theme/ocean-btn.png')
	// cache_image('ocean-btn', mut g, img0.data(), img0.len)
}

pub fn ocean_button_fill_fn(x int, y int, w int, h int, r int, bg gg.Color, g &GraphicsContext) {
	if bg == g.theme.button_bg_normal {
		// g.gg.draw_image_by_id(x, y, w, h, g.icon_cache['ocean-btn'])
		draw_ocean_button_bg(g.gg, x, y, w, h)
	} else {
		g.gg.draw_rounded_rect_filled(x, y, w, h, r, bg)
	}
}

fn draw_ocean_button_bg(ctx &gg.Context, x f32, y f32, w f32, h f32) {
	top_clr := gg.rgb(0xDD, 0xE8, 0xF3) // #DDE8F3 (0% stop)
	mid_clr := gg.rgb(0xFF, 0xFF, 0xFF) // #FFFFFF (30% stop)
	btm_clr := gg.rgb(0xB8, 0xCF, 0xE5) // #B8CFE5 (100% stop)

	split_h := h * 0.3

	// Top segment (0% -> 30%): #DDE8F3 to #FFFFFF
	// Bottom segment (30% -> 100%): #FFFFFF to #B8CFE5
	ctx.draw_rect_filled_gradient(x, y, w, split_h, top_clr, mid_clr, mid_clr, top_clr)
	ctx.draw_rect_filled_gradient(x, y + split_h, w, h - split_h, mid_clr, btm_clr, btm_clr, mid_clr)
}

pub fn ocean_bar_fill_fn(x int, y f32, w int, h f32, hor bool, g &GraphicsContext) {
	if hor {
		new_x := x + (w / 2) - (h / 2)
		new_y := y + (h / 2) - (w / 2)
		g.draw_iconset_image(new_x, new_y, h, w, 64, 0, 16, 2, -90)
	} else {
		g.draw_iconset_image(x, y, w, h, 64, 0, 16, 1, 0)
	}
	g.gg.draw_rect_empty(x, y, w, h, gg.rgb(99, 130, 191))
}

pub fn ocean_menubar_fill_fn(x int, y int, w int, h int, g &GraphicsContext) {
	// g.draw_iconset_image(x, y, w + 1, h, 81, 0, 5, 24, 0)
	
	draw_ocean_menubar_bg(g.gg, x, y, w, h)
}

fn draw_ocean_menubar_bg(ctx &gg.Context, x f32, y f32, w f32, h f32) {
	top_color := gg.rgb(0xFF, 0xFF, 0xFF)    // #FFFFFF (0% top edge)
	bottom_color := gg.rgb(0xDA, 0xDA, 0xDA) // #DADADA (100% bottom edge)

	ctx.draw_rect_filled_gradient(x, y, w, h, top_color, bottom_color, bottom_color, top_color)
	ctx.draw_line(x, y + h, x + w, y + h, gg.rgb(0x99, 0x99, 0x99))
}
