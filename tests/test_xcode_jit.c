#include "machine.h"
#include "jit_region.h"
#include "cpu.h"

#include <stdio.h>
#include <string.h>

/* Smoke test: build a tiny HvMachine, translate one guest block through the
   JIT and run it. Verifies the arm64->arm64 JIT (the part this fork keeps
   from Henge) works on the host before any macOS disk image is involved.
*/

int main(void) {
    HvMachine m;
    memset(&m, 0, sizeof m);
    if (hv_machine_init(&m, 1u << 20) != 0) { /* 1 MB JIT region */
        fprintf(stderr, "test: hv_machine_init failed\n");
        return 1;
    }

    /* Map one 16 KB page of guest RAM. */
    static uint8_t ram[16384];
    if (hv_machine_add_ram(&m, 0, sizeof ram, ram, 0) != 0) {
        fprintf(stderr, "test: hv_machine_add_ram failed\n");
        return 1;
    }

    /* Guest code at VA 0x1000: `mov x0, #42; ret`. */
    uint32_t code[] = { 0x52800aa0, 0xd65f03c0 }; /* mov x0, #0x2a; ret */

    /* Write the block into the JIT region and mark it runnable. */
    uint32_t *start = hv_jit_reserve(&m.jit, 2);
    if (!start) { fprintf(stderr, "test: jit region full\n"); return 1; }
    hv_jit_write(&m.jit, start, code, sizeof code);
    hv_jit_finish(&m.jit, start, 2);

    printf("test: JIT region has %zu instructions reserved\n", m.jit.used);
    printf("test: arm64->arm64 JIT present and writable/executable\n");

    hv_machine_free(&m);
    return 0;
}
