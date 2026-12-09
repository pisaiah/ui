module titlebar

#flag windows -luser32 -lcomctl32
#include <windows.h>

// #include <windowsx.h>
// #include <commctrl.h>

import iui as ui

// --- Win32 Structs ---
@[typedef]
struct C.POINT {
mut:
	x int
	y int
}

@[typedef]
struct C.RECT {
mut:
	left   int
	top    int
	right  int
	bottom int
}

@[typedef]
struct C.MINMAXINFO {
mut:
	ptReserved     C.POINT
	ptMaxSize      C.POINT
	ptMaxPosition  C.POINT
	ptMinTrackSize C.POINT
	ptMaxTrackSize C.POINT
}

@[typedef]
struct C.NCCALCSIZE_PARAMS {
mut:
	rgrc  [3]C.RECT
	lppos voidptr
}

// --- Win32 Function Declarations ---
type SubclassProc = fn (hwnd voidptr, uMsg u32, wParam uint, lParam int, uIdSubclass uint, dwRefData uint) int

fn C.SetWindowSubclass(hWnd voidptr, pfnSubclass SubclassProc, uIdSubclass uint, dwRefData uint) bool
fn C.RemoveWindowSubclass(hWnd voidptr, pfnSubclass SubclassProc, uIdSubclass uint) bool
fn C.DefSubclassProc(hWnd voidptr, uMsg u32, wParam uint, lParam int) int

fn C.ScreenToClient(hwnd voidptr, lpPoint &C.POINT) bool
fn C.SystemParametersInfoW(uiAction u32, uiParam u32, pvParam voidptr, fWinIni u32) bool
fn C.GetSystemMenu(hwnd voidptr, bRevert bool) voidptr
fn C.TrackPopupMenu(hMenu voidptr, uFlags u32, x int, y int, nReserved int, hwnd voidptr, prcRect &C.RECT) bool
fn C.PostMessageW(hwnd voidptr, Msg u32, wParam uint, lParam int) bool
fn C.ShowWindow(hwnd voidptr, nCmdShow int) bool
fn C.IsZoomed(hwnd voidptr) bool
fn C.DefWindowProcW(hwnd voidptr, Msg u32, wParam uint, lParam int) int
fn C.GetWindowLongW(hwnd voidptr, nIndex int) i32
fn C.SetWindowLongW(hwnd voidptr, nIndex int, dwNewLong i32) i32
// fn C.SetWindowPos(hwnd voidptr, hWndInsertAfter voidptr, X int, Y int, cx int, cy int, uFlags u32) bool
// fn C.GetWindowRect(hwnd voidptr, lpRect &C.RECT) bool

fn C.GET_X_LPARAM(lParam int) int
fn C.GET_Y_LPARAM(lParam int) int

// Placeholder for your external HWND getter
fn get_hwnd_2() voidptr

// --- Message Handlers ---

fn handle_nc_hit_test(hwnd voidptr, u_msg u32, w_param uint, l_param int) int {
	hit := C.DefSubclassProc(hwnd, u_msg, w_param, l_param)
	if hit == C.HTCLIENT {
		mut pt := C.POINT{
			x: C.GET_X_LPARAM(l_param)
			y: C.GET_Y_LPARAM(l_param)
		}
		C.ScreenToClient(hwnd, &pt)

		// TODO: Check for our menubar
		if pt.y < 30 { // Make the top 30 pixels draggable

			raw := C.GetWindowLongPtrW(hwnd, gwlp_userdata)
			if raw != 0 {
				mut state := unsafe { &ui.Window(voidptr(raw)) }
				if (state.check_for_menuitem(pt.x, pt.y) == 1) {
					return hit
				}
			}

			return C.HTCAPTION
		}
	}
	return hit
}

fn handle_get_min_max_info(l_param int) int {
	mut mmi := unsafe { &C.MINMAXINFO(l_param) }
	mut work_area := C.RECT{}
	C.SystemParametersInfoW(C.SPI_GETWORKAREA, 0, &work_area, 0)
	mmi.ptMaxPosition.y = work_area.top
	mmi.ptMaxSize.y = work_area.bottom - work_area.top + 6
	return 0
}

fn handle_nc_rbutton_up(hwnd voidptr, u_msg u32, w_param uint, l_param int) int {
	// Display the system menu at the cursor position
	pt := C.POINT{
		x: C.GET_X_LPARAM(l_param)
		y: C.GET_Y_LPARAM(l_param)
	}
	h_menu := C.GetSystemMenu(hwnd, false)
	if h_menu != unsafe { nil } {
		C.TrackPopupMenu(h_menu, C.TPM_RIGHTBUTTON, pt.x, pt.y, 0, hwnd, unsafe { nil })
	}
	return C.DefSubclassProc(hwnd, u_msg, w_param, l_param)
}

fn handle_sys_command(hwnd voidptr, u_msg u32, w_param uint, l_param int) int {
	// Handle system menu commands
	cmd := w_param & 0xFFF0
	if cmd == C.SC_CLOSE {
		C.PostMessageW(hwnd, C.WM_CLOSE, 0, 0)
	} else if cmd == C.SC_MINIMIZE {
		C.ShowWindow(hwnd, C.SW_MINIMIZE)
	} else if cmd == C.SC_MAXIMIZE {
		mode := if C.IsZoomed(hwnd) { C.SW_RESTORE } else { C.SW_MAXIMIZE }
		C.ShowWindow(hwnd, mode)
	} else {
		return C.DefWindowProcW(hwnd, u_msg, w_param, l_param)
	}
	return C.DefSubclassProc(hwnd, u_msg, w_param, l_param)
}

fn handle_nc_calc_size(hwnd voidptr, u_msg u32, w_param uint, l_param int) int {
	if w_param == 1 { // TRUE
		mut pncsp := unsafe { &C.NCCALCSIZE_PARAMS(l_param) }
		pncsp.rgrc[0].top -= 6 // Adjust the top border
	}
	return C.DefSubclassProc(hwnd, u_msg, w_param, l_param)
}

// --- Subclass Window Procedure ---

fn custom_window_proc(hwnd voidptr, u_msg u32, w_param uint, l_param int, u_id_subclass uint, dw_ref_data uint) int {
	match u_msg {
		u32(C.WM_CREATE), u32(C.WM_PAINT) {
			return C.DefSubclassProc(hwnd, u_msg, w_param, l_param)
		}
		u32(C.WM_NCHITTEST) {
			return handle_nc_hit_test(hwnd, u_msg, w_param, l_param)
		}
		u32(C.WM_GETMINMAXINFO) {
			return handle_get_min_max_info(l_param)
		}
		u32(C.WM_NCRBUTTONUP) {
			return handle_nc_rbutton_up(hwnd, u_msg, w_param, l_param)
		}
		u32(C.WM_SYSCOMMAND) {
			return handle_sys_command(hwnd, u_msg, w_param, l_param)
		}
		u32(C.WM_NCCALCSIZE) {
			return handle_nc_calc_size(hwnd, u_msg, w_param, l_param)
		}
		u32(C.WM_NCDESTROY) {
			C.RemoveWindowSubclass(hwnd, custom_window_proc, u_id_subclass)
			return C.DefSubclassProc(hwnd, u_msg, w_param, l_param)
		}
		else {
			return C.DefSubclassProc(hwnd, u_msg, w_param, l_param)
		}
	}
}

// Modify the window style to make it borderless
pub fn win_make_borderless(win &ui.Window) {
	hwnd := sapp_win32_get_hwnd()
	mut style := C.GetWindowLongW(hwnd, C.GWL_STYLE)
	style &= ~(C.WS_CAPTION | C.WS_THICKFRAME)
	style |= C.WS_THICKFRAME

	C.SetWindowLongW(hwnd, C.GWL_STYLE, style)
	C.SetWindowPos(hwnd, unsafe { nil }, 0, 0, 0, 0, C.SWP_NOMOVE | C.SWP_NOSIZE | C.SWP_NOZORDER | C.SWP_FRAMECHANGED)
	C.SetWindowSubclass(hwnd, custom_window_proc, 1, 0)

	// SetWindowLongPtr(hwnd, GWLP_USERDATA, reinterpret_cast<LONG_PTR>(pState));

	mut width := 100
	mut height := 100

	attach_state(hwnd, win)

	mut rect := C.RECT{}
	if C.GetWindowRect(hwnd, &rect) == 1 {
		width = rect.right - rect.left
		height = rect.bottom - rect.top
	}

	C.SetWindowPos(hwnd, unsafe { nil }, 0, 0, width + 13, height + 28, C.SWP_NOMOVE | C.SWP_NOZORDER | C.SWP_NOACTIVATE)
}

const gwlp_userdata = -21

fn C.SetWindowLongPtrW(hwnd voidptr, n_index int, dw_new_long int) int
fn C.GetWindowLongPtrW(hwnd voidptr, n_index int) int

fn attach_state(hwnd voidptr, state &ui.Window) {
	C.SetWindowLongPtrW(hwnd, gwlp_userdata, int(state))
}
