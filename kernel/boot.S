/* SPDX-License-Identifier: GPL-2.0-only */

.section .multiboot,"a"
.align 4
.long 0x1BADB002
.long 0x00000003
.long -(0x1BADB002 + 0x00000003)

.section .text.boot,"ax"
.code32
.global _start
.type _start, @function

_start:
	cli
	movl $stack_top, %esp

	/* Save the Multiboot 1 handoff values before changing modes. */
	movl %eax, multiboot_magic
	movl %ebx, multiboot_info

	/* Build a 1 GiB identity map using 2 MiB pages. */
	movl $pdpt_table, %eax
	orl $0x03, %eax
	movl %eax, p4_table

	movl $pd_table, %eax
	orl $0x03, %eax
	movl %eax, pdpt_table

	xorl %ecx, %ecx
1:
	movl %ecx, %eax
	shll $21, %eax
	orl $0x83, %eax
	movl %eax, pd_table(,%ecx,8)
	movl $0, pd_table+4(,%ecx,8)
	incl %ecx
	cmpl $512, %ecx
	jne 1b

	/* Install a GDT with 64-bit code and data descriptors. */
	lgdt gdt64_pointer

	/* Enable PAE and large pages. */
	movl %cr4, %eax
	orl $0x30, %eax
	movl %eax, %cr4

	/* Load the top-level page table. */
	movl $p4_table, %eax
	movl %eax, %cr3

	/* Enable long mode in EFER. */
	movl $0xC0000080, %ecx
	rdmsr
	orl $0x00000100, %eax
	wrmsr

	/* Enable paging. Protected mode is already active under Multiboot. */
	movl %cr0, %eax
	orl $0x80000000, %eax
	movl %eax, %cr0

	/* Far jump loads the 64-bit code segment and enters long mode. */
	ljmp $0x08, $long_mode_entry

.code64
long_mode_entry:
	movw $0x10, %ax
	movw %ax, %ds
	movw %ax, %es
	movw %ax, %ss
	xorw %ax, %ax
	movw %ax, %fs
	movw %ax, %gs

	movq $stack_top, %rsp
	xorq %rbp, %rbp

	movl multiboot_magic(%rip), %edi
	movl multiboot_info(%rip), %esi
	call kernel_main

2:
	cli
	hlt
	jmp 2b

.size _start, . - _start

.section .rodata
.align 8
gdt64:
	.quad 0x0000000000000000
	.quad 0x00AF9A000000FFFF
	.quad 0x00CF92000000FFFF
gdt64_end:

gdt64_pointer:
	.word gdt64_end - gdt64 - 1
	.long gdt64

.section .bss
.align 4
multiboot_magic:
	.long 0
multiboot_info:
	.long 0

.align 4096
p4_table:
	.skip 4096
.align 4096
pdpt_table:
	.skip 4096
.align 4096
pd_table:
	.skip 4096

.align 16
stack_bottom:
	.skip 16384
stack_top:

.section .note.GNU-stack,"",@progbits
