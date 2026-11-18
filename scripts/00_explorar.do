* ============================================================
* 00 — Primera exploración de las bases de la IX EPF (Hito 1)
* Proyecto: Fonasa o Isapre: gasto de bolsillo en salud
* Autor: Cristobal Sepulveda      Fecha: 2026-11-17
* Propósito: abrir las bases descargadas y ubicar las variables
*            clave (sistema de salud, gasto en salud, ingreso).
* ============================================================
* Correr con Stata parado en la carpeta Proyecto_Final.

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

* --- Base de personas ----------------------------------------
use "data/raw/base-personas-ix-epf-stata.dta", clear
describe, short
* Buscar las variables clave por su etiqueta (lookfor no da error si no encuentra nada)
lookfor salud previsi isapre fonasa
lookfor ingreso
lookfor folio hogar parentesco jefe
lookfor factor expansi edad sexo macrozona
describe ing_total_hog*, fullnames

* Cuántos hogares hay: folio identifica al hogar
codebook folio, compact

* Sistema de salud del sustentador/a del hogar (parentesco == 1 = jefe de hogar)
tabulate sp02 if parentesco == 1, missing

* Primer vistazo a la pregunta: gasto mensual del hogar en salud (división 06)
* e ingreso del hogar, según el sistema de salud del jefe de hogar
tabstat gastot_d06_hd ing_total_hog*_hd if parentesco == 1, ///
    by(sp02) stat(mean p50 n) format(%12.0fc)

* --- Base de gastos ------------------------------------------
use "data/raw/base-gastos-ix-epf-stata.dta", clear
describe, short
describe, fullnames
list in 1/5

* --- Clasificador CCIF ---------------------------------------
use "data/raw/ccif-ix-epf-stata.dta", clear
describe, short
list in 1/10

log close
