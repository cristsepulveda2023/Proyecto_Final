# Fonasa o Isapre: gasto de bolsillo en salud de los hogares (IX EPF)

**Proyecto final · Fundamentos de Programación para Análisis Económico · UdeC-EAN · 2026-2**
Equipo: Cristóbal Sepúlveda - Eduardo Guerrero

> Estado: **Entrega final (Hito 4)**.
> - Informe (LaTeX): [`informe/informe_final.tex`](informe/informe_final.tex) → [`informe/informe_final.pdf`](informe/informe_final.pdf)
> - Presentación (Quarto): [`presentacion.qmd`](presentacion.qmd) → [`presentacion.html`](presentacion.html)
> - Propuesta (Hito 1): [`propuesta/propuesta.pdf`](propuesta/propuesta.pdf)

## Pregunta

¿Cuánto más gastan de su bolsillo en salud al mes los hogares cuyo jefe de hogar
está afiliado a una Isapre, comparados con hogares en Fonasa con igual ingreso,
número de integrantes, edad del jefe de hogar y macrozona?

## Datos

- **Fuente:** Instituto Nacional de Estadísticas (INE), *IX Encuesta de Presupuestos
  Familiares (EPF)*, octubre de 2021 a septiembre de 2022.
- **Página:** <https://www.ine.gob.cl/estadisticas/sociales/ingresos-y-gastos/encuesta-de-presupuestos-familiares>
  (Bases de datos › IX EPF).
- **Fecha de descarga:** 17-11-2026.
- **Unidad:** hogares de las capitales regionales (zonas urbanas de las 16 regiones),
  con factor de expansión `fe`.

| Archivo (en `data/raw/`) | Tamaño | Contenido |
|---|---:|---|
| [`base-personas-ix-epf-stata.dta`](https://www.ine.gob.cl/docs/default-source/encuesta-de-presupuestos-familiares/bbdd/ix-epf-(octubre-2021---septiembre-2022)/base-personas-ix-epf-stata.dta?sfvrsn=ba34a5ee_12&download=true) | 48 MB | 44.688 personas en 15.134 hogares · 314 variables |
| [`base-gastos-ix-epf-stata.dta`](https://www.ine.gob.cl/docs/default-source/encuesta-de-presupuestos-familiares/bbdd/ix-epf-(octubre-2021---septiembre-2022)/base-gastos-ix-epf-stata.dta?sfvrsn=27bebde3_8&download=true) | 205 MB | 970.773 registros de gasto · 14 variables |
| [`ccif-ix-epf-stata.dta`](https://www.ine.gob.cl/docs/default-source/encuesta-de-presupuestos-familiares/bbdd/ix-epf-(octubre-2021---septiembre-2022)/ccif-ix-epf-stata.dta?sfvrsn=130d900c_6&download=true) | 0,3 MB | Clasificador CCIF: 1.666 códigos |

> **Las bases no están en el repositorio** porque pesan más de lo que GitHub acepta
> (máximo 100 MB por archivo). No hay que bajarlas a mano: `scripts/00_descargar.do`
> las descarga desde el INE a `data/raw/` si no están, sin editarlas.

**Variables clave** (base de personas; `folio` identifica al hogar):

| Variable | Qué es | Rol |
|---|---|---|
| `sp02` | Sistema de salud (Fonasa A–D, Isapre, FF.AA., otro) | Variable de interés, del sustentador/a (`parentesco == 1`) |
| `gastot_d06_hd` | Gasto mensual del hogar en salud (división 06 CCIF), pesos | Variable dependiente |
| `ing_total_hogar_hd` | Ingreso total del hogar, pesos | Control |
| `npersonas`, `edad`, `sexo`, `macrozona` | Tamaño del hogar y características del jefe/a | Controles |
| `fe` | Factor de expansión | Ponderador |

## Estructura

```
Proyecto_Final/
├── data/
│   ├── raw/            bases originales de la EPF (se descargan solas; no se editan)
│   └── processed/      hogares_salud.dta y .csv: una fila por hogar (los genera 01_limpieza.do)
├── scripts/
│   ├── main.do                     corre todo en orden
│   ├── 00_descargar.do             baja las bases del INE si faltan
│   ├── 00_explorar.do              primera exploración (Hito 1)
│   ├── 01_limpieza.do              limpieza → data/processed/
│   ├── 02_modelo.do                modelos → output/
│   ├── 03_figuras.R                figuras con ggplot2 → output/figuras/
│   └── 04_exportar_tabla_latex.do  tabla de modelos en LaTeX → output/tablas/
├── output/
│   ├── 0X_*.log        bitácora de cada script
│   ├── tablas/         modelos.xlsx, modelos_latex.tex y datos de cada figura (.csv)
│   └── figuras/        fig1_gasto_por_quintil.png, fig2_composicion_gasto.png
├── propuesta/          propuesta del Hito 1
├── informe/            informe final: informe_final.tex → informe_final.pdf
├── presentacion.qmd → presentacion.html   presentación final (Quarto, un solo .html)
├── custom.scss         diseño de la presentación (colores y tipografía)
└── README.md
```

## Cómo reproducir

1. **Stata** (14.1 o superior), parado en la carpeta `Proyecto_Final`: correr
   `scripts/main.do`. Descarga las bases del INE si no están (~255 MB, unos minutos
   la primera vez) y corre `00` → `01` → `02` → `04`.
2. **R** (con `ggplot2`, `dplyr`, `tidyr` y `scales`), parado en la misma carpeta:
   correr `scripts/03_figuras.R` (en RStudio: abrir y *Source*; o `Rscript scripts/03_figuras.R`).
   Lee `data/processed/hogares_salud.csv`, que deja el paso 1.
3. **Presentación:** en RStudio abrir `presentacion.qmd` y apretar **Render**
   (paquetes extra: `modelsummary`, `tinytable`, `sandwich`). Genera `presentacion.html`,
   un solo archivo que se abre con doble clic.
4. **Informe:** compilar `informe/informe_final.tex` (Overleaf o pdfLaTeX) con la raíz del
   proyecto como carpeta de trabajo. Lee `output/tablas/modelos_latex.tex` y las figuras de
   `output/figuras/`, así que va después de los pasos 1 y 2.

Probado desde una copia limpia del repositorio, sin datos: corre completo y da los
mismos resultados.

## Reparto R / Stata

| Etapa | Herramienta | Por qué |
|---|---|---|
| `00_descargar.do`, `00_explorar.do` | Stata | Descarga y primera exploración de las bases. |
| `01_limpieza.do` | Stata | Une bases de distinto nivel (gastos por producto → hogar con `collapse` + `reshape`; `merge 1:1` por hogar); trata faltantes y outliers. |
| `02_modelo.do` | Stata | Regresión con categóricas (`i.`) y factor de expansión (`pweight`); tabla con `putexcel`. |
| `04_exportar_tabla_latex.do` | Stata | Escribe la tabla de los modelos m0–m3 directo en LaTeX (`file write`), para insertarla en el informe con `\input{}` sin copiar números a mano. |
| `03_figuras.R` | R | Figuras con `ggplot2`: más control del diseño (títulos con el hallazgo, ejes en pesos, colores), lo trabajado en la T4. Stata le entrega a R la base limpia en CSV. |
| `presentacion.qmd` | R (Quarto) | Presentación en HTML: lee la base limpia y los datos de las figuras; vuelve a estimar los modelos con `lm()` (mismos coeficientes y errores estándar que Stata) para la tabla con `modelsummary`. |
| `informe/informe_final.tex` | LaTeX | Informe en PDF; la tabla entra con `\input` y las figuras con `\includegraphics`, nada pegado a mano. |

## Limpieza: decisiones y justificación

| Decisión | Hogares | Por qué |
|---|---:|---|
| Una fila por hogar: el sustentador/a (`parentesco == 1`) | 15.134 | La pregunta es sobre el hogar; el sistema de salud se toma del jefe/a. |
| `isapre = 1` si `sp02 == 7`; `= 0` si Fonasa A–D o «no sabe qué grupo» (`sp02` 1–5) | 3.072 / 10.696 | Es la comparación de la pregunta. |
| Se excluyen FF.AA. y de Orden (371) y Otro sistema (61) | 432 | Sistemas con reglas propias; mezclarlos confunde la comparación. |
| Se excluyen «No sabe / No responde / No aplica» en `sp02` | 934 | No sabemos su sistema de salud. |
| Se excluyen hogares con ingreso ≤ 0 | 122 | No se pueden comparar «a igual ingreso»; probables errores o ingresos no declarados. |
| Se **mantienen** hogares con gasto en salud = 0 | 2.835 | No gastar en el mes es un resultado real, no un faltante. |
| Gasto e ingreso **acotados** (winsorizados) al percentil 99,5 | 75 c/u | Colas muy largas (gastos de más de $5 millones en un mes). No se borran: el valor se reemplaza por el del p99,5 ($1.382.704 en gasto; $11.006.631 en ingreso). El modelo `m3` repite el análisis sin acotar. |
| Gasto por tipo (medicamentos, ambulatorio, hospitalario, exámenes) desde la base de gastos, unido con `merge 1:1 folio` | — | Para describir en qué gastan. Su suma correlaciona 0,996 con el total del INE. |

**Muestra de análisis:** 13.652 hogares (10.596 Fonasa y 3.056 Isapre).

## Resultados

Gasto mensual del hogar en salud sobre Isapre (1) vs Fonasa (0), ponderado con el
factor de expansión. Errores estándar robustos.

| Modelo | Controles | Isapre vs Fonasa | IC 95 % |
|---|---|---:|---|
| `m0` | ninguno | +$117.705 | $106.252 a $129.158 |
| `m1` | + ingreso del hogar | +$52.598 | $40.015 a $65.182 |
| `m2` | + tamaño del hogar, edad y sexo del jefe/a, macrozona | **+$65.872** | $52.989 a $78.755 |
| `m3` | `m2` con el gasto sin acotar | +$72.842 | $55.131 a $90.553 |

- La diferencia bruta se reduce a menos de la mitad al controlar por ingreso: buena parte
  de la brecha se explica porque los hogares en Isapre tienen más ingresos.
- Con todos los controles, estar en Isapre se asocia a unos **$65.900 más al mes** de gasto
  de bolsillo en salud, cerca de un **80 %** del gasto medio de un hogar en Fonasa ($81.972).
- Al agregar tamaño, edad, sexo y macrozona (m2), la brecha **sube** respecto de m1: no todos los
  controles la reducen.
- **Robustez:** sin acotar el gasto (m3) la brecha es $72.842; la conclusión se mantiene.
- Es una **asociación**: los hogares eligen su sistema de salud.

La misma tabla, en formato LaTeX para el informe, está en `output/tablas/modelos_latex.tex` (la genera `04_exportar_tabla_latex.do`).

## Figuras (R)

**Figura 1** · `output/figuras/fig1_gasto_por_quintil.png`: en **todos** los quintiles
de ingreso, los hogares en Isapre gastan más en salud que los de Fonasa (por ejemplo,
Q3: $113.000 vs $86.000; Q5: $251.000 vs $170.000). Ojo: en Q1 hay solo 125 hogares en
Isapre, así que ese promedio es poco preciso.

**Figura 2** · `output/figuras/fig2_composicion_gasto.png`: la mayor diferencia está en
**consultas y atención ambulatoria** ($94.500 vs $33.600 al mes), seguida de
medicamentos ($71.600 vs $33.500) y servicios hospitalarios ($30.300 vs $6.200).

## Declaración de autoría y uso de IA
- Herramienta utilizada: Claude (Claude Code)
- Para qué la usé: elegir opciones a una pregunta de salud que se pueda responder con datos de la INE; redactar la propuesta y este README; ayudar en scripts de descarga, limpieza, modelo (Stata) y figuras (R), y probarlos.
