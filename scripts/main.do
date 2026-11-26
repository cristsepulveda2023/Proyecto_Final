* ============================================================
* main.do — Corre todo el proyecto de cero, en orden
* Proyecto: Fonasa o Isapre: gasto de bolsillo en salud
* Uso: abrir Stata en la carpeta Proyecto_Final y correr este archivo.
* ============================================================
capture confirm file "scripts/main.do"
if _rc != 0 {
    cd ..
}

do "scripts/00_descargar.do"    // baja las bases del INE si no están
do "scripts/00_explorar.do"     // primera exploración (Hito 1)
do "scripts/01_limpieza.do"     // -> data/processed/hogares_salud.dta
do "scripts/02_modelo.do"       // -> output/02_modelo.log, output/tablas/modelos.xlsx
