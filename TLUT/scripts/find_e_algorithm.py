#!/usr/bin/env python3
"""
Algorithm 1: Exhaustive Method Finding E in Original LUT
Implementación del algoritmo del paper para encontrar E
"""

import numpy as np
from typing import List

def sigmoid(x):
    """Función sigmoide σ(x) = 1/(1+e^-x)"""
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

def exhaustive_method_finding_e(lut: List[int], band_size: int) -> int:
    """
    Algorithm 1 del paper: Exhaustive Method Finding E in Original LUT
    
    Input:
        lut: LUT array (lista de valores cuantizados)
        band_size: B (tamaño de banda)
    
    Output:
        dnum_max: el número máximo de valores diferentes en una banda (E)
    """
    dnum = []  # Array para almacenar el número de valores únicos por banda
    
    # Iterar sobre cada índice de la LUT
    for i in range(len(lut)):
        k = i + band_size
        
        # Verificar si estamos dentro de los límites
        if i <= len(lut) - band_size:
            # Extraer la banda temporal
            temp = lut[i:k]
            
            # Verificar si estamos en el inicio de una banda (mod(i, B) == 0)
            if i % band_size == 0:
                # Contar valores únicos en esta banda
                unique_values = len(set(temp))
                dnum.append(unique_values)
        else:
            # Resto de la LUT (última banda incompleta)
            temp = lut[i:]
            unique_values = len(set(temp))
            dnum.append(unique_values)
            break
    
    # Retornar el máximo número de valores únicos
    dnum_max = max(dnum) if dnum else 0
    
    return dnum_max, dnum

def calculate_errors_per_band(lut: List[int], band_size: int) -> tuple:
    """
    Calcula los errores reales en cada banda (para T-LUT)
    
    Returns:
        max_unique_errors: E (número máximo de errores únicos)
        all_band_info: información detallada de cada banda
    """
    all_band_info = []
    
    for i in range(0, len(lut), band_size):
        band = lut[i:min(i + band_size, len(lut))]
        min_val = min(band)
        
        # Calcular errores
        errors = [val - min_val for val in band]
        unique_errors = sorted(set(errors))
        
        band_info = {
            'band_index': i // band_size,
            'start_idx': i,
            'end_idx': min(i + band_size - 1, len(lut) - 1),
            'values': band,
            'min_val': min_val,
            'errors': errors,
            'unique_errors': unique_errors,
            'E': len(unique_errors),
            'max_error': max(errors)
        }
        all_band_info.append(band_info)
    
    # E máximo global
    max_unique_errors = max(info['E'] for info in all_band_info)
    max_error_value = max(info['max_error'] for info in all_band_info)
    
    return max_unique_errors, max_error_value, all_band_info

def main():
    print("="*70)
    print("ALGORITHM 1: Exhaustive Method Finding E in Original LUT")
    print("="*70)
    
    # Parámetros
    x_min = 0.0
    x_max = 6.0
    input_int_bits = 4
    input_frac_bits = 4
    output_int_bits = 1
    output_frac_bits = 7
    band_size = 8
    
    print(f"\nConfiguración:")
    print(f"  Entrada:  Q{input_int_bits}.{input_frac_bits}")
    print(f"  Salida:   Q{output_int_bits}.{output_frac_bits}")
    print(f"  Rango:    [{x_min}, {x_max}]")
    print(f"  B (banda): {band_size}")
    
    # Generar LUT de sigmoid
    step = 2 ** (-input_frac_bits)
    x_values = np.arange(x_min, x_max + step/2, step)
    y_values = sigmoid(x_values)
    
    # Cuantizar a Q1.7
    lut = [q_format_encode(y, output_int_bits, output_frac_bits, True) 
           for y in y_values]
    
    print(f"\nLUT generada:")
    print(f"  Longitud: {len(lut)} valores")
    print(f"  Rango: [{min(lut)}, {max(lut)}]")
    
    # Ejecutar Algorithm 1 del paper
    print(f"\n{'='*70}")
    print("EJECUTANDO ALGORITHM 1 (valores únicos por banda)")
    print(f"{'='*70}")
    
    E_paper, dnum_array = exhaustive_method_finding_e(lut, band_size)
    
    print(f"\nResultados del Algorithm 1:")
    print(f"  E (dnum_max): {E_paper}")
    print(f"  Número de bandas analizadas: {len(dnum_array)}")
    print(f"\nValores únicos por banda (dnum array):")
    for i, val in enumerate(dnum_array):
        print(f"    Banda {i}: {val} valores únicos")
    
    # Análisis más detallado con errores
    print(f"\n{'='*70}")
    print("ANÁLISIS DETALLADO: Errores en T-LUT")
    print(f"{'='*70}")
    
    E_errors, max_error, band_details = calculate_errors_per_band(lut, band_size)
    
    print(f"\nResultados del análisis de errores:")
    print(f"  E máximo (errores únicos): {E_errors}")
    print(f"  Error máximo absoluto: {max_error}")
    print(f"  We necesario: {int(np.ceil(np.log2(max_error + 1)))} bits")
    
    # Mostrar detalles de cada banda
    print(f"\n{'='*70}")
    print("DETALLES POR BANDA")
    print(f"{'='*70}")
    
    for info in band_details[:5]:  # Primeras 5 bandas
        print(f"\nBanda {info['band_index']} (índices {info['start_idx']}-{info['end_idx']}):")
        print(f"  Valores:        {info['values']}")
        print(f"  Min (d-LUT):    {info['min_val']} (0x{info['min_val']:02X})")
        print(f"  Errores:        {info['errors']}")
        print(f"  Errores únicos: {info['unique_errors']}")
        print(f"  E:              {info['E']}")
        print(f"  Error máximo:   {info['max_error']}")
    
    if len(band_details) > 5:
        print(f"\n... y {len(band_details) - 5} bandas más")
    
    # Comparación con paper
    print(f"\n{'='*70}")
    print("COMPARACIÓN CON PAPER")
    print(f"{'='*70}")
    
    print(f"\nPaper (con precondición ideal):")
    print(f"  Asume diferencias: 0 o ±1")
    print(f"  E esperado: 3")
    print(f"  We esperado: 2 bits")
    print(f"  Compresibilidad: ~62.48%")
    
    print(f"\nTu implementación (Q1.7 real):")
    print(f"  Diferencias reales: 0 a {max_error}")
    print(f"  E encontrado: {E_errors}")
    print(f"  We necesario: {int(np.ceil(np.log2(max_error + 1)))} bits")
    
    # Calcular compresibilidad
    original_size = len(lut) * (output_int_bits + output_frac_bits)
    d_lut_size = len(band_details) * (output_int_bits + output_frac_bits)
    we = int(np.ceil(np.log2(max_error + 1)))
    e_lut_size = len(lut) * we
    compressed_size = d_lut_size + e_lut_size
    compressibility = (1 - compressed_size / original_size) * 100
    
    print(f"  Compresibilidad: {compressibility:.2f}%")
    
    # Análisis de la precondición
    print(f"\n{'='*70}")
    print("VERIFICACIÓN DE PRECONDICIÓN")
    print(f"{'='*70}")
    
    # Calcular diferencias consecutivas
    differences = [lut[i+1] - lut[i] for i in range(len(lut)-1)]
    unique_diffs = sorted(set(differences))
    max_diff = max(differences)
    min_diff = min(differences)
    
    print(f"\nDiferencias entre valores consecutivos:")
    print(f"  Rango: [{min_diff}, {max_diff}]")
    print(f"  Valores únicos: {unique_diffs[:20]}")  # Primeros 20
    
    if max_diff <= 1 and min_diff >= -1:
        print(f"\n✓ Cumple precondición del paper (diferencias ≤ 1)")
        print(f"  → E debería ser ≤ 3")
        print(f"  → We debería ser 2 bits")
    else:
        print(f"\n✗ NO cumple precondición del paper")
        print(f"  Diferencia máxima: {max_diff} (esperado: 1)")
        print(f"  → E real: {E_errors}")
        print(f"  → We real: {we} bits")
    
    # Resumen final
    print(f"\n{'='*70}")
    print("RESUMEN")
    print(f"{'='*70}")
    print(f"\n✓ Algorithm 1 ejecutado exitosamente")
    print(f"✓ E encontrado: {E_errors} valores únicos de error")
    print(f"✓ Error máximo: {max_error}")
    print(f"✓ We necesario: {we} bits")
    print(f"✓ Compresibilidad lograda: {compressibility:.2f}%")
    
    if we > 2:
        print(f"\n⚠️  Nota:")
        print(f"   We = {we} bits > 2 bits (paper)")
        print(f"   Causa: Q1.7 no cumple precondición de diferencias ≤ 1")
        print(f"   Solución: Aceptar We = {we} (correcto para Q1.7)")
    
    print(f"\n{'='*70}\n")
    
    return E_errors, we, band_details

if __name__ == "__main__":
    main()
