* ============================================================
* 01 — Limpieza: base de hogares para Fonasa vs Isapre (IX EPF)
* Proyecto: Fonasa o Isapre: gasto de bolsillo en salud
* Autor: Cristobal Sepulveda      Fecha: 2026-11-26
*
* Entrada:  data/raw/base-personas-ix-epf-stata.dta  (una fila por PERSONA)
*           data/raw/base-gastos-ix-epf-stata.dta    (una fila por PRODUCTO comprado)
* Salida:   data/processed/hogares_salud.dta         (una fila por HOGAR)
*           data/processed/hogares_salud.csv         (la misma base, para R)
*
* Qué hace, en una frase: arma una base con UNA FILA POR HOGAR que tiene el
* sistema de salud del jefe/a (Fonasa o Isapre), cuánto gasta el hogar en
* salud al mes (total y por tipo) y los controles del modelo.
*
* Regla de oro: los datos de data/raw/ NO se modifican. Todo se hace en
* memoria y el resultado se guarda en data/processed/.
* ============================================================


* ------------------------------------------------------------
* PASO 0. Preparar Stata
* ------------------------------------------------------------
* Si Stata quedó parado en scripts/ (al abrir el .do con doble clic), sube a
* la carpeta del proyecto: todas las rutas son relativas a Proyecto_Final.
capture confirm file "data/raw/base-personas-ix-epf-stata.dta"
if _rc != 0 {
    cd ..
}

version 14.1          // 14.1: desde esa versión existe el putexcel moderno que usa 02_modelo.do
clear all             // partir sin datos ni resultados previos
set more off          // que el output no se detenga
capture mkdir "output"
capture mkdir "data/processed"
capture log close     // cierra un log que haya quedado abierto de otra corrida
log using "output/01_limpieza.log", replace text

* Parámetros: lo único que se edita si se quiere cambiar una decisión.
local personas "data/raw/base-personas-ix-epf-stata.dta"
local gastos   "data/raw/base-gastos-ix-epf-stata.dta"
local salida   "data/processed/hogares_salud.dta"
local p_corte  99.5     // percentil para acotar valores extremos (ver PASO 5)


* ------------------------------------------------------------
* PASO 1. Gasto en salud por TIPO, desde la base de gastos
* ------------------------------------------------------------
* Qué se hace: la base de gastos tiene una fila por cada producto que compró
* cada hogar (970 mil filas: pan, bencina, remedios...). Nos quedamos solo con
* la división 06 de la clasificación CCIF (Salud) y sumamos el gasto por hogar
* y por grupo de salud:
*   g = 1  productos médicos y medicamentos
*   g = 2  servicios ambulatorios (consultas, dentista)
*   g = 3  servicios hospitalarios
*   g = 4  exámenes y diagnóstico (laboratorio, imágenes)
*   g = 5  gastos de salud no desglosados
* Por qué: para la figura 2 (en QUÉ gastan los hogares de cada sistema).
use folio d g gasto glosa_ccif using "`gastos'", clear   // solo las columnas que se usan (la base es pesada)
keep if d == "06"                             // d = división CCIF; "06" = Salud
tabulate g                                    // cuántos registros hay de cada grupo de salud
bysort g: generate ejemplo = (_n <= 3)        // marca 3 productos de ejemplo por grupo
list g glosa_ccif if ejemplo == 1, noobs clean   // para comprobar qué es cada grupo
drop ejemplo glosa_ccif

destring g, replace                           // g viene como texto ("1"); reshape necesita número
collapse (sum) gasto, by(folio g)             // suma por hogar y grupo (como group_by + summarise en R)
reshape wide gasto, i(folio) j(g)             // de "una fila por hogar y grupo" a "una fila por hogar"
foreach v of varlist gasto* {
    replace `v' = 0 if missing(`v')           // si el hogar no compró nada de ese grupo, gastó $0
}
rename (gasto1 gasto2 gasto3 gasto4 gasto5) ///
       (g_medicamentos g_ambulatorio g_hospitalario g_examenes g_no_desglosado)
tempfile salud_tipo                           // archivo temporal: se borra solo al terminar
save `salud_tipo'
* Qué deberías ver: el reshape deja ~12.300 hogares (los que compraron algo de
* salud) y 5 columnas de gasto, una por grupo.


* ------------------------------------------------------------
* PASO 2. Una fila por hogar: el sustentador/a (jefe/a de hogar)
* ------------------------------------------------------------
* Qué se hace: la base de personas tiene una fila por integrante del hogar.
* Nos quedamos con el sustentador/a (parentesco == 1), así queda UNA fila por
* hogar. Por qué: la pregunta es sobre el hogar, y el sistema de salud del
* hogar lo definimos como el del jefe/a. El gasto en salud (gastot_d06_hd) y
* el ingreso (ing_total_hogar_hd) ya vienen calculados por el INE para el
* hogar completo y repetidos en cada integrante.
use "`personas'", clear
keep if parentesco == 1                       // 1 = Sustentador/a de hogar
isid folio                                    // comprobación: si hubiera 2 jefes en un hogar, se detiene
keep folio sp02 edad sexo npersonas macrozona fe estrato_muestreo ///
     gastot_d06_hd ing_total_hogar_hd
count
* Qué deberías ver: 15.134 hogares.


* ------------------------------------------------------------
* PASO 3. Variable de interés: Isapre (1) vs Fonasa (0)
* ------------------------------------------------------------
* sp02 = "tipo de sistema de salud al cual se encuentra afiliado". Se crea
* isapre = 1 para Isapre y 0 para Fonasa (todos sus grupos A, B, C, D y
* "Fonasa, no sabe qué grupo"). Se crea vacía (.) y se llena con replace, para
* que todo lo que no sea Fonasa ni Isapre quede como missing.
tabulate sp02, missing
generate isapre = .
replace  isapre = 0 if inrange(sp02, 1, 5)    // Fonasa A, B, C, D y "no sabe qué grupo"
replace  isapre = 1 if sp02 == 7              // Isapre
label define isapre_lbl 0 "Fonasa" 1 "Isapre"
label values isapre isapre_lbl
label variable isapre "Jefe/a de hogar afiliado a Isapre"
* Quiénes quedan FUERA (missing) y por qué:
*   - FF.AA. y de Orden (6) y Otro sistema (8): son sistemas distintos, con
*     reglas de cobertura propias; mezclarlos con Fonasa o Isapre confunde la
*     comparación, y son pocos hogares (371 y 61).
*   - No sabe / No responde / No aplica (-99, -88, -77): no sabemos su sistema.
tabulate isapre, missing
* Qué deberías ver: Fonasa 10.696 · Isapre 3.072 · missing 1.366.


* ------------------------------------------------------------
* PASO 4. Controles y faltantes
* ------------------------------------------------------------
* mujer: 1 si la jefa de hogar es mujer. sexo trae códigos negativos para
* "intersex / no sabe / no responde"; esos quedan como missing (el "if" evita
* que se cuenten como hombres).
generate mujer = (sexo == 2) if inlist(sexo, 1, 2)
label define mujer_lbl 0 "Hombre" 1 "Mujer"
label values mujer mujer_lbl
label variable mujer "Jefa de hogar mujer"

* Nombres más cortos y etiquetas legibles para las tablas
rename gastot_d06_hd      gasto_salud
rename ing_total_hogar_hd ingreso
label variable gasto_salud "Gasto mensual del hogar en salud ($)"
label variable ingreso     "Ingreso total mensual del hogar ($)"
label variable edad        "Edad del jefe/a de hogar"
label variable npersonas   "Número de personas en el hogar"

* ¿Cuántos faltantes tiene cada variable? (misstable no lista las que no tienen)
misstable summarize isapre gasto_salud ingreso edad mujer npersonas macrozona fe

* Hogares con ingreso 0 o negativo: no se pueden comparar "a igual ingreso"
* (probables errores de registro o ingresos no declarados). Se marcan y se
* excluyen de la muestra de análisis (no se borran de la base).
count if ingreso <= 0
generate ing_invalido = (ingreso <= 0)

* Los hogares con gasto en salud = 0 SÍ se mantienen: no gastar en salud en
* el mes es un resultado real (y es más común en Fonasa), no un faltante.
* Sacarlos haría ver a Fonasa más caro de lo que es.
count if gasto_salud == 0
* Qué deberías ver: 122 hogares con ingreso <= 0 y 2.835 con gasto en salud = 0.


* ------------------------------------------------------------
* PASO 5. Valores extremos (outliers)
* ------------------------------------------------------------
* El problema: el gasto en salud y el ingreso tienen colas muy largas (hay
* hogares con más de $5 millones de gasto en salud en un mes, por ejemplo una
* hospitalización). Unos pocos hogares pueden mover mucho un promedio o una
* regresión.
* Decisión: NO se borran (son gastos reales), sino que se ACOTAN (winsorizar)
* al percentil `p_corte': los valores sobre ese percentil se reemplazan por el
* valor del percentil. Se guardan las dos versiones (_w = acotada) y el modelo
* m3 de 02_modelo.do repite el análisis sin acotar, para ver si cambia la conclusión.
foreach v in gasto_salud ingreso {
    _pctile `v' if ing_invalido == 0, percentiles(`p_corte')   // calcula el percentil 99,5
    local corte = r(r1)                                        // y lo guarda en una macro
    count if `v' > `corte' & !missing(`v') & ing_invalido == 0  // cuántos hogares se acotan
    generate `v'_w = min(`v', `corte') if !missing(`v')         // el menor entre el valor y el corte
    label variable `v'_w "`: variable label `v'' (acotado al p`p_corte')"
    display "`v': valores sobre el p`p_corte' ($" %12.0fc `corte' ") acotados a ese valor"
}
* Ingreso en millones: así el coeficiente del modelo se lee como "por cada
* millón de pesos más de ingreso" (en pesos, el coeficiente sería diminuto).
generate ingreso_mill = ingreso_w / 1000000
label variable ingreso_mill "Ingreso del hogar (millones de $, acotado)"
* Qué deberías ver: 75 hogares acotados en cada variable; cortes de $1.382.704
* (gasto en salud) y $11.006.631 (ingreso).


* ------------------------------------------------------------
* PASO 6. Unir el gasto por tipo (merge 1:1 por hogar)
* ------------------------------------------------------------
* Se pega a cada hogar su gasto por tipo del PASO 1. Es 1:1 porque en las dos
* bases hay una sola fila por hogar, y la llave es folio (identificador de hogar).
merge 1:1 folio using `salud_tipo'
* Cómo leer _merge:
*   3 = el hogar está en las dos bases (compró algo de salud)
*   1 = está solo en la base de hogares: no compró nada de salud -> gasto 0
*   2 = estaría solo en la de gastos: no debería pasar; assert lo comprueba
assert _merge != 2
foreach v of varlist g_* {
    replace `v' = 0 if _merge == 1
}
drop _merge
* Comprobación de calidad: la suma de los tipos debería parecerse mucho al
* gasto total en salud que entrega el INE (no es idéntica porque el del INE
* viene imputado, "_hd"). Si la correlación fuera baja, algo estaría mal unido.
egen g_suma = rowtotal(g_*)
correlate g_suma gasto_salud
* Qué deberías ver: 2.835 hogares con _merge == 1 (los mismos con gasto 0 del
* PASO 4) y una correlación de 0,996: la unión está bien hecha.


* ------------------------------------------------------------
* PASO 7. Muestra de análisis, primer descriptivo y guardado
* ------------------------------------------------------------
* muestra = 1 si el hogar tiene todos los datos que usa el modelo y un
* ingreso válido. Las figuras de R y el modelo usan exactamente esta muestra.
generate muestra = !missing(isapre, gasto_salud, ingreso, edad, mujer, npersonas, macrozona) ///
    & ing_invalido == 0
label variable muestra "1 = entra al análisis"
tabulate muestra
tabulate isapre if muestra == 1

* Primer descriptivo, ponderado con el factor de expansión (fe): cada hogar de
* la encuesta representa a fe hogares del país, así los promedios describen a
* los hogares de Chile urbano y no solo a la muestra.
tabstat gasto_salud gasto_salud_w ingreso_w g_medicamentos g_ambulatorio ///
    if muestra == 1 [aweight = fe], ///
    by(isapre) statistics(mean p50 n) format(%12.0fc)

compress                                      // achica los tipos de variable sin perder datos
label data "IX EPF: hogares, gasto en salud y sistema de salud del jefe/a"
save "`salida'", replace

* Copia en CSV para R (03_figuras.R): así R no necesita paquetes extra para leer .dta
export delimited folio isapre gasto_salud gasto_salud_w ingreso ingreso_w g_* ///
    npersonas edad mujer macrozona fe muestra ///
    using "data/processed/hogares_salud.csv", replace nolabel

log close


* ============================================================
* CÓMO SE INTERPRETA EL RESULTADO DE LA LIMPIEZA
* ============================================================
* - Muestra final: 13.652 hogares (10.596 Fonasa y 3.056 Isapre), el 90 % de
*   los 15.134 hogares de la encuesta. Lo que se excluyó está justificado arriba.
* - Primer vistazo (ponderado): los hogares en Isapre gastan en promedio unos
*   $214.000 al mes en salud contra $83.000 en Fonasa (mediana: $108.000 vs $33.000).
* - Pero su ingreso también es mucho mayor (~$3,2 millones vs ~$1,1 millones).
*   Por eso no basta con comparar promedios: el modelo (02_modelo.do) compara
*   hogares de ingreso parecido para separar "ser de Isapre" de "tener más plata".
* - Acotar los extremos casi no cambia los promedios ($214.000 -> $200.000 en
*   Isapre), señal de que los outliers no manejan el resultado.
