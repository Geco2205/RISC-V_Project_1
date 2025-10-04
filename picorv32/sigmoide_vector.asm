.text
.globl _start

_start:
    li sp, 0x00003000
    jal main
    
    # Señal de éxito
    li t0, 0x20000000
    li t1, 123456789
    sw t1, 0(t0)
    ebreak
    
main:
    li s0, 0x00001000
    li s1, 0x00001010
    
    li t0, 0
    li t1, 1024
    
init_loop:
    bge t0, t1, proceso
    
    addi t3, t0, -512
    slli t3, t3, 3
    
    add t4, s0, t0
    sb t3, 0(t4)
    
    addi t0, t0, 1
    j init_loop
    
proceso:
    li t0, 0
    li t1, 16
    
calc_loop:
    bge t0, t1, fin
    
    add t2, s0, t0
    lb a0, 0(t2)
    
    li t3, -48
    blt a0, t3, es_low
    li t3, 48
    bgt a0, t3, es_high
    li t3, 8
    srai t4, a0, 3
    add a0, t3, t4
    j guardar

es_low:
    li a0, 0
    j guardar
    
es_high:
    li a0, 16
    
guardar:
    add t2, s1, t0
    sb a0, 0(t2)
    
    addi t0, t0, 1
    j calc_loop
    
fin:
    # NO HACER RET - saltar directamente al final
    j _start_fin

_start_fin:
    li t0, 0x20000000
    li t1, 123456789
    sw t1, 0(t0)
    ebreak