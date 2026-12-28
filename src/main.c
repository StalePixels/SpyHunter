/* Start-up, then the original program from the player's tape. */
#include <stdint.h>
#include <string.h>
#include <arch/zxn.h>
#include <intrinsic.h>

#include "mem/mem.h"
#include "spooge.h"
#include "host/host.h"

/* The data of the tape's two code blocks, each to the address that its header
 * gives: 30000 and 24576. */
orig_read_t tape_screen = { 0, 215, 5293, PAGE_SCREEN, 30000 - 0x6000 };
orig_read_t tape_code = { 0, 5533, 27013, PAGE_GAME, 0 };

int main(void)
{
    intrinsic_di();
    ZXN_NEXTREG(REG_TURBO_MODE, 0x03);      /* 28 MHz */
    sp_far8(boot_run, SPO_PAGE_BOOT);
    sp_far8_ptr(orig_read, &tape_screen, SPO_PAGE_DISK);
    sp_far8_ptr(orig_read, &tape_code, SPO_PAGE_DISK);
    sp_mmu_slot_map(7, PAGE_HOST);
    memset(SP_PTR(0xE000), 0, 0x2000);
    memcpy(SP_PTR(0xE000), host_image, (uint16_t)(host_image_end - host_image));
    host_unpack();
    pictures_make();
    host_play();
    for (;;)
        ;
}
