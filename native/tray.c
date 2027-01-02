// Windows notification-area (system tray) adapter. Blood polls for events from the
// UI thread; the UI library's message pump dispatches to the hidden window here.
// Other platforms compile the stubs at the bottom and report "unavailable".
#include <stddef.h>
#include <stdint.h>

// Keep in sync with the constants in tray.blood.
enum {
    EV_NONE = 0,
    EV_OPEN_APP = 1,
    EV_OPEN_SETTINGS = 2,
    EV_OPEN_PANEL = 3,
    EV_CLOSE_PANEL = 4,
    EV_EXIT = 5,
    EV_MINIMIZED = 6,
};

#ifdef _WIN32
#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#include <windows.h>
#include <shellapi.h>
#include <wchar.h>
#include <stdio.h>

#define TRAY_MSG (WM_APP + 20)
#define SHOW_MSG (WM_APP + 21)
#define TITLE_CAP 128

static HWND g_hwnd;
static HANDLE g_mutex;
static HICON g_icon;
static UINT g_taskbar_created;
static wchar_t g_app_title[TITLE_CAP];
static wchar_t g_panel_title[TITLE_CAP];
static uint32_t g_pending;
static ULONGLONG g_panel_seen;

static void widen(const uint8_t *text, size_t len, wchar_t *out) {
    int n = MultiByteToWideChar(CP_UTF8, 0, (const char *)text, (int)len, out, TITLE_CAP - 1);
    out[n > 0 ? n : 0] = L'\0';
}

typedef struct { const wchar_t *title; HWND found; } Find;

static BOOL CALLBACK match_title(HWND hwnd, LPARAM lp) {
    Find *find = (Find *)lp;
    wchar_t title[TITLE_CAP];
    GetWindowTextW(hwnd, title, TITLE_CAP);
    if (wcscmp(title, find->title) != 0) return TRUE;
    // Overlays share the app title; they are tool windows, the application is not.
    if (find->title == g_app_title && (GetWindowLongPtrW(hwnd, GWL_EXSTYLE) & WS_EX_TOOLWINDOW)) return TRUE;
    find->found = hwnd;
    return FALSE;
}

static HWND find_window(const wchar_t *title) {
    Find find = { title, NULL };
    EnumThreadWindows(GetCurrentThreadId(), match_title, (LPARAM)&find);
    return find.found;
}

static void add_icon(void) {
    NOTIFYICONDATAW data = { .cbSize = sizeof(data), .hWnd = g_hwnd, .uID = 1,
        .uFlags = NIF_MESSAGE | NIF_ICON | NIF_TIP, .uCallbackMessage = TRAY_MSG, .hIcon = g_icon };
    wcsncpy(data.szTip, g_app_title, 127);
    Shell_NotifyIconW(NIM_ADD, &data);
}

static void show_menu(void) {
    HMENU menu = CreatePopupMenu();
    if (!menu) return;
    AppendMenuW(menu, MF_STRING, EV_OPEN_APP, L"Open Flood Box");
    AppendMenuW(menu, MF_STRING, EV_OPEN_SETTINGS, L"Settings");
    AppendMenuW(menu, MF_SEPARATOR, 0, NULL);
    AppendMenuW(menu, MF_STRING, EV_EXIT, L"Exit");
    POINT at;
    GetCursorPos(&at);
    // Required so the menu closes when the user clicks elsewhere.
    SetForegroundWindow(g_hwnd);
    UINT choice = TrackPopupMenu(menu, TPM_RETURNCMD | TPM_NONOTIFY | TPM_RIGHTBUTTON | TPM_BOTTOMALIGN,
        at.x, at.y, 0, g_hwnd, NULL);
    PostMessageW(g_hwnd, WM_NULL, 0, 0);
    DestroyMenu(menu);
    if (choice) g_pending = choice;
}

static LRESULT CALLBACK tray_proc(HWND hwnd, UINT msg, WPARAM wp, LPARAM lp) {
    if (msg == TRAY_MSG) {
        if (lp == WM_LBUTTONUP) {
            // Clicking the icon takes focus from the panel, which may already have hidden it.
            g_pending = GetTickCount64() - g_panel_seen < 500 ? EV_CLOSE_PANEL : EV_OPEN_PANEL;
        } else if (lp == WM_RBUTTONUP) {
            show_menu();
        }
        return 0;
    }
    if (msg == SHOW_MSG) { g_pending = EV_OPEN_APP; return 0; }
    if (g_taskbar_created && msg == g_taskbar_created) { add_icon(); return 0; }
    return DefWindowProcW(hwnd, msg, wp, lp);
}

// Returns 1 when the icon is installed, 2 when another instance already runs, 0 on failure.
int32_t flood_box_tray_start(const uint8_t *app, size_t app_len, const uint8_t *panel, size_t panel_len) {
    widen(app, app_len, g_app_title);
    widen(panel, panel_len, g_panel_title);
    g_mutex = CreateMutexW(NULL, FALSE, g_app_title);
    if (g_mutex && GetLastError() == ERROR_ALREADY_EXISTS) {
        HWND other = FindWindowW(g_app_title, NULL);
        if (other) {
            DWORD pid = 0;
            GetWindowThreadProcessId(other, &pid);
            AllowSetForegroundWindow(pid);
            PostMessageW(other, SHOW_MSG, 0, 0);
        }
        CloseHandle(g_mutex);
        g_mutex = NULL;
        return 2;
    }
    wchar_t exe[MAX_PATH];
    if (GetModuleFileNameW(NULL, exe, MAX_PATH)) ExtractIconExW(exe, 0, NULL, &g_icon, 1);
    if (!g_icon) g_icon = LoadIconW(NULL, IDI_APPLICATION);
    WNDCLASSW wc = { .lpfnWndProc = tray_proc, .hInstance = GetModuleHandleW(NULL), .lpszClassName = g_app_title };
    if (!RegisterClassW(&wc)) return 0;
    // A hidden top-level window (not message-only) so it receives TaskbarCreated.
    g_hwnd = CreateWindowExW(WS_EX_TOOLWINDOW, g_app_title, L"", WS_POPUP, 0, 0, 0, 0, NULL, NULL, wc.hInstance, NULL);
    if (!g_hwnd) return 0;
    g_taskbar_created = RegisterWindowMessageW(L"TaskbarCreated");
    add_icon();
    return 1;
}

uint32_t flood_box_tray_poll(uint32_t minimize_to_tray) {
    HWND panel = find_window(g_panel_title);
    if (panel && IsWindowVisible(panel)) g_panel_seen = GetTickCount64();
    uint32_t event = g_pending;
    g_pending = EV_NONE;
    {
        static int last = -1;
        HWND a = find_window(g_app_title);
        int now = a ? (IsWindowVisible(a) ? 1 : 0) | (IsIconic(a) ? 2 : 0) : 8;
        static uint32_t lm = 99; if (now != last || event || minimize_to_tray != lm) { fprintf(stderr, "DBG t=%llu state=%d->%d pending=%u flags=%u\n", GetTickCount64(), last, now, event, minimize_to_tray); fflush(stderr); last = now; lm = minimize_to_tray; }
    }
    if (event == EV_NONE && (minimize_to_tray & 1)) {
        HWND app = find_window(g_app_title);
        if (0) { fprintf(stderr, "DBG iconic vis=%d h=%llu\n", IsWindowVisible(app), (unsigned long long)(uintptr_t)app); fflush(stderr); }
        if (app && IsWindowVisible(app) && IsIconic(app)) event = EV_MINIMIZED;
    }
    return event;
}

void flood_box_tray_focus_app(void) {
    HWND app = find_window(g_app_title);
    if (!app) return;
    fprintf(stderr, "DBG t=%llu focus_app\n", GetTickCount64()); fflush(stderr);
    if (IsIconic(app)) ShowWindow(app, SW_RESTORE);
    SetForegroundWindow(app);
}

// Anchors the panel to the bottom-right of the work area, next to the tray.
void flood_box_tray_focus_panel(void) {
    HWND panel = find_window(g_panel_title);
    if (!panel) return;
    POINT at;
    GetCursorPos(&at);
    MONITORINFO info = { .cbSize = sizeof(info) };
    RECT rect;
    if (GetMonitorInfoW(MonitorFromPoint(at, MONITOR_DEFAULTTONEAREST), &info) && GetWindowRect(panel, &rect)) {
        int width = rect.right - rect.left, height = rect.bottom - rect.top;
        SetWindowPos(panel, HWND_TOPMOST, info.rcWork.right - width - 12, info.rcWork.bottom - height - 12,
            0, 0, SWP_NOSIZE | SWP_NOACTIVATE);
    }
    SetForegroundWindow(panel);
}

void flood_box_tray_stop(void) {
    if (g_hwnd) {
        NOTIFYICONDATAW data = { .cbSize = sizeof(data), .hWnd = g_hwnd, .uID = 1 };
        Shell_NotifyIconW(NIM_DELETE, &data);
        DestroyWindow(g_hwnd);
        g_hwnd = NULL;
    }
    if (g_icon) { DestroyIcon(g_icon); g_icon = NULL; }
    if (g_mutex) { CloseHandle(g_mutex); g_mutex = NULL; }
}
#else
int32_t flood_box_tray_start(const uint8_t *app, size_t app_len, const uint8_t *panel, size_t panel_len) {
    (void)app; (void)app_len; (void)panel; (void)panel_len;
    return 0;
}
uint32_t flood_box_tray_poll(uint32_t minimize_to_tray) { (void)minimize_to_tray; return EV_NONE; }
void flood_box_tray_focus_app(void) {}
void flood_box_tray_focus_panel(void) {}
void flood_box_tray_stop(void) {}
#endif
