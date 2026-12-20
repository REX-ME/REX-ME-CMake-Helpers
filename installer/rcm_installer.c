#ifndef UNICODE
#define UNICODE
#endif
#ifndef _UNICODE
#define _UNICODE
#endif
#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#ifndef _WIN32_WINNT
#define _WIN32_WINNT 0x0601
#endif

#include <windows.h>
#include <shellapi.h>
#include <shlobj.h>
#include <strsafe.h>
#include <stdarg.h>
#include <stdbool.h>
#include <stddef.h>
#include <string.h>
#include <wchar.h>

#include "rcm_bundle.h"

#define REG_CMAKE_PATH   L"Software\\Kitware\\CMake\\Packages\\RCM"
#define REG_VENDOR       L"Software\\REX-ME"
#define REG_RCM_STATE    L"Software\\REX-ME\\RCM"
#define REG_RCM_MODULES  L"Software\\REX-ME\\RCM\\Modules"
#define REG_UNINST_BASE  L"Software\\Microsoft\\Windows\\CurrentVersion\\Uninstall"
#define PUBLISHER        L"REX-ME"

typedef struct {
    wchar_t displayName[256];
    wchar_t pkgId[128];
    wchar_t version[64];
    wchar_t baseDir[MAX_PATH];
    wchar_t cmakeDir[MAX_PATH];
    wchar_t selfExe[MAX_PATH];
    wchar_t uninstExe[MAX_PATH];
} Context;

typedef struct {
    wchar_t name[128];
    wchar_t file[MAX_PATH];
    wchar_t path[MAX_PATH];
} ModuleW;

static HANDLE g_out = NULL;

/* GUI subsystem has no console of its own: use redirected stdout or attach to the parent's. */
static void InitConsole(void) {
    HANDLE h = GetStdHandle(STD_OUTPUT_HANDLE);
    if (h && h != INVALID_HANDLE_VALUE) {
        g_out = h;
        return;
    }
    if (AttachConsole(ATTACH_PARENT_PROCESS)) {
        h = CreateFileW(L"CONOUT$", GENERIC_WRITE, FILE_SHARE_WRITE, NULL, OPEN_EXISTING, 0, NULL);
        if (h != INVALID_HANDLE_VALUE) g_out = h;
    }
}

static void VLog(const wchar_t* fmt, va_list ap) {
    if (!g_out) return;
    wchar_t buf[1024];
    StringCchVPrintfW(buf, ARRAYSIZE(buf), fmt, ap);
    DWORD len = (DWORD)wcslen(buf), written = 0, mode = 0;
    if (GetConsoleMode(g_out, &mode)) {
        WriteConsoleW(g_out, buf, len, &written, NULL);
    } else {
        char utf8[4096]; /* redirected to file/pipe */
        int n = WideCharToMultiByte(CP_UTF8, 0, buf, (int)len, utf8, sizeof(utf8), NULL, NULL);
        if (n > 0) WriteFile(g_out, utf8, (DWORD)n, &written, NULL);
    }
}

static void Log(const wchar_t* fmt, ...) {
    va_list ap;
    va_start(ap, fmt);
    VLog(fmt, ap);
    va_end(ap);
}

static void Notify(bool silent, const wchar_t* title, UINT icon, const wchar_t* fmt, ...) {
    wchar_t msg[1024];
    va_list ap;
    va_start(ap, fmt);
    StringCchVPrintfW(msg, ARRAYSIZE(msg), fmt, ap);
    va_end(ap);
    Log(L"%ls\n", msg);
    if (!silent) MessageBoxW(NULL, msg, title, MB_OK | icon);
}

static bool Utf8ToWide(const char* s, wchar_t* out, int cap) {
    return MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS, s, -1, out, cap) > 0;
}

static bool PathJoin(wchar_t* out, size_t cap, const wchar_t* a, const wchar_t* b) {
    return SUCCEEDED(StringCchPrintfW(out, cap, L"%ls\\%ls", a, b));
}

static bool FileExistsW(const wchar_t* path) {
    DWORD attr = GetFileAttributesW(path);
    return attr != INVALID_FILE_ATTRIBUTES && !(attr & FILE_ATTRIBUTE_DIRECTORY);
}

static bool EnsureDirectory(const wchar_t* path) {
    int rc = SHCreateDirectoryExW(NULL, path, NULL);
    return rc == ERROR_SUCCESS || rc == ERROR_ALREADY_EXISTS || rc == ERROR_FILE_EXISTS;
}

/* Write to <path>.tmp, then replace: a failed write never leaves a truncated module behind. */
static bool WriteFileAtomic(const wchar_t* path, const void* data, size_t size) {
    wchar_t tmp[MAX_PATH];
    if (FAILED(StringCchPrintfW(tmp, ARRAYSIZE(tmp), L"%ls.tmp", path))) return false;

    HANDLE h = CreateFileW(tmp, GENERIC_WRITE, 0, NULL, CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, NULL);
    if (h == INVALID_HANDLE_VALUE) return false;

    bool ok = true;
    const BYTE* p = (const BYTE*)data;
    size_t left = size;
    while (left > 0) {
        DWORD chunk = left > 0x10000000u ? 0x10000000u : (DWORD)left;
        DWORD written = 0;
        if (!WriteFile(h, p, chunk, &written, NULL) || written == 0) { ok = false; break; }
        p += written;
        left -= written;
    }
    CloseHandle(h);

    if (ok) ok = MoveFileExW(tmp, path, MOVEFILE_REPLACE_EXISTING | MOVEFILE_WRITE_THROUGH) != 0;
    if (!ok) DeleteFileW(tmp);
    return ok;
}

static bool FileHasContent(const wchar_t* path, const unsigned char* data, size_t size) {
    HANDLE h = CreateFileW(path, GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE,
                           NULL, OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, NULL);
    if (h == INVALID_HANDLE_VALUE) return false;

    LARGE_INTEGER fs;
    bool same = GetFileSizeEx(h, &fs) && (unsigned long long)fs.QuadPart == (unsigned long long)size;

    unsigned char buf[8192];
    size_t off = 0;
    while (same && off < size) {
        size_t rest = size - off;
        DWORD want = (DWORD)(rest < sizeof(buf) ? rest : sizeof(buf));
        DWORD got = 0;
        if (!ReadFile(h, buf, want, &got, NULL) || got != want || memcmp(buf, data + off, got) != 0)
            same = false;
        off += got;
    }
    CloseHandle(h);
    return same;
}

static bool RegSetStr(const wchar_t* subKey, const wchar_t* name, const wchar_t* data) {
    HKEY hKey;
    if (RegCreateKeyExW(HKEY_CURRENT_USER, subKey, 0, NULL, 0, KEY_SET_VALUE, NULL, &hKey, NULL) != ERROR_SUCCESS)
        return false;
    DWORD bytes = (DWORD)((wcslen(data) + 1) * sizeof(wchar_t));
    LSTATUS r = RegSetValueExW(hKey, name, 0, REG_SZ, (const BYTE*)data, bytes);
    RegCloseKey(hKey);
    return r == ERROR_SUCCESS;
}

static bool RegSetDword(const wchar_t* subKey, const wchar_t* name, DWORD value) {
    HKEY hKey;
    if (RegCreateKeyExW(HKEY_CURRENT_USER, subKey, 0, NULL, 0, KEY_SET_VALUE, NULL, &hKey, NULL) != ERROR_SUCCESS)
        return false;
    LSTATUS r = RegSetValueExW(hKey, name, 0, REG_DWORD, (const BYTE*)&value, sizeof(value));
    RegCloseKey(hKey);
    return r == ERROR_SUCCESS;
}

static bool RegGetStr(const wchar_t* subKey, const wchar_t* name, wchar_t* out, DWORD outChars) {
    DWORD bytes = outChars * sizeof(wchar_t);
    return RegGetValueW(HKEY_CURRENT_USER, subKey, name, RRF_RT_REG_SZ, NULL, out, &bytes) == ERROR_SUCCESS;
}

static bool RegValueExists(const wchar_t* subKey, const wchar_t* name) {
    return RegGetValueW(HKEY_CURRENT_USER, subKey, name, RRF_RT_ANY, NULL, NULL, NULL) == ERROR_SUCCESS;
}

/* Per module: Modules\<name>\Version and Modules\<name>\Owners\<pkgId> (which packages installed it). */
static void ModuleKeyPath(wchar_t* out, size_t cap, const wchar_t* mod, bool owners) {
    StringCchPrintfW(out, cap, owners ? L"%ls\\%ls\\Owners" : L"%ls\\%ls", REG_RCM_MODULES, mod);
}

static bool ModuleGetVersion(const wchar_t* mod, wchar_t* out, DWORD chars) {
    wchar_t key[512];
    ModuleKeyPath(key, ARRAYSIZE(key), mod, false);
    return RegGetStr(key, L"Version", out, chars);
}

static void ModuleSetVersion(const wchar_t* mod, const wchar_t* version) {
    wchar_t key[512];
    ModuleKeyPath(key, ARRAYSIZE(key), mod, false);
    RegSetStr(key, L"Version", version);
}

static void ModuleAddOwner(const wchar_t* mod, const wchar_t* pkgId) {
    wchar_t key[512];
    ModuleKeyPath(key, ARRAYSIZE(key), mod, true);
    RegSetStr(key, pkgId, L"1");
}

/* Returns the number of remaining owners. */
static DWORD ModuleRemoveOwner(const wchar_t* mod, const wchar_t* pkgId) {
    wchar_t key[512];
    ModuleKeyPath(key, ARRAYSIZE(key), mod, true);
    DWORD remaining = 0;
    HKEY h;
    if (RegOpenKeyExW(HKEY_CURRENT_USER, key, 0, KEY_SET_VALUE | KEY_QUERY_VALUE, &h) == ERROR_SUCCESS) {
        RegDeleteValueW(h, pkgId);
        RegQueryInfoKeyW(h, NULL, NULL, NULL, NULL, NULL, NULL, &remaining, NULL, NULL, NULL, NULL);
        RegCloseKey(h);
    }
    return remaining;
}

static void UninstallKeyPath(wchar_t* out, size_t cap, const wchar_t* id) {
    StringCchPrintfW(out, cap, L"%ls\\RCM_%ls", REG_UNINST_BASE, id);
}

/* Prefix alone is not enough: only touch entries that are really ours. */
static bool IsOurUninstallEntry(const wchar_t* subKeyName) {
    wchar_t path[512], publisher[64] = L"";
    StringCchPrintfW(path, ARRAYSIZE(path), L"%ls\\%ls", REG_UNINST_BASE, subKeyName);
    return RegGetStr(path, L"Publisher", publisher, ARRAYSIZE(publisher)) && wcscmp(publisher, PUBLISHER) == 0;
}

static void DeleteAllRcmUninstallEntries(void) {
    HKEY root;
    if (RegOpenKeyExW(HKEY_CURRENT_USER, REG_UNINST_BASE, 0, KEY_READ | KEY_WRITE, &root) != ERROR_SUCCESS)
        return;

    wchar_t sub[256];
    DWORD index = 0;
    for (;;) {
        DWORD len = ARRAYSIZE(sub);
        LSTATUS r = RegEnumKeyExW(root, index, sub, &len, NULL, NULL, NULL, NULL);
        if (r == ERROR_NO_MORE_ITEMS) break;
        if (r == ERROR_SUCCESS && wcsncmp(sub, L"RCM_", 4) == 0 && IsOurUninstallEntry(sub)) {
            if (RegDeleteTreeW(root, sub) == ERROR_SUCCESS) continue; /* enumeration index stays valid */
        }
        index++;
    }
    RegCloseKey(root);
}

static void FullRegistryCleanup(void) {
    DeleteAllRcmUninstallEntries();
    RegDeleteTreeW(HKEY_CURRENT_USER, REG_CMAKE_PATH);
    RegDeleteTreeW(HKEY_CURRENT_USER, REG_RCM_STATE);
    RegDeleteKeyW(HKEY_CURRENT_USER, REG_VENDOR); /* fails if not empty, which is intended */
}

static int CountInstalledModules(const wchar_t* cmakeDir) {
    wchar_t pattern[MAX_PATH];
    if (!PathJoin(pattern, ARRAYSIZE(pattern), cmakeDir, L"RCM_*.cmake")) return 0;

    WIN32_FIND_DATAW fd;
    HANDLE h = FindFirstFileW(pattern, &fd);
    if (h == INVALID_HANDLE_VALUE) return 0;

    int count = 0;
    do {
        if (!(fd.dwFileAttributes & FILE_ATTRIBUTE_DIRECTORY)) count++;
    } while (FindNextFileW(h, &fd));
    FindClose(h);
    return count;
}

static bool EntryPath(const Context* c, size_t i, wchar_t* path, size_t cap) {
    wchar_t file[MAX_PATH];
    return Utf8ToWide(RCM_ENTRIES[i].filename, file, ARRAYSIZE(file)) && PathJoin(path, cap, c->cmakeDir, file);
}

/* Prebuilt tools of a module live in <cmakeDir>\bin\<os>-<arch>\; RCM_TOOLS stores them with '/' separators. */
static bool toolPath(const Context* c, size_t i, wchar_t* out, size_t cap) {
    wchar_t rel[MAX_PATH];
    if (!Utf8ToWide(RCM_TOOLS[i].filename, rel, ARRAYSIZE(rel))) return false;
    for (wchar_t* p = rel; *p; p++) {
        if (*p == L'/') *p = L'\\';
    }
    return PathJoin(out, cap, c->cmakeDir, rel);
}

static bool toolBelongsTo(size_t i, const wchar_t* moduleName) {
    wchar_t owner[128];
    return Utf8ToWide(RCM_TOOLS[i].name, owner, ARRAYSIZE(owner)) && wcscmp(owner, moduleName) == 0;
}

/* Returns false on error (already reported); sets *changed if a file was written. */
static bool installTools(const Context* c, const wchar_t* moduleName, bool silent, bool* changed) {
    for (size_t i = 0; i < RCM_TOOL_COUNT; i++) {
        if (!toolBelongsTo(i, moduleName)) continue;

        wchar_t path[MAX_PATH], dir[MAX_PATH];
        if (!toolPath(c, i, path, ARRAYSIZE(path))) {
            Notify(silent, c->displayName, MB_ICONERROR, L"Invalid tool path in package (index %u).", (unsigned)i);
            return false;
        }
        if (FileHasContent(path, RCM_TOOLS[i].data, RCM_TOOLS[i].size)) continue;

        StringCchCopyW(dir, ARRAYSIZE(dir), path);
        wchar_t* slash = wcsrchr(dir, L'\\');
        if (slash) *slash = L'\0';

        if (!EnsureDirectory(dir) || !WriteFileAtomic(path, RCM_TOOLS[i].data, RCM_TOOLS[i].size)) {
            Notify(silent, c->displayName, MB_ICONERROR, L"Failed to write tool:\n%ls", path);
            return false;
        }
        *changed = true;
    }
    return true;
}

static void removeTools(const Context* c, const wchar_t* moduleName) {
    for (size_t i = 0; i < RCM_TOOL_COUNT; i++) {
        if (!toolBelongsTo(i, moduleName)) continue;

        wchar_t path[MAX_PATH];
        if (!toolPath(c, i, path, ARRAYSIZE(path))) continue;
        DeleteFileW(path);

        wchar_t* slash = wcsrchr(path, L'\\');
        if (slash) {
            *slash = L'\0';
            RemoveDirectoryW(path); /* fails if not empty, which is intended */
        }
    }
    wchar_t binDir[MAX_PATH];
    if (PathJoin(binDir, ARRAYSIZE(binDir), c->cmakeDir, L"bin")) RemoveDirectoryW(binDir);
}

static bool WriteEntryFiles(const Context* c) {
    bool ok = true;
    for (size_t i = 0; i < RCM_ENTRY_COUNT; i++) {
        wchar_t path[MAX_PATH];
        ok = ok && EntryPath(c, i, path, ARRAYSIZE(path))
                && WriteFileAtomic(path, RCM_ENTRIES[i].data, RCM_ENTRIES[i].size);
    }
    return ok;
}

static void DeleteEntryFiles(const Context* c) {
    for (size_t i = 0; i < RCM_ENTRY_COUNT; i++) {
        wchar_t path[MAX_PATH];
        if (EntryPath(c, i, path, ARRAYSIZE(path))) DeleteFileW(path);
    }
    RemoveDirectoryW(c->cmakeDir);
}

static bool InitContext(Context* c) {
    wchar_t localAppData[MAX_PATH];
    wchar_t uninstName[160];

    if (!Utf8ToWide(RCM_APP_DISPLAY_NAME, c->displayName, ARRAYSIZE(c->displayName))) return false;
    if (!Utf8ToWide(RCM_PACKAGE_ID, c->pkgId, ARRAYSIZE(c->pkgId))) return false;
    if (!Utf8ToWide(RCM_VERSION, c->version, ARRAYSIZE(c->version))) return false;

    if (FAILED(SHGetFolderPathW(NULL, CSIDL_LOCAL_APPDATA, NULL, SHGFP_TYPE_CURRENT, localAppData))) return false;

    if (!PathJoin(c->baseDir, ARRAYSIZE(c->baseDir), localAppData, L"RCM")) return false;
    if (!PathJoin(c->cmakeDir, ARRAYSIZE(c->cmakeDir), c->baseDir, L"cmake")) return false;
    if (FAILED(StringCchPrintfW(uninstName, ARRAYSIZE(uninstName), L"uninstall_%ls.exe", c->pkgId))) return false;
    if (!PathJoin(c->uninstExe, ARRAYSIZE(c->uninstExe), c->baseDir, uninstName)) return false;

    DWORD n = GetModuleFileNameW(NULL, c->selfExe, ARRAYSIZE(c->selfExe));
    return n > 0 && n < ARRAYSIZE(c->selfExe);
}

static bool ResolveModule(const Context* c, size_t i, ModuleW* m) {
    return Utf8ToWide(RCM_MODULES[i].name, m->name, ARRAYSIZE(m->name))
        && Utf8ToWide(RCM_MODULES[i].filename, m->file, ARRAYSIZE(m->file))
        && PathJoin(m->path, ARRAYSIZE(m->path), c->cmakeDir, m->file);
}

static int DoInstall(const Context* c, bool silent) {
    if (!EnsureDirectory(c->cmakeDir)) {
        Notify(silent, c->displayName, MB_ICONERROR, L"Could not create directory:\n%ls", c->cmakeDir);
        return 1;
    }

    for (size_t i = 0; i < RCM_MODULE_COUNT; i++) {
        ModuleW m;
        if (!ResolveModule(c, i, &m)) {
            Notify(silent, c->displayName, MB_ICONERROR, L"Invalid module name in package (index %u).", (unsigned)i);
            return 1;
        }

        wchar_t oldVer[64] = L"";
        bool exists    = FileExistsW(m.path);
        bool hasVer    = ModuleGetVersion(m.name, oldVer, ARRAYSIZE(oldVer));
        bool identical = exists && FileHasContent(m.path, RCM_MODULES[i].data, RCM_MODULES[i].size);

        bool toolsChanged = false;
        if (!installTools(c, m.name, silent, &toolsChanged)) return 1;

        if (identical) {
            if (toolsChanged) Log(L"[^] Updating tools of module %ls (v%ls)\n", m.name, c->version);
            else              Log(L"[=] Module %ls is already up to date (v%ls)\n", m.name, c->version);
        } else {
            if (exists && hasVer) Log(L"[^] Updating module %ls: v%ls -> v%ls\n", m.name, oldVer, c->version);
            else if (exists)      Log(L"[^] Updating module %ls (v%ls)\n", m.name, c->version);
            else                  Log(L"[+] Installing module %ls (v%ls)\n", m.name, c->version);

            if (!WriteFileAtomic(m.path, RCM_MODULES[i].data, RCM_MODULES[i].size)) {
                Notify(silent, c->displayName, MB_ICONERROR, L"Failed to write CMake module file:\n%ls", m.path);
                return 1;
            }

            /* Keep the displayed version of an already installed single package in sync. */
            wchar_t single[512];
            UninstallKeyPath(single, ARRAYSIZE(single), m.name);
            if (RegValueExists(single, L"DisplayName"))
                RegSetStr(single, L"DisplayVersion", c->version);
        }

        ModuleSetVersion(m.name, c->version);
        ModuleAddOwner(m.name, c->pkgId);
    }

    if (!WriteEntryFiles(c)) {
        Notify(silent, c->displayName, MB_ICONERROR, L"Failed to write the RCM entry files.");
        return 1;
    }

    /* The uninstaller is a copy of this exe (skipped when we already are that copy). */
    if (_wcsicmp(c->selfExe, c->uninstExe) != 0 && !CopyFileW(c->selfExe, c->uninstExe, FALSE))
        Log(L"[!] Warning: could not copy the uninstaller (error %lu)\n", GetLastError());

    RegSetStr(REG_CMAKE_PATH, L"default", c->cmakeDir); /* CMake user package registry */

    wchar_t key[512], cmd[MAX_PATH + 40], quiet[MAX_PATH + 40];
    UninstallKeyPath(key, ARRAYSIZE(key), c->pkgId);
    StringCchPrintfW(cmd,   ARRAYSIZE(cmd),   L"\"%ls\" --uninstall", c->uninstExe);
    StringCchPrintfW(quiet, ARRAYSIZE(quiet), L"\"%ls\" --uninstall --silent", c->uninstExe);

    RegSetStr(key, L"DisplayName", c->displayName);
    RegSetStr(key, L"DisplayVersion", c->version);
    RegSetStr(key, L"Publisher", PUBLISHER);
    RegSetStr(key, L"UninstallString", cmd);
    RegSetStr(key, L"QuietUninstallString", quiet);
    RegSetStr(key, L"DisplayIcon", c->uninstExe);
    RegSetStr(key, L"InstallLocation", c->baseDir);
    RegSetDword(key, L"NoModify", 1);
    RegSetDword(key, L"NoRepair", 1);

    Notify(silent, c->displayName, MB_ICONINFORMATION,
           L"%ls (v%ls) was installed successfully!\nYou can now use find_package(RCM) anywhere.\n\nInstalled to: %ls",
           c->displayName, c->version, c->cmakeDir);
    return 0;
}

/* A running exe cannot delete itself: a detached cmd waits (ping as sleep) and cleans up.
   It runs in %TEMP% so it does not hold the directory it is about to remove. */
static void SpawnCleanup(const Context* c, bool removeAll) {
    wchar_t cmd[MAX_PATH * 3];
    if (removeAll) {
        StringCchPrintfW(cmd, ARRAYSIZE(cmd),
            L"cmd.exe /d /s /c \"ping -n 3 127.0.0.1 >nul & rmdir /s /q \"%ls\"\"", c->baseDir);
    } else {
        StringCchPrintfW(cmd, ARRAYSIZE(cmd),
            L"cmd.exe /d /s /c \"ping -n 3 127.0.0.1 >nul & del /f /q \"%ls\" & rmdir \"%ls\" 2>nul\"",
            c->uninstExe, c->baseDir);
    }

    wchar_t cwd[MAX_PATH];
    DWORD n = GetTempPathW(ARRAYSIZE(cwd), cwd);
    const wchar_t* workDir = (n > 0 && n < ARRAYSIZE(cwd)) ? cwd : NULL;

    STARTUPINFOW si = { .cb = sizeof(si), .dwFlags = STARTF_USESHOWWINDOW, .wShowWindow = SW_HIDE };
    PROCESS_INFORMATION pi = { 0 };
    if (CreateProcessW(NULL, cmd, NULL, NULL, FALSE, CREATE_NO_WINDOW, NULL, workDir, &si, &pi)) {
        CloseHandle(pi.hProcess);
        CloseHandle(pi.hThread);
    }
}

static int DoUninstall(const Context* c, bool silent) {
    if (!silent) {
        wchar_t msg[512];
        if (RCM_IS_ALL)
            StringCchPrintfW(msg, ARRAYSIZE(msg),
                L"Do you really want to remove \"%ls\" and all installed RCM packages?", c->displayName);
        else
            StringCchPrintfW(msg, ARRAYSIZE(msg),
                L"Do you really want to uninstall \"%ls\"?", c->displayName);
        if (MessageBoxW(NULL, msg, c->displayName, MB_YESNO | MB_ICONQUESTION) != IDYES) return 0;
    }

    bool removeAll = RCM_IS_ALL;

    if (!removeAll) {
        for (size_t i = 0; i < RCM_MODULE_COUNT; i++) {
            ModuleW m;
            if (!ResolveModule(c, i, &m)) continue;

            DWORD remaining = ModuleRemoveOwner(m.name, c->pkgId);
            if (remaining > 0) {
                Log(L"[=] Module %ls is kept (still required by %lu other package(s))\n", m.name, remaining);
            } else {
                Log(L"[-] Removing module %ls\n", m.name);
                DeleteFileW(m.path);
                removeTools(c, m.name);
                wchar_t modKey[512];
                ModuleKeyPath(modKey, ARRAYSIZE(modKey), m.name, false);
                RegDeleteTreeW(HKEY_CURRENT_USER, modKey);
            }
        }

        wchar_t key[512];
        UninstallKeyPath(key, ARRAYSIZE(key), c->pkgId);
        RegDeleteTreeW(HKEY_CURRENT_USER, key);

        if (CountInstalledModules(c->cmakeDir) == 0) removeAll = true;
    }

    if (removeAll) {
        DeleteEntryFiles(c);
        FullRegistryCleanup();
    }

    SpawnCleanup(c, removeAll);

    Notify(silent, c->displayName, MB_ICONINFORMATION, L"Uninstallation complete.");
    return 0;
}

int WINAPI WinMain(HINSTANCE hInst, HINSTANCE hPrev, LPSTR cmdLine, int nShow) {
    (void)hInst; (void)hPrev; (void)cmdLine; (void)nShow;

    InitConsole();

    Context ctx;
    if (!InitContext(&ctx)) {
        Notify(false, L"RCM", MB_ICONERROR, L"Initialization failed (invalid paths or package data).");
        return 1;
    }

    /* Launched as uninstall_*.exe (the installed copy) -> uninstall by default. */
    const wchar_t* base = wcsrchr(ctx.selfExe, L'\\');
    base = base ? base + 1 : ctx.selfExe;
    bool uninstall = _wcsnicmp(base, L"uninstall_", 10) == 0;
    bool silent = false;

    int argc = 0;
    LPWSTR* argv = CommandLineToArgvW(GetCommandLineW(), &argc);
    for (int i = 1; argv && i < argc; i++) {
        if (_wcsicmp(argv[i], L"--uninstall") == 0) uninstall = true;
        else if (_wcsicmp(argv[i], L"--silent") == 0 || _wcsicmp(argv[i], L"/S") == 0) silent = true;
        else if (_wcsicmp(argv[i], L"--help") == 0 || _wcsicmp(argv[i], L"/?") == 0) {
            Log(L"%ls v%ls\nUsage: %ls [--uninstall] [--silent]\n", ctx.displayName, ctx.version, base);
            LocalFree(argv);
            return 0;
        }
    }
    if (argv) LocalFree(argv);

    return uninstall ? DoUninstall(&ctx, silent) : DoInstall(&ctx, silent);
}