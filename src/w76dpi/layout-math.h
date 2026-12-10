#ifndef W76_LAYOUT_MATH_H
#define W76_LAYOUT_MATH_H

#include <limits.h>
#include <stdint.h>

typedef struct { int32_t left, top, right, bottom; } LayoutRect;
typedef struct { int64_t x, y, caption, menu, edge_x, edge_y; } LayoutParts;

static inline int scale_pixels(unsigned pixels, unsigned from, unsigned to, int *out)
{
    if (!from || !to) return 0;
    uint64_t scaled = ((uint64_t)pixels * to + from / 2) / from;
    if (scaled > INT_MAX) return 0;
    *out = (int)scaled;
    return 1;
}

/* Recover a unique integer at 96 DPI, with an exact source round trip. */
static inline int normalize_pixels(int pixels, unsigned from, unsigned *anchor)
{
    if (pixels < 0 || !from) return 0;
    uint64_t n = ((uint64_t)pixels * 96 + from / 2) / from;
    int sample;
    if (n > INT_MAX || !scale_pixels((unsigned)n,96,from,&sample) || sample != pixels)
        return 0;
    if ((n && scale_pixels((unsigned)n-1,96,from,&sample) && sample == pixels) ||
        (n < INT_MAX && scale_pixels((unsigned)n+1,96,from,&sample) && sample == pixels))
        return 0;
    *anchor = (unsigned)n;
    return 1;
}

static inline int expand_layout(LayoutRect *rect, LayoutParts parts)
{
    int64_t x = parts.x + parts.edge_x;
    int64_t y = parts.y + parts.edge_y;
    int64_t left = (int64_t)rect->left - x;
    int64_t right = (int64_t)rect->right + x;
    int64_t top = (int64_t)rect->top - y - parts.caption - parts.menu;
    int64_t bottom = (int64_t)rect->bottom + y;
    if (left < INT32_MIN || right > INT32_MAX || top < INT32_MIN || bottom > INT32_MAX)
        return 0;
    *rect = (LayoutRect){(int32_t)left,(int32_t)top,(int32_t)right,(int32_t)bottom};
    return 1;
}
#endif
