* ============================================================
* main.do — Corre el flujo Stata del proyecto en orden
* Proyecto: Fonasa o Isapre: gasto de bolsillo en salud
* Uso: ejecutar desde la carpeta raíz Proyecto_Final.
* ============================================================
capture confirm file "scripts/main.do"
if _rc != 0 {
    cd ..
}

do "scripts/00_descargar.do"             // descarga las bases del INE si faltan
do "scripts/00_explorar.do"              // exploración inicial
do "scripts/01_limpieza.do"              // genera hogares_salud.dta y .csv
do "scripts/02_modelo.do"                // estima los modelos y genera modelos.xlsx
do "scripts/04_exportar_tabla_latex.do"  // genera modelos_latex.tex para el informe
