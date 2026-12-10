#include "adapter.h"
#include "policy.h"

#include <wincrypt.h>
#include <cstdarg>
#include <cstdio>
#include <cstring>
#include <cwchar>

namespace W76NppDpi
{
namespace
{
constexpr wchar_t dllName[] = L"w76dpi.dll";
constexpr BYTE expectedHash[] = {
	0x9c, 0xb2, 0x61, 0x44, 0xea, 0x2a, 0x48, 0xa0, 0x49, 0x11, 0x13, 0xff, 0xc0, 0x71, 0x88, 0x4c,
	0x04, 0x64, 0x1f, 0x8d, 0x7a, 0x14, 0xfc, 0xe6, 0x9e, 0x70, 0x25, 0x97, 0x61, 0x1c, 0x19, 0x73
};
constexpr char expectedHashText[] = "9cb26144ea2a48a0491113ffc071884c04641f8d7a14fce69e702597611c1973";

struct LastErrorGuard
{
	DWORD error = GetLastError();
	~LastErrorGuard() { SetLastError(error); }
};

struct Exports
{
	System system{};
	Window window{};
	Metric metric{};
	Rectangle rectangle{};
};

HANDLE traceFile = INVALID_HANDLE_VALUE;
Exports exports;
bool ready = false;

void trace(const char* format, ...)
{
	LastErrorGuard saved;
	char message[1600];
	va_list args;
	va_start(args, format);
	const int size = std::vsnprintf(message, sizeof(message) - 2, format, args);
	va_end(args);
	if (size < 0 || size >= static_cast<int>(sizeof(message) - 2))
		return;
	message[size] = '\r';
	message[size + 1] = '\n';
	DWORD written = 0;
	WriteFile(traceFile, message, static_cast<DWORD>(size + 2), &written, nullptr);
}

const char* routeName(Route route)
{
	switch (route)
	{
	case Route::provider: return "provider";
	case Route::unavailable: return "fallback-unavailable";
	case Route::outside_contract: return "fallback-outside-contract";
	case Route::rejected: return "fallback-provider-rejected";
	}
	return "unknown";
}

const char* attemptName(Route route)
{
	return route == Route::provider || route == Route::rejected ? "yes" : "no";
}

bool modulePath(HMODULE module, wchar_t (&path)[MAX_PATH])
{
	const DWORD size = GetModuleFileNameW(module, path, MAX_PATH);
	return size > 0 && size < MAX_PATH;
}

bool samePath(const wchar_t* expected, const wchar_t* observed)
{
	return CompareStringOrdinal(expected, -1, observed, -1, TRUE) == CSTR_EQUAL;
}

bool absoluteLocal(const wchar_t* path)
{
	return ((L'A' <= path[0] && path[0] <= L'Z') || (L'a' <= path[0] && path[0] <= L'z'))
		&& path[1] == L':' && path[2] == L'\\';
}

bool verifiedHash(HANDLE file)
{
	HCRYPTPROV context = 0;
	if (!CryptAcquireContextW(&context, nullptr, MS_ENH_RSA_AES_PROV_W, PROV_RSA_AES, CRYPT_VERIFYCONTEXT))
		return false;

	HCRYPTHASH hash = 0;
	bool verified = false;
	if (CryptCreateHash(context, CALG_SHA_256, 0, 0, &hash))
	{
		BYTE buffer[4096];
		DWORD count = 0;
		bool streamOkay = true;
		do
		{
			streamOkay = ReadFile(file, buffer, sizeof(buffer), &count, nullptr)
				&& (!count || CryptHashData(hash, buffer, count, 0));
		} while (streamOkay && count);
		BYTE digest[sizeof(expectedHash)];
		DWORD size = sizeof(digest);
		verified = streamOkay && CryptGetHashParam(hash, HP_HASHVAL, digest, &size, 0)
			&& size == sizeof(digest) && std::memcmp(digest, expectedHash, sizeof(digest)) == 0;
		CryptDestroyHash(hash);
	}
	CryptReleaseContext(context, 0);
	return verified;
}

bool verifiedFile(HANDLE file, const wchar_t* path)
{
	BY_HANDLE_FILE_INFORMATION info{};
	wchar_t finalPath[MAX_PATH + 4];
	const DWORD size = GetFinalPathNameByHandleW(file, finalPath, MAX_PATH + 4, FILE_NAME_NORMALIZED | VOLUME_NAME_DOS);
	return GetFileInformationByHandle(file, &info)
		&& !(info.dwFileAttributes & (FILE_ATTRIBUTE_REPARSE_POINT | FILE_ATTRIBUTE_DIRECTORY))
		&& info.nFileSizeHigh == 0 && info.nFileSizeLow == 43413
		&& size > 4 && size < MAX_PATH + 4 && std::wcsncmp(finalPath, L"\\\\?\\", 4) == 0
		&& samePath(path, finalPath + 4) && verifiedHash(file);
}

template<typename Fn>
bool bind(HMODULE module, const wchar_t* path, const char* name, Fn& out)
{
	const FARPROC proc = GetProcAddress(module, name);
	HMODULE owner = nullptr;
	wchar_t observed[MAX_PATH]{};
	const bool owned = proc && GetModuleHandleExW(
		GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS | GET_MODULE_HANDLE_EX_FLAG_UNCHANGED_REFCOUNT,
		reinterpret_cast<LPCWSTR>(proc), &owner)
		&& owner == module && modulePath(owner, observed) && samePath(path, observed);
	char pathUtf8[MAX_PATH * 3]{};
	WideCharToMultiByte(CP_UTF8, 0, observed, -1, pathUtf8, sizeof(pathUtf8), nullptr, nullptr);
	trace("LOADER export=%s address=%p owner_match=%d owner=\"%s\"", name,
		reinterpret_cast<void*>(proc), owned, pathUtf8);
	if (owned)
		out = reinterpret_cast<Fn>(reinterpret_cast<INT_PTR>(proc));
	return owned;
}

void load(const wchar_t* path)
{
	char pathUtf8[MAX_PATH * 3]{};
	WideCharToMultiByte(CP_UTF8, 0, path, -1, pathUtf8, sizeof(pathUtf8), nullptr, nullptr);
	trace("LOADER request=\"%s\" expected_sha256=%s flags=0x900", pathUtf8, expectedHashText);

	// Keep the verified file open without write or delete sharing during the load.
	const HANDLE file = CreateFileW(path, GENERIC_READ, FILE_SHARE_READ, nullptr, OPEN_EXISTING,
		FILE_FLAG_OPEN_REPARSE_POINT | FILE_FLAG_SEQUENTIAL_SCAN, nullptr);
	if (file == INVALID_HANDLE_VALUE)
	{
		trace("LOADER status=open-failed error=%lu", GetLastError());
		return;
	}
	if (!verifiedFile(file, path) || GetModuleHandleW(dllName))
	{
		trace("LOADER status=verification-rejected");
		CloseHandle(file);
		return;
	}

	const HMODULE module = LoadLibraryExW(path, nullptr, LOAD_LIBRARY_SEARCH_DLL_LOAD_DIR | LOAD_LIBRARY_SEARCH_SYSTEM32);
	if (!module)
	{
		trace("LOADER status=load-failed error=%lu", GetLastError());
		CloseHandle(file);
		return;
	}
	wchar_t loaded[MAX_PATH]{};
	Exports candidate;
	if (modulePath(module, loaded) && samePath(path, loaded)
		&& bind(module, path, "GetDpiForSystem", candidate.system)
		&& bind(module, path, "GetDpiForWindow", candidate.window)
		&& bind(module, path, "GetSystemMetricsForDpi", candidate.metric)
		&& bind(module, path, "AdjustWindowRectExForDpi", candidate.rectangle))
	{
		exports = candidate;
		ready = true;
		// Hold both the module and its verified file for the editor lifetime.
		trace("LOADER status=verified module=\"%s\" sha256=%s", pathUtf8, expectedHashText);
		return;
	}
	trace("LOADER status=owner-or-export-rejected");
	FreeLibrary(module);
	CloseHandle(file);
}

bool reviewedMetric(int index)
{
	switch (index)
	{
	case SM_CXEDGE: case SM_CYEDGE:
	case SM_CXFRAME: case SM_CYFRAME:
	case SM_CXPADDEDBORDER: case SM_CYCAPTION: case SM_CYMENU:
	case SM_CXVSCROLL: case SM_CYHSCROLL: case SM_CXHSCROLL: case SM_CYVSCROLL:
		return true;
	default:
		return false;
	}
}

bool reviewedRectangle(const RECT* rect, DWORD style, BOOL menu, DWORD ex, UINT dpi)
{
	if (!rect || !sampledDpi(dpi) || rect->right < rect->left || rect->bottom < rect->top)
		return false;
	if (menu)
		return style == WS_OVERLAPPEDWINDOW && ex == 0;
	// Exact ordinary captioned tuples exercised by M3.3-D.
	if (ex == 0)
		return style == WS_CAPTION || style == WS_OVERLAPPEDWINDOW
			|| style == (WS_OVERLAPPEDWINDOW | WS_HSCROLL | WS_VSCROLL);
	return (style == WS_OVERLAPPEDWINDOW && ex == WS_EX_CLIENTEDGE)
		|| (style == (WS_CAPTION | WS_SYSMENU) && ex == WS_EX_DLGMODALFRAME);
}

template<typename Fn>
auto capture(DWORD error, Fn fn)
{
	SetLastError(error);
	const auto value = fn();
	return Reading<decltype(fn())>{value, GetLastError()};
}

template<typename T>
void resultTrace(const char* api, const Decision<T>& decision, const char* arguments)
{
	trace("APP api=%s %s route=%s attempted=%s provider_result=%lld provider_raw_error=%lu result=%lld error=%lu",
		api, arguments, routeName(decision.route), attemptName(decision.route),
		static_cast<long long>(decision.attempt.value), static_cast<unsigned long>(decision.attempt.error),
		static_cast<long long>(decision.result.value), static_cast<unsigned long>(decision.result.error));
	SetLastError(decision.result.error);
}

void windowGeometry(HWND hwnd)
{
	LastErrorGuard saved;
	RECT outer{}, client{};
	const BOOL outerOkay = GetWindowRect(hwnd, &outer);
	const BOOL clientOkay = GetClientRect(hwnd, &client);
	char className[128]{};
	GetClassNameA(hwnd, className, sizeof(className));
	trace("DIAG geometry hwnd=%p class=\"%s\" outer_ok=%d outer=%ld,%ld,%ld,%ld client_ok=%d client=%ld,%ld,%ld,%ld",
		static_cast<void*>(hwnd), className, outerOkay, outer.left, outer.top, outer.right, outer.bottom,
		clientOkay, client.left, client.top, client.right, client.bottom);
}
}

void initialize()
{
	LastErrorGuard saved;
	wchar_t mode[2]{};
	if (GetEnvironmentVariableW(L"W76_NPP_DPI", mode, 2) != 1 || (mode[0] != L'0' && mode[0] != L'1'))
		return;

	wchar_t path[MAX_PATH]{};
	if (!modulePath(nullptr, path) || !absoluteLocal(path))
		return;
	wchar_t* filename = std::wcsrchr(path, L'\\') + 1;
	const size_t room = MAX_PATH - (filename - path);
	if (room < 48)
		return;
	std::swprintf(filename, room, L"w76dpi-trace-%lu.log", GetCurrentProcessId());
	traceFile = CreateFileW(path, FILE_APPEND_DATA, FILE_SHARE_READ, nullptr, CREATE_NEW, FILE_ATTRIBUTE_NORMAL, nullptr);
	if (traceFile == INVALID_HANDLE_VALUE)
		return;

	const HDC dc = GetDC(nullptr);
	const int x = dc ? GetDeviceCaps(dc, LOGPIXELSX) : 0;
	const int y = dc ? GetDeviceCaps(dc, LOGPIXELSY) : 0;
	if (dc)
		ReleaseDC(nullptr, dc);
	trace("DIAG pid=%lu opt_in=%d process_aware=%d gdi_dpi=%d,%d monitors=%d success_sentinel=0x%08lx",
		GetCurrentProcessId(), mode[0] == L'1', IsProcessDPIAware(), x, y, GetSystemMetrics(SM_CMONITORS),
		static_cast<unsigned long>(sentinel));
	if (mode[0] == L'1')
	{
		std::wmemcpy(filename, dllName, sizeof(dllName) / sizeof(*dllName));
		load(path);
	}
	else
		trace("LOADER status=disabled");
}

UINT system(System fallback)
{
	if (traceFile == INVALID_HANDLE_VALUE)
		return fallback();
	const auto decision = dispatch(ready, true, GetLastError(),
		[](DWORD e) { return capture(e, exports.system); },
		[&](DWORD e) { return capture(e, fallback); },
		[](UINT dpi) { return dpi != 0; });
	resultTrace("GetDpiForSystem", decision, "args=none");
	return decision.result.value;
}

UINT window(HWND hwnd, Window fallback, System systemFallback)
{
	const auto legacy = [&]() {
		if (hwnd)
			if (const UINT dpi = fallback(hwnd))
				return dpi;
		return systemFallback();
	};
	if (traceFile == INVALID_HANDLE_VALUE)
		return legacy();

	const DWORD incoming = GetLastError();
	DWORD owner = 0;
	const bool owned = hwnd && GetWindowThreadProcessId(hwnd, &owner) && owner == GetCurrentProcessId();
	if (owned)
		windowGeometry(hwnd);
	const auto decision = dispatch(ready, owned, incoming,
		[&](DWORD e) { return capture(e, [&] { return exports.window(hwnd); }); },
		[&](DWORD e) { return capture(e, legacy); },
		[](UINT dpi) { return dpi != 0; });
	char args[96];
	std::snprintf(args, sizeof(args), "hwnd=%p owned=%d", static_cast<void*>(hwnd), owned);
	resultTrace("GetDpiForWindow", decision, args);
	return decision.result.value;
}

int metric(int index, UINT dpi, Metric fallback)
{
	if (traceFile == INVALID_HANDLE_VALUE)
		return fallback(index, dpi);
	const auto decision = dispatch(ready, reviewedMetric(index) && sampledDpi(dpi), GetLastError(),
		[&](DWORD e) { return capture(e, [&] { return exports.metric(index, dpi); }); },
		[&](DWORD e) { return capture(e, [&] { return fallback(index, dpi); }); },
		[](int value) { return value >= 0; });
	char args[96];
	std::snprintf(args, sizeof(args), "index=%d dpi=%u", index, dpi);
	resultTrace("GetSystemMetricsForDpi", decision, args);
	return decision.result.value;
}

BOOL rectangle(LPRECT rect, DWORD style, BOOL menu, DWORD ex, UINT dpi, Rectangle fallback)
{
	if (traceFile == INVALID_HANDLE_VALUE)
		return fallback(rect, style, menu, ex, dpi);
	const DWORD incoming = GetLastError();
	const RECT original = rect ? *rect : RECT{};
	RECT trial = original;
	const auto decision = dispatch(ready, reviewedRectangle(rect, style, menu, ex, dpi), incoming,
		[&](DWORD e) { return capture(e, [&] { return exports.rectangle(&trial, style, menu, ex, dpi); }); },
		[&](DWORD e) { return capture(e, [&] { return fallback(rect, style, menu, ex, dpi); }); },
		[](BOOL result) { return result == TRUE; });
	if (decision.route == Route::provider)
		*rect = trial;
	const RECT output = rect ? *rect : RECT{};
	char args[320];
	std::snprintf(args, sizeof(args),
		"rect_present=%d style=0x%08lx menu=%d ex=0x%08lx dpi=%u in=%ld,%ld,%ld,%ld out=%ld,%ld,%ld,%ld",
		rect != nullptr, style, menu, ex, dpi, original.left, original.top, original.right, original.bottom,
		output.left, output.top, output.right, output.bottom);
	resultTrace("AdjustWindowRectExForDpi", decision, args);
	return decision.result.value;
}
}
