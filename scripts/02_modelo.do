* ============================================================
* 02 — Modelo: ¿cuánto más gastan en salud los hogares en Isapre?
* Proyecto: Fonasa o Isapre: gasto de bolsillo en salud
* Autor: Cristobal Sepulveda      Fecha: 2026-11-26
* Entrada:  data/processed/hogares_salud.dta  (la genera 01_limpieza.do)
* Salida:   output/02_modelo.log, output/tablas/modelos.xlsx
* ============================================================
capture confirm file "data/processed/hogares_salud.dta"
if _rc != 0 {
    cd ..
}

version 14.1
clear all
set more off
capture mkdir "output"
capture mkdir "output/tablas"
capture log close
log using "output/02_modelo.log", replace text

* --- Parámetros ------------------------------------------------
local datos     "data/processed/hogares_salud.dta"
local depvar    "gasto_salud_w"                          // gasto mensual en salud (acotado al p99.5)
local controles "ingreso_mill npersonas edad i.mujer i.macrozona"
local peso      "[pweight = fe]"                          // factor de expansión: resultados representativos
local tabla     "output/tablas/modelos.xlsx"

use "`datos'", clear
keep if muestra == 1
count


* ============================================================
* Modelos
* ============================================================
* m0: diferencia bruta Isapre - Fonasa (sin controles)
* m1: + ingreso del hogar (lo que más difiere entre ambos grupos)
* m2: + tamaño del hogar, edad y sexo del jefe/a, macrozona
* m3: robustez -> m2 con el gasto SIN acotar (¿cambian las conclusiones por los outliers?)
* Con pweight, Stata usa errores estándar robustos automáticamente.
regress `depvar' i.isapre `peso'
estimates store m0
regress `depvar' i.isapre ingreso_mill `peso'
estimates store m1
regress `depvar' i.isapre `controles' `peso'
estimates store m2
regress gasto_salud i.isapre `controles' `peso'
estimates store m3

estimates table m0 m1 m2 m3, keep(1.isapre ingreso_mill npersonas edad 1.mujer _cons) ///
    b(%10.0f) se stats(N r2) stfmt(%5.3f)


* ============================================================
* Coeficiente de Isapre en cada modelo, en pesos
* ============================================================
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

* Importancia económica: el coeficiente de m2 como % del gasto medio en Fonasa
quietly summarize `depvar' [aweight = fe] if isapre == 0     // summarize no acepta pweight; aweight da la misma media ponderada
local media_fonasa = r(mean)
quietly estimates restore m2
display "Gasto medio en salud, hogares Fonasa: $" %9.0fc `media_fonasa'
display "Diferencia de m2 como % de ese gasto: " %5.1f 100 * _b[1.isapre] / `media_fonasa' " %"


* ============================================================
* Exportar la tabla a Excel
* ============================================================
putexcel set "`tabla'", replace sheet("isapre")
putexcel A1 = "modelo" B1 = "coef_isapre" C1 = "ee" D1 = "ic95_inf" E1 = "ic95_sup"
putexcel A2 = "m0 sin controles" A3 = "m1 + ingreso" A4 = "m2 completo" A5 = "m3 gasto sin acotar"
putexcel B2 = matrix(T)
display "Tabla exportada a `tabla'"

log close
