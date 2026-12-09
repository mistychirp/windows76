#ifndef W76_DPI_RATIO_H
#define W76_DPI_RATIO_H

#include <stdint.h>

typedef struct { uint32_t width, height; } DisplaySize;
typedef struct { unsigned first, last; } DpiRange;
typedef enum { DPI_UNSTABLE, DPI_UNAVAILABLE, DPI_UNITY, DPI_INCONSISTENT,
               DPI_AMBIGUOUS, DPI_CANDIDATE } DpiEvidence;

static inline int same_size(DisplaySize a, DisplaySize b)
{
    return a.width == b.width && a.height == b.height;
}

static inline int have_size(DisplaySize size)
{
    return size.width && size.height;
}

/* Model up to one pixel of quantization on a virtualized axis.
 * Products fit in uint64_t even for UINT32_MAX inputs. */
static inline int fits_axis(uint32_t physical, uint32_t logical, unsigned dpi)
{
    uint64_t a = UINT64_C(96) * physical;
    uint64_t b = (uint64_t)dpi * logical;
    return (a > b ? a - b : b - a) <= dpi;
}

static inline DpiRange dpi_range(DisplaySize physical, DisplaySize logical)
{
    DpiRange range = {0, 0};
    if (!have_size(physical) || !have_size(logical) ||
        physical.width <= logical.width || physical.height <= logical.height)
        return range;
    for (unsigned dpi = 97; dpi <= 768; ++dpi) {
        if (fits_axis(physical.width, logical.width, dpi) &&
            fits_axis(physical.height, logical.height, dpi)) {
            if (!range.first) range.first = dpi;
            range.last = dpi;
        }
    }
    return range;
}

static inline DpiEvidence dpi_evidence(DisplaySize physical, DisplaySize logical,
                                       int stable, DpiRange *range)
{
    *range = (DpiRange){0, 0};
    if (!stable) return DPI_UNSTABLE;
    if (!have_size(physical) || !have_size(logical)) return DPI_UNAVAILABLE;
    if (same_size(physical, logical)) return DPI_UNITY;
    *range = dpi_range(physical, logical);
    if (!range->first) return DPI_INCONSISTENT;
    return range->first == range->last ? DPI_CANDIDATE : DPI_AMBIGUOUS;
}

#endif
