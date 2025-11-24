README — Problema 2 (Unidad T‑LUT) — Proyecto_1___Arquitectura_de_Computadores
================================================================================

Propósito
---------
Este README explica cómo **reproducir** y **simular** la unidad especial del Problema 2:
la “Unidad de interpolación de funciones no lineales (T‑LUT)” que aproxima la función
sigmoide σ(x) en hardware Verilog usando una arquitectura de doble tabla (d‑LUT + e‑LUT).
Incluye prerequisitos, organización del repositorio, generación de tablas, ejecución de
simulaciones en Vivado (GUI y por TCL), y verificación básica.

Contexto técnico resumido
-------------------------
La arquitectura T‑LUT se inspira en el paper de referencia y en el enunciado del curso.
La idea central es **particionar** la LUT original en “bandas” de B muestras, guardar el
**mínimo** de cada banda en una tabla base (d‑LUT) y, en paralelo, guardar en una segunda
tabla (e‑LUT) las **diferencias no negativas** (errores) respecto a ese mínimo. En tiempo
de lectura, se suman ambos valores para reconstruir la muestra original. En este proyecto:

• Entrada x en Q4.4 con signo.  
• Salida σ(x) en Q1.7 con signo.  
• Rango recomendado de aproximación: x ∈ [−6, 6], con saturación fuera de ese rango.  
• Para explotar simetría de σ(x), las tablas generadas cubren x ≥ 0 y el hardware refleja
  el signo/parte entera según corresponda (módulo address_corrector).

**Estructura del repositorio**
- `src/`
  - `address_corrector.v` — Reducción de rango y simetría de σ(x)
  - `threshold_comparators.v` — Comparadores de umbral
  - `d_lut.v` — Memoria base (d-LUT)
  - `e_lut.v` — Memoria de errores (e-LUT)
  - `t_lut_top.v` — Top-level T-LUT (clk, rst, x Q4.4, y Q1.7)
- `sim/`
  - `tb_t_lut_top.v` — Testbench
- `scripts/`
  - `generate_luts.py` — Genera `d_lut_sigmoid_positive.v` y `e_lut_sigmoid_positive.v`
  - `find_e_algorithm.py`— Verificación del algoritmo E
- `data/`
  - `d_lut_sigmoid_positive.v`
  - `e_lut_sigmoid_positive.v`

Prerequisitos
-------------
1) **Python 3.8+** con **NumPy** para generar las tablas:
   - Linux/macOS:
       python3 -V
       python3 -m pip install --user numpy
   - Windows (PowerShell):
       py --version
       py -m pip install --user numpy

2) **Xilinx Vivado** (probado en 2025.1) para compilar y simular Verilog.

3) Herramientas de línea de comandos (opcional) para flujo por TCL:
   - Vivado proporciona xvlog/xelab/xsim.

Parámetros numéricos adoptados
------------------------------
• Formato de entrada: Q4.4 con signo (8 bits totales). Paso = 2^-4 = 0.0625.  
• Dominio recomendado: [−6, 6]. Fuera del dominio, saturación: σ(x)≈0 (x≤−6), σ(x)≈1 (x≥6).  
• Formato de salida: Q1.7 con signo (8 bits totales).  
• Tamaño de banda por defecto en el script: B = 8 muestras.

Generación de tablas (d‑LUT y e‑LUT)
------------------------------------
1) Ubíquese en la carpeta /scripts/ del proyecto.
2) Ejecute el generador con Python (genera ambas tablas para **x∈[0,6]** aprovechando simetría):
       python3 generate_luts.py
   Al finalizar, se emitirán estadísticas de compresión y se crearán los archivos:
       d_lut_sigmoid_positive.v
       e_lut_sigmoid_positive.v
   Colóquelos (o déjelos) donde d_lut.v y e_lut.v los puedan `include`/instanciar. Por simplicidad,
   puede moverlos a /src/verilog/ o mantener una ruta relativa coherente con su `readmemh`/`include`.

3) Parámetros relevantes editables en generate_luts.py:
   - Rango: x_min, x_max  (por defecto 0.0 a 6.0; el hardware refleja a x<0)
   - Formatos: input_int_bits/input_frac_bits (Q4.4), output_int_bits/output_frac_bits (Q1.7)
   - band_size (tamaño de banda B)

4) Nota sobre la **precondición t‑LUT** del paper:
   el enfoque asume, para la LUT “original”, que la diferencia entre dos muestras consecutivas suele ser
   0 o ±1 (tras cuantización). Si su cuantización o paso de muestreo hacen que haya saltos de 2 o más,
   el **ancho de error** crecerá y la compresibilidad caerá. Ajuste B, el dominio o el formato de salida
   para restablecer la condición práctica y mejorar la compresión.

Cómo simular en Vivado (GUI)
----------------------------
1) Abra Vivado y cree un proyecto “RTL Project” **sin** archivos al inicio. Objetivo: su FPGA (por ejemplo, Nexys A7).
2) Agregue fuentes Verilog: todos los .v de /src/verilog/ y los generados d_lut_sigmoid_positive.v y e_lut_sigmoid_positive.v.
3) Agregue el testbench /sim/tb_t_lut_top.v y márquelo como **Simulation Source**.
4) En el “Simulation Settings”, establezca el **Top** del sim como `tb_t_lut_top`.
5) Ejecute **Run Simulation → Run Behavioral Simulation**.
6) Para extender el tiempo de simulación: en la ventana de simulación, ejecute `run 1 ms` (o el tiempo deseado)
   en la consola, o cambie **Settings → Simulation → Runtime** a un valor mayor (por ejemplo, 1 ms).

Cómo simular por línea de comandos (TCL/xsim)
---------------------------------------------
Desde la raíz del repo, puede usar un flujo genérico similar (ajuste rutas si difieren):

    # Compilación (xvlog) de fuentes y testbench
    xvlog -sv ./src/verilog/address_corrector.v               ./src/verilog/threshold_comparators.v               ./src/verilog/d_lut.v ./src/verilog/e_lut.v               ./src/verilog/t_lut_top.v               ./sim/tb_t_lut_top.v

    # Elaboración
    xelab tb_t_lut_top -s tlut_sim

    # Simulación (1 ms de runtime, ajústelo según requiera)
    xsim tlut_sim --runall
    # ó dentro de xsim:
    #   run 1 ms

Interfaz de `t_lut_top` (referencia de uso)
-------------------------------------------
El módulo superior expone, como mínimo:
• `clk` (reloj) y `rst` (reset sincrónico o asincrónico según su implementación).  
• Entrada `x` en **Q4.4** con signo (8 bits).  
• Salida `y` en **Q1.7** con signo (8 bits), correspondiente a σ(x).  
• Señales de `valid/ready` según el testbench (si aplica).  
Consulte los comentarios de `t_lut_top.v` para los nombres exactos de puertos y el timing esperado.

Criterios de verificación funcional
-----------------------------------
1) **Saturación**: para |x|≥6, la salida debe saturar (~0 para x≤−6, ~1 para x≥6 en Q1.7).
2) **Simetría**: σ(x) = 1 − σ(−x). Verifique casos pareados (±0.5, ±1.0, ±2.0, ±4.0, ±6.0).
3) **Dominio fino**: paso de 0.0625 (Q4.4). Muestree varios puntos en [0,6] y confirme monotonicidad.
4) **Reconstrucción**: confirme que `d_lut + e_lut` reproduce el valor cuantizado esperable.
5) **Ancho de error**: el script imprime `Error width` y el tamaño comprimido; valores pequeños implican buena compresión.

Preguntas frecuentes
--------------------
• **¿Por qué las tablas generadas son solo para x≥0?**  
  Se usa la simetría de la sigmoide para reducir memoria; el hardware refleja/ajusta el signo y aplica
  saturación en los extremos. Así, basta tabular [0,6].

• **¿Qué hacer si observo diferencias de 2 o más entre muestras consecutivas?**  
  Eso viola la precondición práctica de t‑LUT. Pruebe a: (i) aumentar el formato de salida (más bits
  fraccionales), (ii) reducir el paso de muestreo (si no viene fijado por Q4.4), o (iii) ajustar el tamaño
  de banda B para equilibrar compresión vs. error.

• **¿Cómo cambio el tamaño de banda o el dominio?**  
  Edite `band_size`, `x_min`, `x_max` en `generate_luts.py` y regenere las tablas.

Créditos y referencia
---------------------
• Paper base: Twofold Lookup Table (t‑LUT) para aproximación eficiente de funciones de activación.  
• Enunciado del curso: especifica formatos (Q4.4/Q1.7), dominio recomendado y la exigencia de entregar
  instrucciones reproducibles y scripts de generación.

Hecho por: Grupo 4 — Unidad T‑LUT (Problema 2).
