/* The host of the original program: a page of our own code in place of the ROM. */
#ifndef HOST_H
#define HOST_H

#include <stdint.h>

/* The memory plan of the game, in physical 8K pages. */
#define PAGE_GAME    32     /* 32 to 36: the original program, at 0x6000 to 0xFFFF */
#define PAGE_HOST    37     /* the host, at 0x0000 */
#define PAGE_SCREEN  38     /* 38, 39: the tape's screen block, at 0x6000 to 0x9FFF */
#define PAGE_SHADOW  43     /* the back buffer as Layer 2 shows it */
#define PAGE_WORK    44     /* the start-up only */
#define PAGE_TILES   48     /* 48 to 51: the sprite tiles, 128 bytes each */

extern const uint8_t host_image[];
extern const uint8_t host_image_end[];

/* A picture of the original, as sprite tiles. */
typedef struct {
    uint16_t data;          /* its address in the running game */
    uint16_t colour;        /* the address of the colour after it */
    uint8_t across, down;   /* tiles */
    uint8_t palette;        /* the palette offset, in bits 7 to 4 */
    uint8_t tile;           /* the first tile */
    uint8_t tiles;
    uint8_t slot;           /* the first 4-bit pattern, 0xFF: not in pattern RAM */
    uint8_t stamp;          /* the last pass that used it */
    uint8_t spare;
} host_pic_t;

/* In the host page, which is at 0x0000 from host_unpack on. */
extern host_pic_t h_pics[];
extern uint8_t h_pic_count;
extern uint8_t h_ink[64], h_paper[64];  /* Layer 2 colours: Spectrum colour * 8 + line */
extern uint8_t h_part[256];

/* Shows the tape's loading screen and unpacks the program. */
void host_unpack(void);

/* Waits for a key and starts the game. It does not return. */
void host_play(void);

/* Makes the tiles, the colours and the tables from the unpacked program. */
void pictures_make(void);

#endif
