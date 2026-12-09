#include <windows.h>
#include <stdio.h>
#include <wingdi.h>

// #include <commctrl.h> // Include this header for DefSubclassProc

// Note: TCC does not have timeapi.h
#ifndef _TIMEAPI_H
#define _TIMEAPI_H

#ifdef __V_GCC__
#include <timeapi.h> 
#else

/* Return codes */
#define TIMERR_NOERROR 0
#define TIMERR_NOCANDO 97

#ifndef WINAPI
#define WINAPI __stdcall
#endif

#ifndef UINT
typedef unsigned int UINT;
#endif

#ifndef MMRESULT
typedef unsigned int MMRESULT;
#endif

/* Function declarations */
MMRESULT WINAPI timeBeginPeriod(UINT uPeriod);
MMRESULT WINAPI timeEndPeriod(UINT uPeriod);

#endif /* __V_GCC__ */
#endif /* _TIMEAPI_H */

HWND get_hwnd();


HWND get_hwnd_2() {
	if (!_sapp.valid) {
		// return get_hwnd();
	}
	
	return (HWND)sapp_win32_get_hwnd();
}



// static iui__Window* wind;

static int not_sokol = 0;

// have these here so gcc don't complain
// VV_EXP int myiui_check_for_menuitem(iui__Window* w, int x, int y);
// bool iui_check_for_menuitem(iui__Window* w, int x, int y);
// VV_EXPORTED_SYMBOL voidptr iui_get_hwnd_2(iui__Window* win);

#define BUTTON_CLOSE 1

#pragma GCC diagnostic push
#pragma GCC diagnostic ignored "-Wimplicit-function-declaration"


// Borderless Window API
static WNDPROC originalWindowProc;

static LRESULT HandleNcHitTest(HWND hwnd, UINT uMsg, WPARAM wParam, LPARAM lParam) {
    LRESULT hit = originalWindowProc(hwnd, uMsg, wParam, lParam);
    if (hit == HTCLIENT) {
        POINT pt = { GET_X_LPARAM(lParam), GET_Y_LPARAM(lParam) };
        ScreenToClient(hwnd, &pt);

        // TODO: Check for our menubar
        if (pt.y < 30) { // Make the top 30 pixels draggable
            //if (myiui_check_for_menuitem(wind, pt.x, pt.y) == 1) {
            // if (iui__Window_check_for_menuitem((wind, pt.x, pt.y))) {
            //     return hit;
            //}
            return HTCAPTION;
        }
    }
    return hit;
}

static LRESULT HandleGetMinMaxInfo(LPARAM lParam) {
    MINMAXINFO* mmi = (MINMAXINFO*)lParam;
    RECT workArea;
    SystemParametersInfo(SPI_GETWORKAREA, 0, &workArea, 0);
    mmi->ptMaxPosition.y = workArea.top;
    mmi->ptMaxSize.y = workArea.bottom - workArea.top + 6;
    return 0;
}

static LRESULT HandleNcRButtonUp(HWND hwnd, UINT uMsg, WPARAM wParam, LPARAM lParam) {
    // Display the system menu at the cursor position
    POINT pt = { GET_X_LPARAM(lParam), GET_Y_LPARAM(lParam) };
    HMENU hMenu = GetSystemMenu(hwnd, FALSE);
    if (hMenu) {
        TrackPopupMenu(hMenu, TPM_RIGHTBUTTON, pt.x, pt.y, 0, hwnd, NULL);
    }
    // Original case fell through to WM_SYSCOMMAND, which then fell through to originalWindowProc
    return originalWindowProc(hwnd, uMsg, wParam, lParam);
}

static LRESULT HandleSysCommand(HWND hwnd, UINT uMsg, WPARAM wParam, LPARAM lParam) {
    // Handle system menu commands
    if ((wParam & 0xFFF0) == SC_CLOSE) {
        PostMessage(hwnd, WM_CLOSE, 0, 0);
    } else if ((wParam & 0xFFF0) == SC_MINIMIZE) {
        ShowWindow(hwnd, SW_MINIMIZE);
    } else if ((wParam & 0xFFF0) == SC_MAXIMIZE) {
        ShowWindow(hwnd, IsZoomed(hwnd) ? SW_RESTORE : SW_MAXIMIZE);
    } else {
        return DefWindowProc(hwnd, uMsg, wParam, lParam);
    }
    // Original case broke out of switch to call originalWindowProc
    return originalWindowProc(hwnd, uMsg, wParam, lParam);
}

static LRESULT HandleNcCalcSize(HWND hwnd, UINT uMsg, WPARAM wParam, LPARAM lParam) {
    if (wParam == TRUE) {
        NCCALCSIZE_PARAMS* pncsp = (NCCALCSIZE_PARAMS*)lParam;
        pncsp->rgrc[0].top -= 6; // Adjust the top border
    }
    // Original case broke out of switch to call originalWindowProc
    return originalWindowProc(hwnd, uMsg, wParam, lParam);
}

LRESULT CALLBACK CustomWindowProc(HWND hwnd, UINT uMsg, WPARAM wParam, LPARAM lParam, UINT_PTR uIdSubclass, DWORD_PTR dwRefData) {
    switch (uMsg) {
        case WM_CREATE:
        case WM_PAINT:
            return originalWindowProc(hwnd, uMsg, wParam, lParam);

        case WM_NCHITTEST:
            return HandleNcHitTest(hwnd, uMsg, wParam, lParam);

        case WM_GETMINMAXINFO:
            return HandleGetMinMaxInfo(lParam);

        case WM_NCRBUTTONUP:
            return HandleNcRButtonUp(hwnd, uMsg, wParam, lParam);

        case WM_SYSCOMMAND:
            return HandleSysCommand(hwnd, uMsg, wParam, lParam);

        case WM_NCCALCSIZE:
            return HandleNcCalcSize(hwnd, uMsg, wParam, lParam);

        default:
            return originalWindowProc(hwnd, uMsg, wParam, lParam);
    }
}

void win_post_control_message(int val) {
	HWND hwnd = get_hwnd_2();
	if (val == 0) {
		PostMessage(hwnd, WM_CLOSE, 0, 0);
	} else if (val == 1) {
		ShowWindow(hwnd, SW_MINIMIZE);
	} else if (val == 2) {
		ShowWindow(hwnd, IsZoomed(hwnd) ? SW_RESTORE : SW_MAXIMIZE);
	} else {
	}
}
#pragma GCC diagnostic pop

// Modify the window style to make it borderless
void win_make_borderless() {
	HWND hwnd = get_hwnd_2();
	LONG style = GetWindowLong(hwnd, GWL_STYLE);
	style &= ~(WS_CAPTION | WS_THICKFRAME);
	style |= WS_THICKFRAME;

	SetWindowLong(hwnd, GWL_STYLE, style);
	SetWindowPos(hwnd, NULL, 0, 0, 0, 0, SWP_NOMOVE | SWP_NOSIZE | SWP_NOZORDER | SWP_FRAMECHANGED);
	originalWindowProc = (WNDPROC)SetWindowLongPtr(hwnd, GWLP_WNDPROC, (LONG_PTR) CustomWindowProc);

	int width = 100;
	int height = 100;

	RECT rect;
	if (GetWindowRect(hwnd, &rect)) {
		width = rect.right - rect.left;
		height = rect.bottom - rect.top;
	}

	SetWindowPos(hwnd, NULL, 0, 0, width + 13, height + 28, SWP_NOMOVE | SWP_NOZORDER | SWP_NOACTIVATE);
}
// Borderless api end

int i_sleepy(int val) {
    timeBeginPeriod(val);
	Sleep(val);
	timeEndPeriod(val);
}