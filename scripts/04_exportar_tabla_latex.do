* ============================================================
* 04 — Exportar la tabla de modelos a LaTeX
* Proyecto: Fonasa o Isapre: gasto de bolsillo en salud (IX EPF)
*
* Entrada: data/processed/hogares_salud.dta
* Salida:  output/tablas/modelos_latex.tex
*
* Ejecutar desde la carpeta raíz del proyecto después de main.do.
* Esta tabla se incorpora al informe.tex mediante \input{...}.
* ============================================================

capture confirm file "data/processed/hogares_salud.dta"
if _rc != 0 {
    capture confirm file "../data/processed/hogares_salud.dta"
    if _rc == 0 {
        cd ..
    }
}

version 14.1
clear all
set more off
capture mkdir "output"
capture mkdir "output/tablas"
capture log close
log using "output/04_exportar_tabla_latex.log", replace text

use "data/processed/hogares_salud.dta", clear
keep if muestra == 1

file open tabla using "output/tablas/modelos_latex.tex", write replace
file write tabla "\begin{table}[H]" _n
file write tabla "\centering" _n
file write tabla "\caption{Diferencia estimada del gasto mensual en salud entre hogares Isapre y Fonasa}" _n
file write tabla "\label{tab:modelos}" _n
file write tabla "\small" _n
file write tabla "\resizebox{\textwidth}{!}{%" _n
file write tabla "\begin{tabular}{llrrrrr}" _n
file write tabla "\toprule" _n
file write tabla "Modelo & Especificación & Coeficiente Isapre & EE robusto & IC 95\% & N & \$R^2\$ \\" _n
file write tabla "\midrule" _n

* m0: sin controles
regress gasto_salud_w i.isapre [pweight = fe]
local b  : display %12.0f _b[1.isapre]
local se : display %12.0f _se[1.isapre]
local cr  = invttail(e(df_r), 0.025)
local li : display %12.0f (_b[1.isapre] - `cr' * _se[1.isapre])
local ls : display %12.0f (_b[1.isapre] + `cr' * _se[1.isapre])
local n  : display %9.0f e(N)
local r2 : display %5.3f e(r2)
file write tabla "m0 & Sin controles & `b' & `se' & [`li', `ls'] & `n' & `r2' \\" _n

* m1: agrega ingreso del hogar
regress gasto_salud_w i.isapre ingreso_mill [pweight = fe]
local b  : display %12.0f _b[1.isapre]
local se : display %12.0f _se[1.isapre]
local cr  = invttail(e(df_r), 0.025)
local li : display %12.0f (_b[1.isapre] - `cr' * _se[1.isapre])
local ls : display %12.0f (_b[1.isapre] + `cr' * _se[1.isapre])
local n  : display %9.0f e(N)
local r2 : display %5.3f e(r2)
file write tabla "m1 & + Ingreso & `b' & `se' & [`li', `ls'] & `n' & `r2' \\" _n

* m2: especificación principal
regress gasto_salud_w i.isapre ingreso_mill npersonas edad i.mujer i.macrozona [pweight = fe]
local b  : display %12.0f _b[1.isapre]
local se : display %12.0f _se[1.isapre]
local cr  = invttail(e(df_r), 0.025)
local li : display %12.0f (_b[1.isapre] - `cr' * _se[1.isapre])
local ls : display %12.0f (_b[1.isapre] + `cr' * _se[1.isapre])
local n  : display %9.0f e(N)
local r2 : display %5.3f e(r2)
file write tabla "m2 & Modelo completo & `b' & `se' & [`li', `ls'] & `n' & `r2' \\" _n

* m3: mismo conjunto de controles, gasto en salud sin acotar
regress gasto_salud i.isapre ingreso_mill npersonas edad i.mujer i.macrozona [pweight = fe]
local b  : display %12.0f _b[1.isapre]
local se : display %12.0f _se[1.isapre]
local cr  = invttail(e(df_r), 0.025)
local li : display %12.0f (_b[1.isapre] - `cr' * _se[1.isapre])
local ls : display %12.0f (_b[1.isapre] + `cr' * _se[1.isapre])
local n  : display %9.0f e(N)
local r2 : display %5.3f e(r2)
file write tabla "m3 & Gasto sin acotar & `b' & `se' & [`li', `ls'] & `n' & `r2' \\" _n

file write tabla "\bottomrule" _n
file write tabla "\end{tabular}}" _n
file write tabla "\vspace{0.15cm}" _n
file write tabla "\begin{minipage}{0.98\textwidth}\footnotesize" _n
file write tabla "\textit{Notas:} errores estándar robustos en la columna EE. Intervalos de confianza del 95\%. Todas las especificaciones utilizan el factor de expansión \texttt{fe}. En m0 no se incluyen controles; m1 agrega ingreso; m2 agrega tamaño del hogar, edad, sexo y macrozona; m3 utiliza gasto en salud sin acotar y mantiene el ingreso acotado." _n
file write tabla "\end{minipage}" _n
file write tabla "\end{table}" _n
file close tabla

display "Tabla LaTeX creada: output/tablas/modelos_latex.tex"
log close
