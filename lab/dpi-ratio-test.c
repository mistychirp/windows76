#include <assert.h>
#include "dpi-ratio.h"

static void check(DisplaySize physical, DisplaySize logical, unsigned first, unsigned last)
{
    DpiRange range = dpi_range(physical, logical);
    assert(range.first == first && range.last == last);
}

int main(void)
{
    check((DisplaySize){1024,768}, (DisplaySize){1024,768}, 0, 0);
    check((DisplaySize){1024,768}, (DisplaySize){819,614}, 120, 120);
    check((DisplaySize){1024,768}, (DisplaySize){683,512}, 144, 144);
    check((DisplaySize){1884,1898}, (DisplaySize){1256,1265}, 144, 144);
    check((DisplaySize){1366,768}, (DisplaySize){683,384}, 192, 192);
    check((DisplaySize){1024,768}, (DisplaySize){683,614}, 0, 0);
    check((DisplaySize){1024,768}, (DisplaySize){1024,512}, 0, 0);
    check((DisplaySize){0,768}, (DisplaySize){683,512}, 0, 0);
    check((DisplaySize){UINT32_MAX,UINT32_MAX}, (DisplaySize){1431655765,1431655765}, 288, 288);
    DpiRange ambiguous = dpi_range((DisplaySize){48,36}, (DisplaySize){32,24});
    assert(ambiguous.first < 144 && ambiguous.last > 144);
    DisplaySize physical = {1024,768}, virtual = {683,512};
    DpiRange evidence;
    assert(dpi_evidence(physical, virtual, 0, &evidence) == DPI_UNSTABLE);
    assert(evidence.first == 0 && evidence.last == 0);
    assert(dpi_evidence(physical, physical, 1, &evidence) == DPI_UNITY);
    assert(dpi_evidence(physical, (DisplaySize){0,0}, 1, &evidence) == DPI_UNAVAILABLE);
    assert(dpi_evidence(physical, (DisplaySize){683,614}, 1, &evidence) == DPI_INCONSISTENT);
    assert(dpi_evidence(physical, virtual, 1, &evidence) == DPI_CANDIDATE);
    assert(evidence.first == 144 && evidence.last == 144);
    assert(dpi_evidence((DisplaySize){48,36}, (DisplaySize){32,24}, 1, &evidence) == DPI_AMBIGUOUS);
    return 0;
}
