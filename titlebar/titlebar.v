module titlebar

import iui as ui

// Client Side Decoration support
pub fn make_borderless(win &ui.Window) {
	$if windows {
		win_make_borderless(win)
	}
}

pub fn switch_to_themed_controls() {
	// TODO Move this here
}

// .
pub fn create_window_controls(win &ui.Window) &ui.Panel {
	mut p := ui.Panel.new(layout: ui.FlowLayout.new(hgap: 0, vgap: 0))

	mut icon := -1
	mut font := -1

	$if filledwincontrols ? {
		icon = -2
		font = -2
	}

	mut min := ui.Button.new(icon: icon, text: '\uE937', font_size: 10)
	mut max := ui.Button.new(icon: icon, text: '\uE938', font_size: 10)
	mut xxx := ui.Button.new(
		icon:      icon
		text:      '\uE8BB'
		font_size: 10
		on_click:  fn (e &ui.MouseEvent) {
			win_post_control_message(0)
		}
	)

	min.border_radius = -1
	max.border_radius = -1
	xxx.border_radius = -1

	min.font = font
	max.font = font
	xxx.font = font

	min.subscribe_event('mouse_up', fn (e &ui.MouseEvent) {
		win_post_control_message(1)
	})

	max.subscribe_event('mouse_up', fn (e &ui.MouseEvent) {
		win_post_control_message(2)
	})

	min.icon_width = 0
	min.icon_height = 1
	max.icon_width = 1
	max.icon_height = 1
	xxx.icon_width = 2
	xxx.icon_height = 1

	min.set_area_filled_state(false, .normal)
	max.set_area_filled_state(false, .normal)
	xxx.set_area_filled_state(false, .normal)

	min.set_bounds(0, 0, 40, 30)
	max.set_bounds(0, 0, 40, 30)
	xxx.set_bounds(0, 0, 40, 30)

	$if filledwincontrols ? {
		min.text = ' '
		max.text = ' '
		xxx.text = ' '
		min.set_bounds(20, 3, 24, 24)
		max.set_bounds(25, 3, 24, 24)
		xxx.set_bounds(35, 3, 24, 24)
	}

	p.add_child(min)
	p.add_child(max)
	p.add_child(xxx)
	p.z_index = 900
	p.set_bounds(win.graphics_context.gg.window_size().width - 121, win.bar.padding / 4, 121, 30)
	return p
}
