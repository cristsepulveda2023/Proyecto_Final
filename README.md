# Fonasa o Isapre: gasto de bolsillo en salud de los hogares (IX EPF)

**Proyecto final · Fundamentos de Programación para Análisis Económico · UdeC-EAN · 2026-2**
Equipo: Cristóbal Sepúlveda

> Estado: **Hito 1 (propuesta)**. El repositorio irá creciendo con cada hito.
> La propuesta está en [`propuesta/propuesta.pdf`](propuesta/propuesta.pdf).

## Pregunta

¿Cuánto más gastan de su bolsillo en salud al mes los hogares cuyo jefe de hogar
está afiliado a una Isapre, comparados con hogares en Fonasa con igual ingreso,
número de integrantes, edad del jefe de hogar y región?

## Datos

- **Fuente:** Instituto Nacional de Estadísticas (INE), *IX Encuesta de Presupuestos
  Familiares (EPF)*, octubre de 2021 a septiembre de 2022.
- **Enlace:** <https://www.ine.gob.cl/estadisticas/sociales/ingresos-y-gastos/encuesta-de-presupuestos-familiares>
- **Fecha de descarga:** [completar: dd-mm-2026]
- **Unidad:** hogares de las capitales regionales (zonas urbanas de las 16 regiones),
  con factor de expansión.
- **Bases y variables** (nombres por confirmar con el libro de códigos de la EPF):
  - *Gastos:* gasto por producto según CCIF; la división 06 (Salud) da el gasto de bolsillo en salud.
  - *Personas:* sistema previsional de salud (Fonasa, Isapre u otro), edad y sexo.
  - *Hogares:* ingreso total, número de integrantes, región y factor de expansión.

Los datos originales van en `data/raw/` y **no se editan**.

## Estructura

```
Proyecto_Final/
├── data/
│   ├── raw/          bases originales de la EPF (sin editar)
│   └── processed/    base de hogares limpia que generan los scripts
├── scripts/          scripts numerados: 01_limpieza.do → 02_modelo.do → 03_figuras.R
├── output/
│   ├── figuras/
│   └── tablas/
└── propuesta/        propuesta del Hito 1
```

## Reparto R / Stata

| Etapa | Herramienta | Por qué |
|---|---|---|
| `01_limpieza.do` | Stata | Une bases de distinto nivel (gastos → hogar con `collapse`; personas → jefe de hogar) con `merge`; trata faltantes y outliers. |
| `02_modelo.do` | Stata | Regresión con categóricas (`i.`) y factor de expansión; tabla con `esttab`. |
| `03_figuras.R` | R | Figuras con `ggplot2`, con más control del diseño (lo trabajado en la T4). |

## Cómo reproducir

1. Descargar las bases de la IX EPF desde el enlace de arriba y dejarlas en `data/raw/`.
2. Correr los scripts en orden: `01` → `02` → `03`.

*(Se completa a medida que existan los scripts.)*

## Declaración de autoría y uso de IA
- Herramienta utilizada: Claude (Claude Code)
- Para qué la usé: elegir una pregunta de salud que se pueda responder con datos de la INE, y redactar la propuesta y este README a partir de la pauta del proyecto.
- Qué hice yo: ____ (completar)
- Verificación: confirmo que entiendo y puedo explicar todo lo que entrego.
