#include "firmware.h"

void hello(void) {
    print_str("hello world\n");
}

void main(void) {
    hello();  // por si el arranque va a main
    // marca “test passed” para que el testbench termine bien
    *(volatile unsigned int*)0x20000000 = 123456789;
    while (1) ;   // loop para no salirnos de memoria
}

