#ifndef W76DPI_GEOMETRY_H
#define W76DPI_GEOMETRY_H

#include <stdint.h>

typedef struct { int32_t x, y; } DpiPoint;

static inline int64_t distance(int64_t a, int64_t b)
{
    return a > b ? a - b : b - a;
}

/* Require two independent expanding axes and allow integer point rounding. */
static inline int scaled_samples(const DpiPoint logical[3],
                                 const DpiPoint physical[3], unsigned known_dpi)
{
    int64_t lx = (int64_t)logical[1].x - logical[0].x;
    int64_t ly = (int64_t)logical[2].y - logical[0].y;
    int64_t px = (int64_t)physical[1].x - physical[0].x;
    int64_t py = (int64_t)physical[2].y - physical[0].y;
    if (lx < 32 || ly < 32 || px <= lx + 2 || py <= ly + 2 ||
        distance(logical[1].y, logical[0].y) > 1 ||
        distance(logical[2].x, logical[0].x) > 1 ||
        distance(physical[1].y, physical[0].y) > 1 ||
        distance(physical[2].x, physical[0].x) > 1)
        return 0;
    int64_t dpi = known_dpi ? known_dpi : (96 * px + lx / 2) / lx;
    return dpi >= 110 && dpi <= 480 &&
           distance(96 * px, dpi * lx) <= 192 &&
           distance(96 * py, dpi * ly) <= 192;
}

#endif
