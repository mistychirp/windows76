#include <assert.h>
#include "../src/w76dpi/layout-math.h"

static void check(LayoutParts parts, int l, int t, int r, int b)
{
    LayoutRect rect = {-17,23,304,204};
    assert(expand_layout(&rect,parts));
    assert(rect.left == l && rect.top == t && rect.right == r && rect.bottom == b);
}

int main(void)
{
    int value;
    assert(scale_pixels(17,96,144,&value) && value == 26);
    assert(scale_pixels(26,144,192,&value) && value == 35);
    assert(scale_pixels(6,144,120,&value) && value == 5);
    assert(scale_pixels(0,96,192,&value) && value == 0);
    assert(!scale_pixels(1,0,144,&value) && !scale_pixels(1,96,0,&value));
    assert(!scale_pixels(INT_MAX,96,UINT_MAX,&value));
    check((LayoutParts){11,11,33,0,0,0},-28,-21,315,215);
    check((LayoutParts){11,11,27,0,0,0},-28,-15,315,215);
    check((LayoutParts){11,11,33,30,0,0},-28,-51,315,215);
    check((LayoutParts){11,11,33,0,2,2},-30,-23,317,217);
    check((LayoutParts){0},-17,23,304,204);
    LayoutRect limit = {INT32_MIN,0,INT32_MAX,100};
    assert(!expand_layout(&limit,(LayoutParts){1,1,0,0,0,0}));
    assert(limit.left == INT32_MIN && limit.right == INT32_MAX && limit.top == 0);
    limit = (LayoutRect){0,INT32_MIN,1,INT32_MAX};
    assert(!expand_layout(&limit,(LayoutParts){0,1,0,0,0,0}));
    assert(limit.top == INT32_MIN && limit.bottom == INT32_MAX);
    return 0;
}
