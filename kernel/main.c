/* SPDX-License-Identifier: GPL-2.0-only */

#include <stdint.h>
#include <cnu/multiboot.h>

#define VGA_WIDTH  80
#define VGA_HEIGHT 25
#define VGA_MEMORY ((volatile uint16_t *)0xB8000)
#define VGA_COLOR  0x0F

static size_t cursor;

static void console_clear(void)
{
    size_t i;

    for (i = 0; i < VGA_WIDTH * VGA_HEIGHT; ++i)
        VGA_MEMORY[i] = ((uint16_t)VGA_COLOR << 8) | ' ';

    cursor = 0;
}

static void console_putc(char c)
{
    if (c == '\n') {
        cursor = ((cursor / VGA_WIDTH) + 1) * VGA_WIDTH;
        return;
    }

    if (c == '\r') {
        cursor -= cursor % VGA_WIDTH;
        return;
    }

    if (cursor >= VGA_WIDTH * VGA_HEIGHT)
        cursor = 0;

    VGA_MEMORY[cursor++] = ((uint16_t)VGA_COLOR << 8) | (uint8_t)c;
}

static void console_write(const char *text)
{
    while (*text != '\0')
        console_putc(*text++);
}

static void console_hex(uint32_t value)
{
    static const char digits[] = "0123456789ABCDEF";
    int shift;

    for (shift = 28; shift >= 0; shift -= 4)
        console_putc(digits[(value >> shift) & 0x0F]);
}

__attribute__((noreturn))
void kernel_main(uint32_t magic, uint32_t multiboot_info)
{
    console_clear();

    console_write("CNU kernel - x86_64\n");
    console_write("-------------------\n");

    if (magic != MULTIBOOT1_BOOTLOADER_MAGIC) {
        console_write("ERROR: invalid Multiboot 1 magic: 0x");
        console_hex(magic);
        console_putc('\n');
    } else {
        console_write("GRUB Multiboot 1 handoff: OK\n");
        console_write("Multiboot info address: 0x");
        console_hex(multiboot_info);
        console_putc('\n');
    }

    console_write("\nCNU has entered its kernel main().\n");

    for (;;) {
        __asm__ volatile ("cli; hlt");
    }
}
