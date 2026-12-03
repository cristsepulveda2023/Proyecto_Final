* ============================================================
* 00 — Primera exploración de las bases de la IX EPF (Hito 1)
* Proyecto: Fonasa o Isapre: gasto de bolsillo en salud
* Autor: Cristobal Sepulveda - Eduardo Guerrero      Fecha: 2026-11-17
*
* Qué hace: abre las tres bases descargadas del INE y busca las variables que
* necesita la pregunta (sistema de salud, gasto en salud, ingreso del hogar).
* No modifica nada: solo mira. Es la "evidencia de que abrimos los datos".
* ============================================================


* ------------------------------------------------------------
* PASO 0. Preparar Stata
* ------------------------------------------------------------

capture confirm file "data/raw/base-personas-ix-epf-stata.dta"
if _rc != 0 {
    cd ..          // si Stata quedó en scripts/, subir a la carpeta del proyecto
}

version 14
clear all
set more off
capture mkdir "output"
capture log close
log using "output/00_explorar.log", replace text


* ------------------------------------------------------------
* PASO 1. Base de personas: ¿qué tiene y dónde están las variables clave?
* ------------------------------------------------------------
use "data/raw/base-personas-ix-epf-stata.dta", clear
describe, short                               // cuántas filas (personas) y columnas tiene

* lookfor busca palabras en el nombre y en la etiqueta de las variables.
* Sirve cuando hay 314 variables y no sabemos cómo se llama cada una.
lookfor salud previsi isapre fonasa           // -> sp02: tipo de sistema de salud
lookfor ingreso                               // -> ing_total_hogar_hd: ingreso del hogar
lookfor folio hogar parentesco jefe           // -> folio: hogar; parentesco: relación con el jefe/a
lookfor factor expansi edad sexo macrozona    // -> fe: factor de expansión
describe ing_total_hog*, fullnames            // nombres completos (Stata los abrevia con ~)

* ¿Cuántos hogares hay? folio identifica al hogar: sus valores únicos = hogares.
codebook folio, compact
* Qué deberías ver: 44.688 personas en 15.134 hogares.


* ------------------------------------------------------------
* PASO 2. Primer vistazo a la pregunta
* ------------------------------------------------------------
* Sistema de salud del jefe/a de hogar (parentesco == 1), con los missing.
tabulate sp02 if parentesco == 1, missing

* Gasto mensual del hogar en salud (gastot_d06_hd, división 06 de la CCIF) e
* ingreso del hogar, por sistema de salud. Sin ponderar: es solo un vistazo.
tabstat gastot_d06_hd ing_total_hog*_hd if parentesco == 1, ///
    by(sp02) stat(mean p50 n) format(%12.0fc)


* ------------------------------------------------------------
* PASO 3. Base de gastos y clasificador CCIF
* ------------------------------------------------------------
* La base de gastos tiene una fila por producto comprado por cada hogar; la
* columna d es la división CCIF (06 = Salud). El clasificador CCIF traduce cada
* código a su nombre (glosa).
use "data/raw/base-gastos-ix-epf-stata.dta", clear
describe, short
describe, fullnames
list in 1/5

use "data/raw/ccif-ix-epf-stata.dta", clear
describe, short
list in 1/10

log close


* ============================================================
* CÓMO SE INTERPRETA ESTA EXPLORACIÓN
* ============================================================
* - La base de personas trae todo lo necesario para la pregunta: el sistema de
*   salud (sp02), el gasto del hogar en salud (gastot_d06_hd), el ingreso del
*   hogar (ing_total_hogar_hd) y el factor de expansión (fe).
* - Hay 3.072 hogares con jefe/a en Isapre y unos 10.700 en Fonasa: suficientes
*   para comparar.
* - Sin controlar nada, los hogares en Isapre gastan ~$217.000 al mes en salud,
*   y los de Fonasa entre ~$38.000 (grupo A) y ~$117.000 (grupo D).
* - Pero el ingreso de los hogares en Isapre es mucho mayor: hay que comparar
*   hogares de ingreso parecido. Eso lo hacen 01_limpieza.do y 02_modelo.do.
