# SPDX-License-Identifier: GPL-2.0-only

CC       ?= gcc
AS       ?= as
LD       ?= ld
GRUB_FILE ?= grub-file
GRUB_MKRESCUE ?= grub-mkrescue
QEMU     ?= qemu-system-x86_64

BUILD := build
ISO_ROOT := $(BUILD)/iso

CFLAGS := -std=gnu11 -O2 -Wall -Wextra -Werror \
          -ffreestanding -fno-stack-protector -fno-pic -fno-pie \
          -m64 -mno-red-zone -mcmodel=kernel -Iinclude
ASFLAGS := --64
LDFLAGS := -m elf_x86_64 -nostdlib -z max-page-size=0x1000 -T linker.ld

KERNEL := $(BUILD)/cnu.elf
OBJECTS := $(BUILD)/boot.o $(BUILD)/main.o

.PHONY: all iso check run clean

all: $(KERNEL)

$(BUILD):
	mkdir -p $@

$(BUILD)/boot.o: kernel/boot.S | $(BUILD)
	$(AS) $(ASFLAGS) -o $@ $<

$(BUILD)/main.o: kernel/main.c include/cnu/multiboot.h | $(BUILD)
	$(CC) $(CFLAGS) -c -o $@ $<

$(KERNEL): $(OBJECTS) linker.ld
	$(LD) $(LDFLAGS) -o $@ $(OBJECTS)

check: $(KERNEL)
	$(GRUB_FILE) --is-x86-multiboot $<

iso: $(KERNEL) grub.cfg
	mkdir -p $(ISO_ROOT)/boot/grub
	cp $(KERNEL) $(ISO_ROOT)/boot/cnu.elf
	cp grub.cfg $(ISO_ROOT)/boot/grub/grub.cfg
	$(GRUB_MKRESCUE) -o $(BUILD)/cnu.iso $(ISO_ROOT)

run: iso
	$(QEMU) -m 256M -cdrom $(BUILD)/cnu.iso

clean:
	rm -rf $(BUILD)
