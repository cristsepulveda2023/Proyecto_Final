* ============================================================
* 00 — Descargar las bases de la IX EPF desde el INE (si faltan)
* Proyecto: Fonasa o Isapre: gasto de bolsillo en salud
* Autor: Cristobal Sepulveda      Fecha: 2026-11-26
* Las bases pesan hasta 205 MB y GitHub acepta máximo 100 MB por archivo,
* así que no están en el repositorio. Este script las baja desde la página
* oficial del INE a data/raw/, solo si todavía no están. No las modifica.
* Fuente: https://www.ine.gob.cl/estadisticas/sociales/ingresos-y-gastos/encuesta-de-presupuestos-familiares
* Fecha de la descarga original: 17-11-2026.
* ============================================================
capture confirm file "scripts/00_descargar.do"
if _rc != 0 {
    cd ..
}

* Si Stata quedó en scripts/, sube a Proyecto_Final; crea data/raw/ si no existe.
capture mkdir "data"
capture mkdir "data/raw"

local base "https://www.ine.gob.cl/docs/default-source/encuesta-de-presupuestos-familiares/bbdd/ix-epf-(octubre-2021---septiembre-2022)"
local archivos   "base-personas-ix-epf-stata.dta base-gastos-ix-epf-stata.dta ccif-ix-epf-stata.dta"
local versiones  "ba34a5ee_12 27bebde3_8 130d900c_6"     // parámetro sfvrsn de cada enlace del INE

* Para cada archivo: si ya está en data/raw/, no hace nada; si falta, lo baja.
* copy descarga desde una dirección web y guarda el archivo tal cual (sin editarlo).
* El parámetro sfvrsn identifica la versión del archivo en el sitio del INE.
local i = 0
foreach f of local archivos {
    local ++i
    local v : word `i' of `versiones'
    capture confirm file "data/raw/`f'"
    if _rc == 0 {
        display "Ya existe: data/raw/`f'"
    }
    else {
        display "Descargando `f' desde el INE (puede tardar unos minutos)..."
        copy "`base'/`f'?sfvrsn=`v'&download=true" "data/raw/`f'"
    }
}

* Qué deberías ver: "Ya existe: ..." para cada archivo (si ya estaban), o
* "Descargando ..." la primera vez. Si falla la descarga, revisar la conexión
* o bajar los archivos a mano desde la página del INE (enlaces en el README).
