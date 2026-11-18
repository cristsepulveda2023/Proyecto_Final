# Informalidad e ingresos laborales en Chile (ESI 2025)

**Proyecto final · Fundamentos de Programación para Análisis Económico · UdeC-EAN · 2026-2**
Equipo: Cristóbal Sepúlveda

> Estado: **Hito 1 (propuesta)**. El repositorio irá creciendo con cada hito.

## Pregunta

¿Cuánto menor es el ingreso mensual de la ocupación principal de los trabajadores
informales en Chile, comparados con trabajadores formales de igual sexo, edad,
nivel educativo y región?

## Datos

- **Fuente:** Instituto Nacional de Estadísticas (INE), *Encuesta Suplementaria de
  Ingresos (ESI) 2025*, módulo de la Encuesta Nacional de Empleo aplicado en el
  trimestre octubre-diciembre de 2025.
- **Enlace:** <https://www.ine.gob.cl/estadisticas/sociales/ingresos-y-gastos/encuesta-suplementaria-de-ingresos>
- **Fecha de descarga:** [completar: dd-mm-2026]
- **Unidad:** personas ocupadas de 15 años o más; muestra representativa nacional
  y regional, con factor de expansión.
- **Variables principales** (nombres por confirmar con el libro de códigos de la ESI):
  ingreso de la ocupación principal, condición de formalidad/informalidad,
  sexo, edad, nivel educativo (CINE), región y factor de expansión.

Los datos originales van en `data/raw/` y **no se editan**.

## Estructura

```
Proyecto_Final/
├── data/
│   ├── raw/          datos originales de la ESI (sin editar)
│   └── processed/    base limpia que generan los scripts
├── scripts/          scripts numerados: 01_limpieza.do → 02_modelo.do → 03_figuras.R
├── output/
│   ├── figuras/
│   └── tablas/
└── propuesta/        propuesta del Hito 1
```

## Reparto R / Stata

| Etapa | Herramienta | Por qué |
|---|---|---|
| `01_limpieza.do` | Stata | Lectura de la encuesta, faltantes, outliers y etiquetas; Stata está hecho para microdatos de encuestas. |
| `02_modelo.do` | Stata | Regresión con categóricas (`i.`) y factor de expansión; tabla con `esttab`. |
| `03_figuras.R` | R | Figuras con `ggplot2`, con más control del diseño (lo trabajado en la T4). |

## Cómo reproducir

1. Descargar la base de la ESI 2025 desde el enlace de arriba y dejarla en `data/raw/`.
2. Correr los scripts en orden: `01` → `02` → `03`.

*(Se completa a medida que existan los scripts.)*

## Declaración de autoría y uso de IA
- Herramienta utilizada: Claude (Claude Code)
- Para qué la usé: ordenar la propuesta y este README a partir de la pauta del proyecto, y elegir una pregunta que se pueda responder con datos de la INE.
- Qué hice yo: ____ (completar)
- Verificación: confirmo que entiendo y puedo explicar todo lo que entrego.
