/* The original's pictures as sprite tiles, and the colours of the game. */
#include <stdint.h>
#include <string.h>
#include <arch/zxn.h>

#include "mem/mem.h"
#include "host/host.h"

/* The table of the pictures in the running game: addresses of a plotter, a
 * width, a height, and the frames up to the next one. */
#define TABLE       0x8900
#define TABLE_LEN   62
#define MOVE        0x0500          /* the game moves itself down at its start */

#define SIDE        34              /* 32 pixels and an edge all round */
#define OUTSIDE     2

/* Work memory in PAGE_WORK, which pictures_make maps at 0x2000. */
#define grid        SP_PTR(0x2000)
#define todo        ((uint16_t *)SP_PTR(0x2800))
static uint8_t tile_count;

/* A pointer to a byte of the running game, good for 8K. */
static uint8_t *game(uint16_t address)
{
    uint16_t at = address + MOVE - 0x6000;
    uint8_t page = PAGE_GAME + (uint8_t)(at >> 13);

    ZXN_WRITE_MMU6(page);
    ZXN_WRITE_MMU7(page + 1);
    return SP_PTR(0xC000) + (at & 0x1FFF);
}

static uint16_t game_word(uint16_t address)
{
    uint8_t *p = game(address);

    return p[0] | (uint16_t)p[1] << 8;
}

/* Marks the clear pixels that join the edge: the road shows there. The other
 * clear pixels are inside the thing. */
static void outside_mark(void)
{
    uint16_t n = 1, at;

    todo[0] = 0;
    grid[0] = OUTSIDE;
    while (n) {
        at = todo[--n];
        if (at >= SIDE && !grid[at - SIDE]) {
            grid[at - SIDE] = OUTSIDE;
            todo[n++] = at - SIDE;
        }
        if (at < SIDE * (SIDE - 1) && !grid[at + SIDE]) {
            grid[at + SIDE] = OUTSIDE;
            todo[n++] = at + SIDE;
        }
        if (at && !grid[at - 1]) {
            grid[at - 1] = OUTSIDE;
            todo[n++] = at - 1;
        }
        if (at < SIDE * SIDE - 1 && !grid[at + 1]) {
            grid[at + 1] = OUTSIDE;
            todo[n++] = at + 1;
        }
    }
}

/* Colours 1 to 8 are the body from dark to light, 9 to 11 the inside. The
 * light is on the middle of the thing, and its edge is darker. */
static uint8_t body[32], within[32];    /* the colour of a column, and of a row */

static void shades_make(uint8_t w, uint8_t h)
{
    uint8_t i, d;

    for (i = 0; i != 32; ++i) {
        d = 2 * i > w ? 2 * i - w : w - 2 * i;
        body[i] = d > w ? 4 : 8 - (uint8_t)(4 * (uint16_t)d / w);
        within[i] = i < h ? 9 + (uint8_t)(3 * (uint16_t)i / h) : 11;
    }
}

static uint8_t shade(const uint8_t *g, uint8_t x, uint8_t y)
{
    if (*g == OUTSIDE)
        return 0;
    if (!*g)
        return within[y];
    if (g[1] == OUTSIDE || g[SIDE] == OUTSIDE)
        return body[x] - 3;
    if (g[-1] == OUTSIDE || g[-SIDE] == OUTSIDE)
        return body[x] - 1;
    return body[x];
}

static void frame_make(uint16_t data, uint8_t w, uint8_t h)
{
    host_pic_t *pic = &h_pics[h_pic_count++];
    uint8_t wide = (w + 7) >> 3, x, y, tx, ty, i;
    uint8_t *p = game(data), *g, *out;

    memset(grid, OUTSIDE, SIDE * SIDE);
    g = grid;
    for (y = 0; y != h + 2; ++y) {
        memset(g, 0, (wide << 3) + 2);
        g += SIDE;
    }
    for (y = 0; y != h; ++y) {
        g = grid + SIDE * (uint16_t)(y + 1) + 1;
        for (x = 0; x != wide << 3; ++x)
            g[x] = (p[x >> 3] >> (7 - (x & 7))) & 1;
        p += wide;
    }
    pic->data = data;
    pic->colour = data + (uint16_t)wide * h;
    pic->palette = (*p & 7) << 4;
    pic->across = (w + 15) >> 4;
    pic->down = (h + 15) >> 4;
    pic->tile = tile_count;
    pic->tiles = pic->across * pic->down;
    pic->slot = 0xFF;
    pic->stamp = 0;
    outside_mark();
    for (ty = 0; ty != pic->down; ++ty)
        for (tx = 0; tx != pic->across; ++tx) {
            sp_mmu_slot_map(3, PAGE_TILES + (tile_count >> 6));
            out = SP_PTR(0x6000) + ((uint16_t)(tile_count & 63) << 7);
            for (y = ty << 4; y != (uint8_t)(ty + 1) << 4; ++y) {
                x = tx << 4;
                g = grid + SIDE * (uint16_t)(y + 1) + x + 1;
                for (i = 0; i != 8; ++i) {
                    *out = shade(g, x, y) << 4;
                    ++g;
                    ++x;
                    *out++ |= shade(g, x, y);
                    ++g;
                    ++x;
                }
            }
            ++tile_count;
        }
}

/* --- colours: RRRGGGBB -----------------------------------------------------*/

/* A body, from dark to light, for each Spectrum colour, then the inside. */
static const uint8_t bodies[8][8] = {
    { 0x00, 0x24, 0x24, 0x25, 0x49, 0x49, 0x6D, 0x6E },
    { 0x01, 0x02, 0x06, 0x07, 0x0B, 0x2F, 0x53, 0x77 },
    { 0x40, 0x60, 0x80, 0xA0, 0xC0, 0xE4, 0xE9, 0xF2 },
    { 0x41, 0x62, 0x82, 0xA3, 0xA7, 0xCB, 0xCF, 0xF3 },
    { 0x08, 0x0C, 0x10, 0x14, 0x18, 0x3C, 0x5D, 0x9E },
    { 0x09, 0x0D, 0x12, 0x16, 0x1B, 0x3F, 0x7F, 0xBF },
    { 0x64, 0x88, 0xAC, 0xD0, 0xF4, 0xF8, 0xFC, 0xFE },
    { 0x49, 0x6D, 0x92, 0x92, 0xB6, 0xB6, 0xDB, 0xFF }
};
static const uint8_t inside[3] = { 0x2A, 0x25, 0x00 };

/* The ground: paper and ink of the road buffer. A colour is the same on all
 * lines of a cell, so that the ground is flat. The tape's own pictures give it
 * its texture. */
static const uint8_t papers[8] = {
    0x24,                       /* the road */
    0x06,                       /* water */
    0x64,
    0x62,
    0x10,                       /* grass */
    0x9B,                       /* ice */
    0xD4,                       /* sand */
    0xDB                        /* snow */
};
/* An ink has two colours: the upper and the lower half of a cell. */
static const uint8_t inks[8][2] = {
    { 0x24, 0x24 },
    { 0x08, 0x04 },             /* leaves in shade */
    { 0x68, 0x44 },             /* wood */
    { 0xA7, 0x83 },
    { 0x14, 0x10 },
    { 0x5F, 0x1B },
    { 0x9C, 0x58 },             /* leaves in light */
    { 0xDB, 0xB6 }
};

/* One colour to the palette, as 9 bits: a grey gets the third bit of blue that
 * makes it a true grey, any other colour the hardware's own rule. */
static void colour_out(uint8_t c)
{
    uint8_t red = c >> 5, low;

    low = (c & 3) != 0;
    if (red == ((c >> 2) & 7) && (red >> 1) == (c & 3))
        low = red & 1;
    ZXN_NEXTREGA(0x44, c);
    ZXN_NEXTREGA(0x44, low);
}

static void colours_make(void)
{
    uint8_t c, i, n = 0;

    ZXN_NEXTREG(0x43, 0x10);                /* Layer 2, the first palette */
    ZXN_NEXTREG(0x40, 0);
    for (c = 0; c != 8; ++c)
        for (i = 0; i != 8; ++i) {
            colour_out(papers[c]);
            h_paper[n] = n;
            ++n;
        }
    for (c = 0; c != 8; ++c)
        for (i = 0; i != 8; ++i) {
            colour_out(inks[c][i >> 2]);
            h_ink[n - 64] = n;
            ++n;
        }
    ZXN_NEXTREG(0x43, 0x20);                /* the sprites, the first palette */
    for (c = 0; c != 8; ++c) {
        ZXN_NEXTREGA(0x40, (c << 4) + 1);
        for (i = 0; i != 8; ++i)
            colour_out(bodies[c][i]);
        for (i = 0; i != 3; ++i)
            colour_out(inside[i]);
    }
    ZXN_NEXTREG(0x43, 0x00);
    ZXN_NEXTREG(0x4B, 0x00);                /* 0 is transparent in a 4-bit tile */
}

/* The rows of h_part: none, a half, a third and two thirds of 0 to 63. */
static void parts_make(void)
{
    uint8_t *p = h_part + 64;
    uint8_t i = 0;

    do {
        p[0] = i >> 1;
        p[64] = i / 3;
        p[128] = (uint8_t)(i << 1) / 3;
        ++p;
    } while (++i < 64);
}

void pictures_make(void)
{
    uint8_t n, w, h, *p;
    uint16_t at, next, frame, last = 0;

    sp_mmu_slot_map(1, PAGE_WORK);
    for (n = 0; n != TABLE_LEN; ++n) {
        at = game_word(TABLE + 2 * n);
        next = at + 6;
        if (n != TABLE_LEN - 1)
            next = game_word(TABLE + 2 * n + 2);
        if (at == last)
            continue;
        last = at;
        p = game(at);
        w = p[2];
        h = p[3];
        shades_make(w, h);
        for (frame = at + 4; frame < next; frame += 2)
            frame_make(game_word(frame), w, h);
    }
    parts_make();
    colours_make();

    /* A copy that no cell is equal to, so that the first picture is whole. */
    sp_mmu_slot_map(3, PAGE_SHADOW);
    memset(SP_PTR(0x6000), 0xFF, 0x2000);

    /* The game's window on the screen: 224 x 160, at 16, 8. */
    ZXN_NEXTREG(0x1C, 0x03);
    ZXN_NEXTREG(0x18, 16);
    ZXN_NEXTREG(0x18, 239);
    ZXN_NEXTREG(0x18, 8);
    ZXN_NEXTREG(0x18, 167);
    ZXN_NEXTREG(0x19, 16);
    ZXN_NEXTREG(0x19, 239);
    ZXN_NEXTREG(0x19, 8);
    ZXN_NEXTREG(0x19, 167);
}
