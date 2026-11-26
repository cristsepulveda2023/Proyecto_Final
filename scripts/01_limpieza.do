* ============================================================
* 01 — Limpieza: base de hogares para Fonasa vs Isapre (IX EPF)
* Proyecto: Fonasa o Isapre: gasto de bolsillo en salud
* Autor: Cristobal Sepulveda      Fecha: 2026-11-26
* Entrada:  data/raw/base-personas-ix-epf-stata.dta
*           data/raw/base-gastos-ix-epf-stata.dta
* Salida:   data/processed/hogares_salud.dta  (una fila por hogar)
* Los datos de data/raw/ NO se modifican: todo se hace en memoria.
* ============================================================
* Correr con Stata parado en la carpeta Proyecto_Final.
capture confirm file "data/raw/base-personas-ix-epf-stata.dta"
if _rc != 0 {
    cd ..          // si Stata quedó en scripts/, subir a la carpeta del proyecto
}

version 14.1
clear all
set more off
capture mkdir "output"
capture mkdir "data/processed"
capture log close
log using "output/01_limpieza.log", replace text

* --- Parámetros de la limpieza (lo único que se edita) --------
local personas "data/raw/base-personas-ix-epf-stata.dta"
local gastos   "data/raw/base-gastos-ix-epf-stata.dta"
local salida   "data/processed/hogares_salud.dta"
local p_corte  99.5     // percentil para acotar valores extremos (ver paso 5)


* ============================================================
* 1. Gasto en salud por tipo, desde la base de gastos
* ============================================================
* La base de gastos tiene una fila por producto comprado (970 mil filas).
* Nos quedamos con la división 06 (Salud) y sumamos por hogar y por grupo:
*   1 = productos médicos y medicamentos, 2 = servicios ambulatorios
*   (consultas, dentista), 3 = servicios hospitalarios, 4 = exámenes y
*   diagnóstico (laboratorio, imágenes), 5 = gastos de salud no desglosados.
use folio d g gasto glosa_ccif using "`gastos'", clear
keep if d == "06"
tabulate g                                   // qué grupos de salud existen
bysort g: generate ejemplo = (_n <= 3)          // 3 productos de ejemplo por grupo
list g glosa_ccif if ejemplo == 1, noobs clean
drop ejemplo glosa_ccif

destring g, replace
collapse (sum) gasto, by(folio g)
reshape wide gasto, i(folio) j(g)
foreach v of varlist gasto* {
    replace `v' = 0 if missing(`v')          // grupo sin compras = gasto 0
}
rename (gasto1 gasto2 gasto3 gasto4 gasto5) ///
       (g_medicamentos g_ambulatorio g_hospitalario g_examenes g_no_desglosado)
tempfile salud_tipo
save `salud_tipo'


* ============================================================
* 2. Una fila por hogar: el sustentador/a (jefe de hogar)
* ============================================================
use "`personas'", clear
keep if parentesco == 1                       // 1 = Sustentador/a de hogar
isid folio                                    // comprobación: un jefe/a por hogar
keep folio sp02 edad sexo npersonas macrozona fe estrato_muestreo ///
     gastot_d06_hd ing_total_hogar_hd
count


* ============================================================
* 3. Variable de interés: Isapre (1) vs Fonasa (0)
* ============================================================
tabulate sp02, missing
generate isapre = .
replace  isapre = 0 if inrange(sp02, 1, 5)    // Fonasa A, B, C, D y "no sabe qué grupo"
replace  isapre = 1 if sp02 == 7              // Isapre
label define isapre_lbl 0 "Fonasa" 1 "Isapre"
label values isapre isapre_lbl
label variable isapre "Jefe/a de hogar afiliado a Isapre"
* Se excluyen (quedan en missing):
*   - FF.AA. y de Orden (6) y Otro sistema (8): son sistemas distintos, con
*     reglas de cobertura propias; mezclarlos con Fonasa o Isapre confunde la
*     comparación, y son pocos hogares (371 y 61).
*   - No sabe / No responde / No aplica (-99, -88, -77): no sabemos su sistema.
tabulate isapre, missing


* ============================================================
* 4. Controles y faltantes
* ============================================================
generate mujer = (sexo == 2) if inlist(sexo, 1, 2)   // -999/-99/-88 = sin dato
label define mujer_lbl 0 "Hombre" 1 "Mujer"
label values mujer mujer_lbl
label variable mujer "Jefa de hogar mujer"

rename gastot_d06_hd     gasto_salud
rename ing_total_hogar_hd ingreso
label variable gasto_salud "Gasto mensual del hogar en salud ($)"
label variable ingreso     "Ingreso total mensual del hogar ($)"
label variable edad        "Edad del jefe/a de hogar"
label variable npersonas   "Número de personas en el hogar"

misstable summarize isapre gasto_salud ingreso edad mujer npersonas macrozona fe

* Hogares con ingreso 0 o negativo: no se pueden comparar "a igual ingreso"
* (probables errores de registro o ingresos no declarados). Se marcan y se
* excluyen de la muestra de análisis.
count if ingreso <= 0
generate ing_invalido = (ingreso <= 0)

* Los hogares con gasto en salud = 0 SÍ se mantienen: no gastar en salud en
* el mes es un resultado real (y es más común en Fonasa), no un faltante.
count if gasto_salud == 0


* ============================================================
* 5. Valores extremos (outliers)
* ============================================================
* El gasto en salud y el ingreso tienen colas muy largas (hay hogares con más
* de $5 millones de gasto en salud en un mes: una hospitalización, por ejemplo).
* Unos pocos hogares podrían mover mucho un promedio o una regresión.
* Decisión: NO se borran (son gastos reales), sino que se ACOTAN (winsorizar)
* al percentil `p_corte': los valores sobre ese percentil se reemplazan por
* el valor del percentil. Se guardan las dos versiones para comparar.
foreach v in gasto_salud ingreso {
    _pctile `v' if ing_invalido == 0, percentiles(`p_corte')
    local corte = r(r1)
    count if `v' > `corte' & !missing(`v') & ing_invalido == 0
    generate `v'_w = min(`v', `corte') if !missing(`v')
    label variable `v'_w "`: variable label `v'' (acotado al p`p_corte')"
    display "`v': valores sobre el p`p_corte' ($" %12.0fc `corte' ") acotados a ese valor"
}
generate ingreso_mill = ingreso_w / 1000000
label variable ingreso_mill "Ingreso del hogar (millones de $, acotado)"


* ============================================================
* 6. Unir el gasto en salud por tipo (merge 1:1 por hogar)
* ============================================================
merge 1:1 folio using `salud_tipo'
* _merge == 1: hogares sin ninguna compra de salud registrada -> gasto 0
* _merge == 2: no debería haber (todo hogar de la base de gastos está en personas)
assert _merge != 2
foreach v of varlist g_* {
    replace `v' = 0 if _merge == 1
}
drop _merge
* Comprobación: la suma por tipo debería parecerse al gasto total en salud
* (no es idéntica porque gasto_salud viene imputado por el INE, "_hd").
egen g_suma = rowtotal(g_*)
correlate g_suma gasto_salud


* ============================================================
* 7. Muestra de análisis y guardado
* ============================================================
generate muestra = !missing(isapre, gasto_salud, ingreso, edad, mujer, npersonas, macrozona) ///
    & ing_invalido == 0
label variable muestra "1 = entra al análisis"
tabulate muestra
tabulate isapre if muestra == 1

* Primer descriptivo ponderado con el factor de expansión (representa a los hogares)
tabstat gasto_salud gasto_salud_w ingreso_w g_medicamentos g_ambulatorio ///
    if muestra == 1 [aweight = fe], ///
    by(isapre) statistics(mean p50 n) format(%12.0fc)

compress
label data "IX EPF: hogares, gasto en salud y sistema de salud del jefe/a"
save "`salida'", replace

* Copia en CSV para R (03_figuras.R): así R no necesita paquetes extra para leer .dta
export delimited folio isapre gasto_salud gasto_salud_w ingreso ingreso_w g_* ///
    npersonas edad mujer macrozona fe muestra ///
    using "data/processed/hogares_salud.csv", replace nolabel

log close
