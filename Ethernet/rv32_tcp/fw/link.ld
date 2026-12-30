OUTPUT_ARCH(riscv)
ENTRY(_start)
MEMORY {
  ROM (rx)  : ORIGIN = 0x00000000, LENGTH = 48K
  RAM (rwx) : ORIGIN = 0x10000000, LENGTH = 8K
  DDR (rw)  : ORIGIN = 0x40000000, LENGTH = 32M
}
SECTIONS {
  .text : {
    *(.text.start)
    *(.text*)
  } > ROM
  .rodata : {
    *(.rodata*)
    *(.srodata*)
  } > ROM
  .data : {
    _data_start = .;
    *(.data*)
    *(.sdata*)
    . = ALIGN(4);
    _data_end = .;
  } > DDR AT > ROM
  _data_load_start = LOADADDR(.data);
  .bss (NOLOAD) : {
    _bss_start = .;
    *(.bss*)
    *(.sbss*)
    *(COMMON)
    . = ALIGN(4);
    _bss_end = .;
  } > DDR
  .stack (NOLOAD) : {
    . = ALIGN(16);
    . = . + 0x1F00;
    _stack_top = .;
  } > RAM
  /DISCARD/ : { *(.eh_frame*) *(.comment*) }
}
