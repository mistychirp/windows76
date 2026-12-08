#include <windows.h>
#include <pathcch.h>

_Static_assert(sizeof(WCHAR) == 2, "Windows paths use UTF-16 code units");

/* The public FindExtension count includes the terminator. SkipRoot's
   string argument has no count, so its caller must supply a valid string. */
static PCWSTR path_end(PCWSTR path, size_t count)
{
    for (size_t i = 0; i < count; ++i) {
        if (!path[i])
            return path + i;
    }
    return NULL;
}

HRESULT WINAPI W76PathCchFindExtension(PCWSTR path, size_t count, PCWSTR *extension)
{
    if (!extension)
        return E_INVALIDARG;
    *extension = NULL;
    if (!path || !count || count > PATHCCH_MAX_CCH)
        return E_INVALIDARG;

    PCWSTR end = path_end(path, count);
    if (!end)
        return E_INVALIDARG;

    PCWSTR dot = end;
    for (PCWSTR p = path; p < end; ++p) {
        if (*p == L'\\' || *p == L'/')
            dot = end;
        else if (*p == L'.')
            dot = p;
    }
    *extension = dot;
    return S_OK;
}

static WCHAR ascii_lower(WCHAR ch)
{
    return ch >= L'A' && ch <= L'Z' ? ch + (L'a' - L'A') : ch;
}

static BOOL prefix(PCWSTR path, PCWSTR end, PCWSTR lower)
{
    for (; *lower; ++lower, ++path) {
        if (path == end || ascii_lower(*path) != *lower)
            return FALSE;
    }
    return TRUE;
}

static PCWSTR drive_end(PCWSTR path, PCWSTR end)
{
    if (end - path < 2)
        return NULL;
    WCHAR letter = ascii_lower(path[0]);
    if (letter < L'a' || letter > L'z' || path[1] != L':')
        return NULL;
    path += 2;
    return path < end && *path == L'\\' ? path + 1 : path;
}

static PCWSTR unc_end(PCWSTR path, PCWSTR end)
{
    /* A partial UNC root is still a lexical root in the reference API. */
    while (path < end && *path != L'\\')
        ++path;
    if (path == end)
        return end;
    ++path;
    while (path < end && *path != L'\\')
        ++path;
    return path < end ? path + 1 : end;
}

static PCWSTR volume_end(PCWSTR guid, PCWSTR end)
{
    if (end - guid < 37 || guid[36] != L'}')
        return NULL;
    for (size_t i = 0; i < 36; ++i) {
        WCHAR ch = ascii_lower(guid[i]);
        if (i == 8 || i == 13 || i == 18 || i == 23) {
            if (ch != L'-')
                return NULL;
        } else if (!(ch >= L'0' && ch <= L'9') && !(ch >= L'a' && ch <= L'f')) {
            return NULL;
        }
    }
    PCWSTR suffix = guid + 37;
    if (suffix == end)
        return end;
    return *suffix == L'\\' ? suffix + 1 : NULL;
}

HRESULT WINAPI W76PathCchSkipRoot(PCWSTR path, PCWSTR *root_end)
{
    /* The reference leaves the output untouched for NULL/empty input. */
    if (!root_end || !path || !*path)
        return E_INVALIDARG;
    *root_end = NULL;

    PCWSTR end = path_end(path, PATHCCH_MAX_CCH);
    if (!end)
        return E_INVALIDARG;

    PCWSTR root;
    if (prefix(path, end, L"\\\\?\\")) {
        PCWSTR extended = path + 4;
        if (prefix(extended, end, L"unc\\"))
            root = unc_end(extended + 4, end);
        else if (prefix(extended, end, L"volume{"))
            root = volume_end(extended + 7, end);
        else
            root = drive_end(extended, end);
    } else if (prefix(path, end, L"\\\\.\\")) {
        root = NULL;
    } else if (prefix(path, end, L"\\\\")) {
        root = unc_end(path + 2, end);
    } else if (*path == L'\\') {
        root = path + 1;
    } else {
        root = drive_end(path, end);
    }

    if (!root)
        return E_INVALIDARG;
    *root_end = root;
    return S_OK;
}
