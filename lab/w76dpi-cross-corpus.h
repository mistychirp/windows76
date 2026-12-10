#ifndef W76_CROSS_CORPUS_H
#define W76_CROSS_CORPUS_H
/* Literal same-context readings from reports/2026-12-10-m3-w76dpi-layout-heldout.md. */
typedef struct {
    UINT dpi;
    int border, pad, scroll, caption_width, caption_height, small, menu;
    int fixed_frame, frame, cursor, min_x, min_y;
    int realized_caption, realized_small, realized_menu;
    RECT outer[3];
} Reading;

static const Reading readings[] = {
    {96, 1,4,17,35,21,17,19,3,4,32,132,38,22,18,20,
        {{-8,-30,328,188},{-8,-50,328,188},{-8,-26,328,188}}},
    {120,1,5,21,43,26,21,24,3,4,32,158,45,27,22,25,
        {{-9,-36,329,189},{-9,-61,329,189},{-9,-31,329,189}}},
    {144,2,6,26,53,32,26,29,3,5,48,194,55,33,27,30,
        {{-11,-44,331,191},{-11,-74,331,191},{-11,-38,331,191}}},
    {192,2,8,34,69,42,34,38,3,5,64,250,69,43,35,39,
        {{-13,-56,333,193},{-13,-95,333,193},{-13,-48,333,193}}},
};

static const RECT client = {0,0,320,180};
static const DWORD sentinel = 0x1234abcdU;

#endif
