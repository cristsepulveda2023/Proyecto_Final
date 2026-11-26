* ============================================================
* 02 — Modelo: ¿cuánto más gastan en salud los hogares en Isapre?
* Proyecto: Fonasa o Isapre: gasto de bolsillo en salud
* Autor: Cristobal Sepulveda      Fecha: 2026-11-26
*
* Entrada:  data/processed/hogares_salud.dta  (la genera 01_limpieza.do)
* Salida:   output/02_modelo.log              (todas las salidas de los modelos)
*           output/tablas/modelos.xlsx        (coeficiente de Isapre en cada modelo)
*
* Qué hace, en una frase: estima cuánto más gasta en salud al mes un hogar con
* jefe/a en Isapre que uno en Fonasa, primero sin controles y luego comparando
* hogares parecidos (mismo ingreso, tamaño, edad y sexo del jefe/a, zona).
* ============================================================


* ------------------------------------------------------------
* PASO 0. Preparar Stata y parámetros
* ------------------------------------------------------------
capture confirm file "data/processed/hogares_salud.dta"
if _rc != 0 {
    cd ..                       // si Stata quedó en scripts/, sube a Proyecto_Final
}

version 14.1
clear all
set more off
capture mkdir "output"
capture mkdir "output/tablas"
capture log close
log using "output/02_modelo.log", replace text

* Parámetros: si se quiere cambiar la variable o los controles, se cambia aquí.
local datos     "data/processed/hogares_salud.dta"
local depvar    "gasto_salud_w"                          // gasto mensual en salud (acotado al p99.5)
local controles "ingreso_mill npersonas edad i.mujer i.macrozona"
local peso      "[pweight = fe]"                          // factor de expansión: resultados representativos
local tabla     "output/tablas/modelos.xlsx"

* pweight = "probability weight": cada hogar pesa según cuántos hogares del país
* representa (fe). Así los coeficientes describen a los hogares de Chile urbano
* y no solo a la muestra. Con pweight, Stata usa errores estándar robustos.


* ------------------------------------------------------------
* PASO 1. Cargar la base limpia
* ------------------------------------------------------------
* Se usa solo la muestra de análisis (la misma de las figuras de R).
use "`datos'", clear
keep if muestra == 1
count
* Qué deberías ver: 13.652 hogares.


* ------------------------------------------------------------
* PASO 2. Los modelos
* ------------------------------------------------------------
* Se estiman 4 regresiones, agregando controles de a poco, para ver cómo
* cambia la diferencia Isapre - Fonasa:
*   m0: sin controles. Es la diferencia "bruta" de promedios.
*   m1: + ingreso del hogar. ¿Cuánto de la brecha se debe a que los hogares en
*       Isapre tienen más plata?
*   m2: + tamaño del hogar, edad y sexo del jefe/a, macrozona. Es el modelo
*       principal: compara hogares parecidos en todo eso.
*   m3: robustez. Igual que m2, pero con el gasto SIN acotar. Si da parecido,
*       la conclusión no depende de cómo tratamos los outliers.
* i.isapre e i.macrozona: el "i." le dice a Stata que son categorías y crea una
* dummy por categoría (la base de comparación es Fonasa y la macrozona Norte).
* estimates store guarda cada modelo con un nombre para compararlos después.
regress `depvar' i.isapre `peso'
estimates store m0
regress `depvar' i.isapre ingreso_mill `peso'
estimates store m1
regress `depvar' i.isapre `controles' `peso'
estimates store m2
regress gasto_salud i.isapre `controles' `peso'
estimates store m3

* Tabla comparativa: coeficiente arriba y error estándar abajo, más N y R².
estimates table m0 m1 m2 m3, keep(1.isapre ingreso_mill npersonas edad 1.mujer _cons) ///
    b(%10.0f) se stats(N r2) stfmt(%5.3f)
* Cómo leer cada coeficiente de m2 (todos en pesos al mes, con lo demás igual):
*   1.isapre      = cuánto más gasta un hogar en Isapre que uno en Fonasa
*   ingreso_mill  = cuánto más gasta por cada millón de pesos más de ingreso
*   npersonas     = cuánto más gasta por cada integrante adicional
*   edad          = cuánto más gasta por cada año más de edad del jefe/a
*   1.mujer       = diferencia si la jefa de hogar es mujer
* El R² (~0,14) es bajo, lo normal en datos de hogares: el gasto en salud
* depende mucho de cosas que no observamos (enfermarse o no ese mes).


* ------------------------------------------------------------
* PASO 3. El coeficiente de Isapre en cada modelo, con su intervalo
* ------------------------------------------------------------
* Se arma una matriz con una fila por modelo y 4 columnas: coeficiente, error
* estándar e intervalo de confianza del 95 %. El intervalo se calcula como
* coeficiente ± t crítico × error estándar (invttail da el t crítico).
* _b[1.isapre] y _se[1.isapre] se leen del modelo restaurado, no se copian a mano.
matrix T = J(4, 4, .)
matrix colnames T = coef_isapre ee ic95_inf ic95_sup
local i = 0
foreach m in m0 m1 m2 m3 {
    local ++i
    quietly estimates restore `m'
    matrix T[`i', 1] = _b[1.isapre]
    matrix T[`i', 2] = _se[1.isapre]
    matrix T[`i', 3] = _b[1.isapre] - invttail(e(df_r), 0.025) * _se[1.isapre]
    matrix T[`i', 4] = _b[1.isapre] + invttail(e(df_r), 0.025) * _se[1.isapre]
    display "`m': Isapre se asocia a $" %9.0fc _b[1.isapre] " más de gasto mensual en salud" ///
        " (IC 95%: $" %9.0fc T[`i', 3] " a $" %9.0fc T[`i', 4] ")"
}
matrix rownames T = m0_sin_controles m1_ingreso m2_completo m3_sin_acotar
matrix list T, format(%12.0f)


* ------------------------------------------------------------
* PASO 4. ¿Es una diferencia importante? (importancia económica)
* ------------------------------------------------------------
* Que un coeficiente sea "significativo" no dice si es grande. Para juzgarlo,
* se compara con el gasto medio de un hogar en Fonasa: ¿la diferencia es poco
* o mucho respecto de lo que gasta un hogar típico?
quietly summarize `depvar' [aweight = fe] if isapre == 0     // summarize no acepta pweight; aweight da la misma media ponderada
local media_fonasa = r(mean)
quietly estimates restore m2
display "Gasto medio en salud, hogares Fonasa: $" %9.0fc `media_fonasa'
display "Diferencia de m2 como % de ese gasto: " %5.1f 100 * _b[1.isapre] / `media_fonasa' " %"


* ------------------------------------------------------------
* PASO 5. Exportar la tabla a Excel
* ------------------------------------------------------------
* La tabla se genera con código (putexcel), nunca copiada a mano: si cambian
* los datos o los controles, se vuelve a correr y la tabla se actualiza sola.
putexcel set "`tabla'", replace sheet("isapre")
putexcel A1 = "modelo" B1 = "coef_isapre" C1 = "ee" D1 = "ic95_inf" E1 = "ic95_sup"
putexcel A2 = "m0 sin controles" A3 = "m1 + ingreso" A4 = "m2 completo" A5 = "m3 gasto sin acotar"
putexcel B2 = matrix(T)
display "Tabla exportada a `tabla'"

log close


* ============================================================
* CÓMO SE INTERPRETAN LOS RESULTADOS
* ============================================================
* - m0 (sin controles): los hogares con jefe/a en Isapre gastan en promedio
*   $117.705 más al mes en salud que los de Fonasa.
* - m1 (+ ingreso): la diferencia cae a $52.598, menos de la mitad. Buena parte
*   de la brecha bruta se explica porque los hogares en Isapre tienen más
*   ingresos (y los hogares con más ingreso gastan más en salud: unos $31.000
*   más por cada millón de pesos de ingreso).
* - m2 (modelo principal): comparando hogares de igual ingreso, tamaño, edad y
*   sexo del jefe/a y macrozona, estar en Isapre se asocia a unos $65.900 más
*   al mes de gasto de bolsillo en salud (IC 95 %: $53.000 a $78.800).
* - Importancia económica: $65.900 es cerca del 80 % de lo que gasta al mes un
*   hogar promedio en Fonasa ($81.972). No es solo "significativo": es grande.
* - m3 (gasto sin acotar): $72.842, parecido a m2. La conclusión no depende de
*   cómo se trataron los valores extremos.
* - Lenguaje: "se asocia", no "causa". Los hogares ELIGEN su sistema: quizás
*   los que usan más la salud (o prefieren prestadores privados) se van a
*   Isapre. No observamos estado de salud, así que no podemos separar eso.
