// A Textbox component.
module iui

import gg

pub struct Textbox {
	Component_A
pub mut:
	fg                   ?gg.Color
	bg                   ?gg.Color
	lines                []string
	caret_x              int
	caret_y              int
	fs                   int
	blink                bool
	keys                 []string
	sel                  ?Selection
	reset_sel            bool
	px                   int
	last_letter          string
	before_txtc_event_fn ?fn (mut Window, Textbox) bool
	ctrl_down            bool
	no_line_numbers      bool
	not_editable         bool
	pack                 bool
}

// Text Selection
pub struct Selection {
pub mut:
	x0 int = -1
	y0 int = -1
	x1 int = -1
	y1 int = -1
}

@[params]
pub struct TextboxConfig {
pub:
	lines        []string
	pack         bool
	not_editable bool
}

pub fn Textbox.new(c TextboxConfig) &Textbox {
	return &Textbox{
		lines:        c.lines
		sel:          none
		bg:           none
		pack:         c.pack
		not_editable: c.not_editable
	}
}

fn (mut this Textbox) draw_line_numbers(ctx &GraphicsContext, lh int) {
	if this.no_line_numbers {
		return
	}

	cfg := gg.TextCfg{
		size:  ctx.font_size
		color: this.fg or { ctx.foreground_color() }
	}

	ctx.gg.set_text_cfg(cfg)

	wid := ctx.text_width('${this.lines.len * 100}')
	this.px = wid
	ctx.gg.draw_rect_filled(this.x, this.y, this.px - 4, this.height - 1,
		ctx.theme.button_bg_normal)
	sy := this.y + 2

	has_parent := this.parent != unsafe { nil }
	
	// Determine visible vertical bounds
	min_y := if has_parent { this.parent.y - lh } else { this.y - lh }
	max_y := if has_parent {
		int_min(this.y + this.height, this.parent.y + this.parent.height)
	} else {
		this.y + this.height
	}

	// Calculate exact visible line range to skip off-screen iterations
	start_idx := int_max(0, (min_y - sy) / lh)
	end_idx := int_min(this.lines.len, ((max_y - sy) / lh) + 2)

	for i := start_idx; i < end_idx; i++ {
		y := sy + (i * lh)
		ctx.gg.draw_text(this.x + 2, y, (i + 1).str(), cfg)
	}
}

pub fn invoke_activeline_draw_event(com &Textbox, ctx &GraphicsContext, line int, x int, y int) {
	ev := DrawTextlineEvent{
		target: unsafe { com }
		ctx:    ctx
		line:   line
		x:      x
		y:      y
	}
	for f in com.events.event_map['current_line_draw'] {
		f(&ev)
	}
}

fn (mut box Textbox) draw_bg(ctx &GraphicsContext) {
	bg := box.bg or { ctx.theme.textbox_background }

	ctx.gg.draw_rect_filled(box.x, box.ry, box.width, box.height, bg)
	ctx.gg.draw_rect_empty(box.x, box.y, box.width, box.height, ctx.theme.button_border_normal)
}

fn (mut this Textbox) draw(ctx &GraphicsContext) {
	if this.keys.len == 0 {
		this.keys << blue_keys
		this.keys << purp_keys
		this.keys << numbers
		this.keys << keys
		this.keys << red_keys
		this.keys << colors
	}

	if ctx.win.second_pass == 1 {
		this.blink = !this.blink
	}

	cfg := gg.TextCfg{
		color: this.fg or { ctx.foreground_color() }
		size:  ctx.win.font_size + this.fs
	}
	ctx.gg.set_text_cfg(cfg)

	th := ctx.line_height + 4
	ctx.gg.scissor_rect(this.x, this.y, this.width, this.height)

	if this.caret_x < 0 {
		this.caret_y -= 1
		this.caret_x = this.lines[this.caret_y].len
	}

	if this.parent != unsafe { nil } {
		ctx.gg.scissor_rect(this.parent.x, this.parent.y, this.parent.width, this.parent.height)
		nh := (this.lines.len + 1) * th
		if nh != this.height && nh > this.parent.height {
			this.height = nh
		}
	}
	this.draw_bg(ctx)
	this.draw_line_numbers(ctx, th)

	mut y := this.y
	x := this.x + this.px
	for i, line in this.lines {
		if this.parent != unsafe { nil } {
			if y < this.parent.y - th {
				y += th
				continue
			}
		}
		this.draw_text(x, y + 2, line, cfg, ctx)

		if i == this.caret_y {
			if this.caret_x > line.len {
				this.caret_y += 1
				this.caret_x = 0
			}

			invoke_activeline_draw_event(this, ctx, i, x, y)

			wb := ctx.text_width(line[0..this.caret_x].replace('\t', tabr()))

			tc := this.fg or { ctx.foreground_color() }
			if this.is_selected {
				color := if this.blink {
					gg.rgba(tc.r, tc.g, tc.b, 70)
				} else {
					tc
				}

				ctx.gg.draw_rect_empty(x + wb, y, 1, th, color)
			}
		}
		y += th
		if y > this.y + this.height {
			break
		}

		if this.parent != unsafe { nil } {
			if y > this.parent.y + this.parent.height {
				break
			}
		}
	}

	ly := this.y + (th * this.caret_y)
	invoke_activeline_draw_event(this, ctx, this.caret_y, x, ly)

	if this.is_mouse_down && !this.is_mouse_rele {
		if this.reset_sel {
			this.sel = none
			this.reset_sel = false
		}
		this.do_mouse_down(ctx, th)
	}

	if this.reset_sel {
		this.draw_selection(ctx, th)
	}

	// Detect Click
	if this.is_mouse_rele {
		this.reset_sel = true
		this.is_selected = true

		this.is_mouse_rele = false
	} else {
		h := if this.parent != unsafe { nil } { this.parent.height } else { this.height }
		mid := this.x + (this.width / 2)
		midy := this.y + (h / 2)

		if ctx.win.click_x > -1 && !(abs(mid - ctx.win.mouse_x) < (this.width / 2)
			&& abs(midy - ctx.win.mouse_y) < (h / 2)) {
			this.is_selected = false
		}
	}

	ws := ctx.gg.window_size()

	ctx.gg.scissor_rect(0, 0, ws.width, ws.height)
}

fn (mut this Textbox) draw_text(x int, y int, line string, cfg gg.TextCfg, g &GraphicsContext) {
	matc := make_match(line, this.keys)

	mut xx := x
	mut color := cfg.color
	mut comment := false
	mut is_str := false

	for str in matc {
		if str == '\t' {
			xx += g.text_width(tabr())
			continue
		}
		color = cfg.color

		if str in colors {
			color = gg.color_from_string(str)
		}

		if str in numbers {
			color = gg.orange
		}
		if str in blue_keys {
			color = gg.rgb(51, 153, 255)
		}
		if str in red_keys {
			color = gg.red
		}

		if str in purp_keys {
			color = gg.rgb(190, 40, 250)
		}

		if str == "'" {
			is_str = !is_str
			color = gg.rgb(205, 145, 120)
		}
		if is_str {
			color = gg.rgb(205, 145, 120)
		}

		if str == '/*' && !is_str {
			// this.ml_comment = true
		}

		//|| this.ml_comment
		if str == '// ' || comment {
			color = gg.rgb(0, 200, 0)
			comment = true
		}

		if str == '*/' {
			// this.ml_comment = false
		}

		if cfg.color != color {
			cfg1 := gg.TextCfg{
				color: color
				size:  cfg.size
			}
			g.draw_text(xx, y + 2, str, g.font, cfg1)
		} else {
			g.draw_text(xx, y + 2, str, g.font, cfg)
		}
		xx += g.text_width(str)
	}

	tw := g.text_width(line) + this.px + 8
	if this.pack && this.width < tw {
		this.width = tw
	}
}

const tab_string = ' '.repeat(4)

fn tabr() string {
	return tab_string
}

fn (mut this Textbox) do_mouse_down(ctx &GraphicsContext, th int) {
	my := ctx.win.mouse_y - this.y
	mx := ctx.win.mouse_x - (this.x + this.px)
	cy := my / th
	if cy < this.lines.len && cy > -1 {
		this.caret_y = cy
	}

	line := this.lines[this.caret_y]

	mut lx := -100
	mut lv := 0

	for i in 0 .. line.len {
		wb := ctx.text_width(line[0..i].replace('\t', tabr()))
		dx := mx - wb
		if dx > 0 {
			if lx == -100 || dx < lx {
				lx = dx
				lv = i
			}
		}
	}

	full := ctx.text_width(line.replace('\t', tabr()))
	if mx > full {
		lv = line.len
	}

	if this.sel == none {
		this.sel = Selection{
			x0: lv
			y0: cy
		}
	} else {
		this.sel.x1 = lv
		this.sel.y1 = cy
		this.draw_selection(ctx, th)
	}

	this.caret_x = lv
}

fn (mut box Textbox) draw_selection(ctx &GraphicsContext, th int) {
	sel := box.sel or { return }

	if sel.y0 >= box.lines.len {
		box.sel or { return }.y0 = box.lines.len - 1
	}

	color := gg.rgba(0, 120, 215, 100)

	// Moving Down
	if sel.y1 > sel.y0 {
		box.draw_high(ctx, th, color, sel.y0, sel.y1, sel.x0, sel.x1)
	}

	// Moving Up
	if sel.y1 < sel.y0 {
		// Moving Up
		box.draw_high(ctx, th, color, sel.y1, sel.y0, sel.x1, sel.x0)
	}

	// Same Line
	if sel.y0 == sel.y1 {
		y := sel.y0
		minx := if sel.x0 > sel.x1 { sel.x1 } else { sel.x0 }
		maxx := if sel.x0 > sel.x1 { sel.x0 } else { sel.x1 }

		if y < 0 || y >= box.lines.len || maxx > box.lines[y].len {
			return
		}

		wba := ctx.text_width(box.lines[y][0..minx].replace('\t', tabr()))
		wbb := ctx.text_width(box.lines[y][minx..maxx].replace('\t', tabr()))
		x := box.x + box.px
		ctx.gg.draw_rect_filled(x + wba, box.y + (th * y), wbb, th, color)
	}
}

fn (mut box Textbox) clear_sel() {
	box.sel = none
}

fn (mut this Textbox) draw_high(ctx &GraphicsContext, th int, color gg.Color, ya int, yb int, x0 int, x1 int) {
	if x0 < 0 {
		return
	}

	y0 := if ya < 0 { 0 } else { ya }
	ll := this.lines.len
	y1 := if yb > ll { ll } else { yb }
	x := this.x + this.px

	line_y0 := this.lines[y0] or { return }
	if x0 > line_y0.len {
		return
	}

	wba0 := ctx.text_width(this.lines[y0][0..x0].replace('\t', tabr()))
	wbb0 := ctx.text_width(this.lines[y0][x0..].replace('\t', tabr()))
	ctx.gg.draw_rect_filled(x + wba0, this.y + (th * y0), wbb0, th, color)

	for y in y0 + 1 .. y1 {
		wba := ctx.text_width(this.lines[y].replace('\t', tabr()))
		ctx.gg.draw_rect_filled(x, this.y + (th * y), wba, th, color)
	}

	if y1 < 0 || y1 >= this.lines.len {
		return
	}

	line_y1 := this.lines[y1]
	if x1 > line_y1.len {
		return
	}

	wba1 := ctx.text_width(line_y1[0..x1].replace('\t', tabr()))
	ctx.gg.draw_rect_filled(x, this.y + (th * y1), wba1, th, color)
}

// Delete current line; Moving text to above line if necessary.
// Usages: Backspace on empty line or backspace when caret_x == 0
pub fn (mut this Textbox) delete_current_line() {
	this.lines.delete(this.caret_y)
	this.caret_y -= 1
	this.caret_x = this.lines[this.caret_y].len
}

// Key Down stuff:
fn (mut win Window) textbox_key_down(key gg.KeyCode, ev &gg.Event, mut com Textbox) {
	if com.not_editable || !com.is_selected {
		return
	}

	match key {
		.right {
			com.caret_x += 1
			com.sel = none
		}
		.left {
			com.caret_x -= 1
			com.sel = none
		}
		.up {
			if com.caret_y > 0 {
				com.caret_y -= 1
			}
			com.sel = none
		}
		.down {
			if com.caret_y < com.lines.len - 1 {
				com.caret_y += 1
			}
			com.sel = none
		}
		else {
			win.textbox_key_down_2(key, ev, mut com)
			com.sel = none
		}
	}
}

fn (mut win Window) textbox_key_down_2(key gg.KeyCode, ev &gg.Event, mut com Textbox) {
	mod := ev.modifiers
	if mod == 8 {
		// Windows Key
		return
	}

	if key == .f5 {
		com.fs = if win.font_size + com.fs >= 28 { 0 } else { com.fs + 2 }
		return
	}

	if key == .left_shift || key == .right_shift {
		win.shift_pressed = true
		return
	}

	is_ctrl := mod == 2
	com.ctrl_down = is_ctrl
	if is_ctrl {
		com.last_letter = key.str()
	}

	// Determine input action before firing before_text_change hooks once
	is_backspace := key == .backspace || (key == .invalid && ev.char_code == 8)
	mut enter := is_enter(key)
	mut letter := ''

	if !is_backspace {
		if ev.typ == .char {
			$if emscripten ? {
				if ev.char_code == 13 {
					enter = true
				}
			}
			if !enter && ev.char_code != 8 {
				letter = utf32_to_str(ev.char_code)
			}
		} else if key == .tab {
			letter = '\t'
		}
	}

	// Set last_letter before hooks so callbacks see the pending key
	if is_backspace {
		com.last_letter = 'backspace'
	} else if enter {
		com.last_letter = 'enter'
	} else if letter.len > 0 {
		com.last_letter = letter
	}

	// Single unified cancellation check (replaces duplicate checks across functions)
	if com.before_txtc_event_fn != none {
		if com.before_txtc_event_fn(mut win, *com) {
			return
		}
	}
	if invoke_text_change(com, win.graphics_context, 'before_text_change') {
		return
	}

	// Handle Backspace
	if is_backspace {
		if com.lines.len == 0 || (com.caret_x == 0 && com.caret_y == 0) {
			return
		}
		if com.caret_x > 0 {
			line := com.lines[com.caret_y]
			cx := if com.caret_x > line.len { line.len } else { com.caret_x }
			com.lines[com.caret_y] = line[..cx - 1] + line[cx..]
			com.caret_x = cx - 1
		} else {
			// Merge current line onto the end of the previous line
			line_text := com.lines[com.caret_y]
			com.delete_current_line()
			com.lines[com.caret_y] += line_text
		}
		invoke_text_change(com, win.graphics_context, 'text_change')
		return
	}

	// Ensure at least one line exists before editing
	if com.lines.len == 0 {
		com.lines << ''
		com.caret_y = 0
		com.caret_x = 0
	}

	// Handle Enter
	if enter {
		current_line := com.lines[com.caret_y]
		cx := if com.caret_x > current_line.len { current_line.len } else { com.caret_x }

		if cx == current_line.len && current_line.len > 0 {
			com.caret_y += 1
			mut tabs := 0
			for ch in current_line {
				if ch != `\t` {
					break
				}
				tabs++
			}
			com.lines.insert(com.caret_y, if tabs > 0 { '\t'.repeat(tabs) } else { '' })
			com.caret_x = tabs
		} else {
			com.lines[com.caret_y] = current_line[..cx]
			com.caret_y += 1
			com.lines.insert(com.caret_y, current_line[cx..])
			com.caret_x = 0
		}
		invoke_text_change(com, win.graphics_context, 'text_change')
		return
	}

	// Handle character / tab insertion
	if letter.len > 0 && !is_ctrl {
		line := com.lines[com.caret_y]
		if letter.len > 1 {
			mut myrunes := line.runes()
			cx := if com.caret_x > myrunes.len { myrunes.len } else { com.caret_x }
			myrunes.insert(cx, letter.runes())
			com.lines[com.caret_y] = myrunes.string()
			unsafe {
				myrunes.free()
			}
		} else {
			cx := if com.caret_x > line.len { line.len } else { com.caret_x }
			com.lines[com.caret_y] = line[..cx] + letter + line[cx..]
		}
		com.caret_x += 1
		invoke_text_change(com, win.graphics_context, 'text_change')
	}
}
