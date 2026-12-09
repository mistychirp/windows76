#include <assert.h>
#include "../src/w76dpi/geometry.h"

int main(void)
{
    const DpiPoint logical[] = {{100,100}, {196,100}, {100,164}};
    const DpiPoint scaled[] = {{151,150}, {294,150}, {151,246}};
    const DpiPoint translated[] = {{200,100}, {296,100}, {200,164}};
    const DpiPoint mismatch[] = {{150,150}, {294,150}, {150,234}};
    const DpiPoint shear[] = {{150,150}, {294,153}, {150,246}};
    const DpiPoint narrow[] = {{100,100}, {110,100}, {100,164}};
    assert(scaled_samples(logical, scaled, 144));
    assert(scaled_samples(logical, scaled, 0));
    assert(!scaled_samples(logical, scaled, 120));
    assert(!scaled_samples(logical, logical, 0));
    assert(!scaled_samples(logical, translated, 0));
    assert(!scaled_samples(logical, mismatch, 0));
    assert(!scaled_samples(logical, shear, 0));
    assert(!scaled_samples(narrow, scaled, 0));
    return 0;
}
