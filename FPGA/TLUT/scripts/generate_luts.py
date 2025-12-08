#!/usr/bin/env python3
"""
Script para generar d-LUT y e-LUT para T-LUT Architecture
VersiÃ³n CORREGIDA: Solo valores positivos [0, 6] aprovechando simetrÃ­a
"""

import numpy as np
import argparse

def sigmoid(x):
    """FunciÃ³n sigmoide Ïƒ(x) = 1/(1+e^-x)"""
    x = np.clip(x, -10, 10)
    return 1.0 / (1.0 + np.exp(-x))

def q_format_encode(value: float, int_bits: int, frac_bits: int, signed: bool = True) -> int:
    """Convierte un valor float a formato Q fijo"""
    total_bits = int_bits + frac_bits
    scale_factor = 2 ** frac_bits
    
    scaled_value = round(value * scale_factor)
    
    if signed:
        max_val = (2 ** (total_bits - 1)) - 1
        min_val = -(2 ** (total_bits - 1))
    else:
        max_val = (2 ** total_bits) - 1
        min_val = 0
    
    scaled_value = np.clip(scaled_value, min_val, max_val)
    
    if signed and scaled_value < 0:
        scaled_value = (2 ** total_bits) + scaled_value
    
    return int(scaled_value)

def generate_t_lut(y_q: np.ndarray, band_size: int, output_width: int):
    """Genera d-LUT y e-LUT usando arquitectura T-LUT"""
    d_lut = []
    e_lut = []
    
    for i in range(0, len(y_q), band_size):
        band = y_q[i:min(i + band_size, len(y_q))]
        min_val = np.min(band)
        d_lut.append(int(min_val))
        
        for val in band:
            error = int(val) - int(min_val)
            e_lut.append(error)
    
    max_error = max(e_lut) if e_lut else 0
    error_width = max(1, int(np.ceil(np.log2(max_error + 1))))
    
    return d_lut, e_lut, error_width

def main():
    # ParÃ¡metros fijos para sigmoid Q4.4
    x_min = 0.0  # CAMBIO: Solo valores positivos
    x_max = 6.0
    input_int_bits = 4
    input_frac_bits = 4
    output_int_bits = 1
    output_frac_bits = 7
    band_size = 8
    
    input_bits = input_int_bits + input_frac_bits
    output_bits = output_int_bits + output_frac_bits
    
    print(f"\n{'='*60}")
    print(f"Generador de T-LUT para sigmoid (Solo valores positivos)")
    print(f"{'='*60}")
    print(f"Formato de entrada:  Q{input_int_bits}.{input_frac_bits}")
    print(f"Formato de salida:   Q{output_int_bits}.{output_frac_bits}")
    print(f"Rango de entrada:    [{x_min}, {x_max}]")
    print(f"TamaÃ±o de banda:     {band_size}")
    
    # Generar valores de x
    step = 2 ** (-input_frac_bits)  # 0.0625 para 4 bits frac
    x_values = np.arange(x_min, x_max + step/2, step)
    
    print(f"\nValores generados: {len(x_values)}")
    print(f"Paso (step): {step}")
    
    # Calcular sigmoid
    y_values = sigmoid(x_values)
    
    # Cuantizar a Q1.7
    y_q = np.array([q_format_encode(y, output_int_bits, output_frac_bits, True) 
                    for y in y_values])
    
    original_size = len(y_q) * output_bits
    print(f"TamaÃ±o LUT original: {len(y_q)} entradas Ã— {output_bits} bits = {original_size} bits")
    
    # Generar T-LUT
    print("\nGenerando T-LUT...")
    d_lut, e_lut, error_width = generate_t_lut(y_q, band_size, output_bits)
    
    d_lut_size = len(d_lut) * output_bits
    e_lut_size = len(e_lut) * error_width
    compressed_size = d_lut_size + e_lut_size
    
    print(f"d-LUT: {len(d_lut)} entradas Ã— {output_bits} bits = {d_lut_size} bits")
    print(f"e-LUT: {len(e_lut)} entradas Ã— {error_width} bits = {e_lut_size} bits")
    print(f"TamaÃ±o comprimido total: {compressed_size} bits")
    
    compressibility = (1 - compressed_size / original_size) * 100
    print(f"\nCompresibilidad: {compressibility:.2f}%")
    print(f"ReducciÃ³n de bits: {original_size - compressed_size} bits")
    
    # Guardar d-LUT
    print("\nGuardando d_lut_sigmoid.v...")
    with open('d_lut_sigmoid_positive.v', 'w') as f:
        f.write("// d-LUT generada automÃ¡ticamente (Solo valores positivos)\n")
        f.write(f"// Depth: {len(d_lut)}, Width: {output_bits} bits\n")
        f.write(f"// Rango: [0, 6] en Q4.4\n\n")
        for i, val in enumerate(d_lut):
            f.write(f"lut_memory[{i:4d}] = {output_bits}'b{val:0{output_bits}b}; ")
            f.write(f"// {i}: 0x{val:02X}\n")
    
    # Guardar e-LUT
    print("Guardando e_lut_sigmoid.v...")
    with open('e_lut_sigmoid_positive.v', 'w') as f:
        f.write("// e-LUT generada automÃ¡ticamente (Solo valores positivos)\n")
        f.write(f"// Depth: {len(e_lut)}, Width: {error_width} bits\n")
        f.write(f"// Rango: [0, 6] en Q4.4\n\n")
        for i, val in enumerate(e_lut):
            f.write(f"lut_memory[{i:4d}] = {error_width}'b{val:0{error_width}b}; ")
            f.write(f"// {i}: 0x{val:02X}\n")
    
    print(f"\nArchivos generados:")
    print(f"  - d_lut_sigmoid_positive.v")
    print(f"  - e_lut_sigmoid_positive.v")
    print(f"  - Profundidad d-LUT: {len(d_lut)}")
    print(f"  - Profundidad e-LUT: {len(e_lut)}")
    print(f"  - Error width: {error_width} bits")
    print(f"\n{'='*60}\n")

if __name__ == "__main__":
    main()
