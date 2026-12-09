module iui

import gg as _

#flag -I @VMODROOT/extra/
#include "@VMODROOT/extra/winstuff.c"
#include "@VMODROOT/extra/sokol_patch.c"
#flag -lntdll
#flag -lwinmm

pub fn C.i_set_fps(val int)

pub fn C.i_set_power_save(val bool)

pub fn C.i_refresh_ui()

pub fn i_refresh_ui() {
	C.i_refresh_ui()
}

// Set Window FPS
pub fn set_window_fps(val int) {
	C.i_set_fps(val)
}

// Set Power Save
pub fn set_power_save(val bool) {
	C.i_set_power_save(val)
}
