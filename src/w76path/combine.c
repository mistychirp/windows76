#include <windows.h>
#include <pathcch.h>

HRESULT WINAPI W76PathCchSkipRoot(PCWSTR path, PCWSTR *root_end);

#define TOO_LONG HRESULT_FROM_WIN32(ERROR_FILENAME_EXCED_RANGE)
#define SHORT_BUFFER HRESULT_FROM_WIN32(ERROR_INSUFFICIENT_BUFFER)

enum root_kind { ROOT_NONE, ROOT_SINGLE, ROOT_DRIVE_RELATIVE, ROOT_DRIVE, ROOT_UNC, ROOT_EXTENDED };

struct fragment {
    PCWSTR text;
    size_t length;
    size_t root;
    enum root_kind kind;
};

static WCHAR lower_letter(WCHAR ch)
{
    return ch >= L'A' && ch <= L'Z' ? ch + (L'a' - L'A') : ch;
}

static BOOL drive_prefix(PCWSTR path, size_t count)
{
    return count >= 2 && path[1] == L':' &&
           lower_letter(path[0]) >= L'a' && lower_letter(path[0]) <= L'z';
}

static HRESULT parse(PCWSTR path, struct fragment *result)
{
    if (!path)
        path = L"";
    size_t length = 0;
    while (length < PATHCCH_MAX_CCH && path[length])
        ++length;
    if (length == PATHCCH_MAX_CCH)
        return TOO_LONG;

    *result = (struct fragment){path, length, 0, ROOT_NONE};
    if (drive_prefix(path, length)) {
        BOOL absolute = length >= 3 && path[2] == L'\\';
        result->kind = absolute ? ROOT_DRIVE : ROOT_DRIVE_RELATIVE;
        result->root = absolute ? 3 : 2;
    } else if (length >= 2 && path[0] == L'\\' && path[1] == L'\\') {
        PCWSTR end;
        if (FAILED(W76PathCchSkipRoot(path, &end)))
            return E_INVALIDARG;
        BOOL extended = length >= 4 && path[2] == L'?' && path[3] == L'\\';
        if (extended && drive_prefix(path + 4, length - 4) &&
            (length < 7 || path[6] != L'\\'))
            return E_INVALIDARG;
        result->root = (size_t)(end - path);
        result->kind = extended ? ROOT_EXTENDED : ROOT_UNC;
    } else if (length && path[0] == L'\\') {
        result->root = 1;
        result->kind = ROOT_SINGLE;
    }
    return S_OK;
}

struct path_buffer {
    PWSTR text;
    size_t length;
    size_t root;
    enum root_kind kind;
};

static BOOL append(struct path_buffer *out, PCWSTR text, size_t count)
{
    if (count > PATHCCH_MAX_CCH - 1 - out->length)
        return FALSE;
    for (size_t i = 0; i < count; ++i)
        out->text[out->length + i] = text[i];
    out->length += count;
    return TRUE;
}

static BOOL separator(struct path_buffer *out)
{
    return !out->length || out->text[out->length - 1] == L'\\' ||
           append(out, L"\\", 1);
}

static HRESULT segments(struct path_buffer *out, PCWSTR path, size_t length, BOOL long_paths)
{
    size_t i = 0;
    while (i < length) {
        size_t start = i;
        while (i < length && path[i] != L'\\')
            ++i;
        size_t count = i - start;
        if (i < length)
            ++i;
        if (!count || (count == 1 && path[start] == L'.'))
            continue;
        if (count == 2 && path[start] == L'.' && path[start + 1] == L'.') {
            while (out->length > out->root && out->text[out->length - 1] != L'\\')
                --out->length;
            if (out->length > out->root)
                --out->length;
            continue;
        }
        BOOL drive_relative_start = out->kind == ROOT_DRIVE_RELATIVE && out->length == out->root;
        if ((!long_paths && count > 256) ||
            (!drive_relative_start && !separator(out)) ||
            !append(out, path + start, count))
            return TOO_LONG;
    }
    return S_OK;
}

static HRESULT compose(struct path_buffer *out, struct fragment first,
                       struct fragment more, BOOL long_paths)
{
    /* A drive-qualified second path replaces the base even on the same drive. */
    if (more.kind == ROOT_DRIVE || more.kind == ROOT_UNC ||
        more.kind == ROOT_EXTENDED || more.kind == ROOT_DRIVE_RELATIVE) {
        first = more;
        more = (struct fragment){L"", 0, 0, ROOT_NONE};
    }
    if (more.kind == ROOT_SINGLE && first.kind == ROOT_NONE && first.length)
        return E_INVALIDARG;

    out->kind = first.kind;
    if (more.kind == ROOT_SINGLE && (first.kind == ROOT_NONE || first.kind == ROOT_SINGLE)) {
        first = more;
        more = (struct fragment){L"", 0, 0, ROOT_NONE};
        out->kind = ROOT_SINGLE;
    }
    if (!append(out, first.text, first.root))
        return TOO_LONG;
    out->root = out->length;
    if (first.kind == ROOT_DRIVE_RELATIVE && first.length == first.root &&
        more.kind == ROOT_NONE && more.length) {
        if (!separator(out))
            return TOO_LONG;
        out->root = out->length;
        out->kind = ROOT_DRIVE;
    }

    HRESULT hr;
    if (more.kind == ROOT_SINGLE) {
        if (!separator(out))
            return TOO_LONG;
        out->root = out->length;
        if (out->kind == ROOT_DRIVE_RELATIVE)
            out->kind = ROOT_DRIVE;
    } else {
        hr = segments(out, first.text + first.root, first.length - first.root, long_paths);
        if (FAILED(hr))
            return hr;
    }
    hr = segments(out, more.text + more.root, more.length - more.root, long_paths);
    if (FAILED(hr))
        return hr;

    size_t before_trim = out->length;
    while (out->length > out->root && out->text[out->length - 1] == L'.')
        --out->length;
    if (out->length < before_trim && out->length &&
        out->text[out->length - 1] == L'*')
        ++out->length;

    struct fragment last = more.length ? more : first;
    if (!out->length)
        return append(out, L"\\", 1) ? S_OK : TOO_LONG;
    if ((out->kind == ROOT_DRIVE_RELATIVE && out->length == out->root) ||
        (last.length && last.text[last.length - 1] == L'\\'))
        return separator(out) ? S_OK : TOO_LONG;
    return S_OK;
}

static HRESULT finish(struct path_buffer *out, size_t capacity, BOOL long_paths, ULONG flags)
{
    /* Observed flag-zero short DOS and UNC paths lose the extended prefix.
       Volume GUID roots retain it. Keep long paths in their extended form. */
    if (flags == 0 && out->kind == ROOT_EXTENDED && out->length < MAX_PATH) {
        if (drive_prefix(out->text + 4, out->length - 4)) {
            out->text += 4;
            out->length -= 4;
        } else if (out->length >= 8 &&
                   lower_letter(out->text[4]) == L'u' &&
                   lower_letter(out->text[5]) == L'n' &&
                   lower_letter(out->text[6]) == L'c' && out->text[7] == L'\\') {
            out->text += 6;
            out->length -= 6;
            out->text[0] = L'\\';
            out->text[1] = L'\\';
        }
    }
    if (out->length >= MAX_PATH) {
        if (!long_paths)
            return TOO_LONG;
        PCWSTR prefix = NULL;
        size_t added = 0, prefix_length = 0;
        if (out->kind == ROOT_DRIVE) {
            prefix = L"\\\\?\\";
            added = prefix_length = 4;
        } else if (out->kind == ROOT_UNC) {
            prefix = L"\\\\?\\UNC\\";
            added = 6;
            prefix_length = 8;
        } else if (out->kind != ROOT_EXTENDED) {
            return TOO_LONG;
        }
        if (added > PATHCCH_MAX_CCH - 1 - out->length)
            return TOO_LONG;
        out->text -= added;
        for (size_t i = 0; i < prefix_length; ++i)
            out->text[i] = prefix[i];
        out->length += added;
    }
    return out->length < capacity ? S_OK : SHORT_BUFFER;
}

HRESULT WINAPI W76PathCchCombineEx(PWSTR destination, size_t capacity,
                                    PCWSTR first, PCWSTR more, ULONG flags)
{
    if (!destination || !capacity || capacity > PATHCCH_MAX_CCH)
        return E_INVALIDARG;

    HRESULT hr = E_INVALIDARG;
    if ((first || more) && !(flags & ~PATHCCH_ALLOW_LONG_PATHS)) {
        struct fragment left, right;
        hr = parse(first, &left);
        if (SUCCEEDED(hr))
            hr = parse(more, &right);
        if (SUCCEEDED(hr)) {
            BOOL long_paths = (flags & PATHCCH_ALLOW_LONG_PATHS) && capacity > MAX_PATH;
            HANDLE heap = GetProcessHeap();
            /* The front margin permits adding the longest DOS prefix
               without shifting the combined UTF-16 text. */
            PWSTR scratch = HeapAlloc(heap, 0, (PATHCCH_MAX_CCH + 6) * sizeof(WCHAR));
            if (scratch) {
                struct path_buffer out = {scratch + 6, 0, 0, ROOT_NONE};
                hr = compose(&out, left, right, long_paths);
                if (SUCCEEDED(hr))
                    hr = finish(&out, capacity, long_paths, flags);
                if (SUCCEEDED(hr)) {
                    for (size_t i = 0; i < out.length; ++i)
                        destination[i] = out.text[i];
                    destination[out.length] = 0;
                }
                HeapFree(heap, 0, scratch);
            } else {
                hr = E_OUTOFMEMORY;
            }
        }
    }
    if (FAILED(hr))
        destination[0] = 0;
    return hr;
}
