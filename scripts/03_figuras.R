# ============================================================
# 03 — Figuras: gasto de bolsillo en salud, Fonasa vs Isapre (IX EPF)
# Proyecto: Fonasa o Isapre: gasto de bolsillo en salud
# Autor: Cristobal Sepulveda      Fecha: 2026-11-26
# Entrada: data/processed/hogares_salud.csv   (lo genera 01_limpieza.do)
# Salida:  output/figuras/fig1_gasto_por_quintil.png
#          output/figuras/fig2_composicion_gasto.png
#          output/tablas/fig1_datos.csv, output/tablas/fig2_datos.csv
# Por qué en R: ggplot2 da más control del diseño de las figuras que Stata
# (títulos con el hallazgo, ejes en pesos, colores, etiquetas).
# ============================================================
# Correr con R parado en la carpeta Proyecto_Final:
#   Rscript scripts/03_figuras.R     (o abrir y "Source" en RStudio)

library(ggplot2)
library(dplyr)
library(tidyr)
library(scales)

# Pararse en la carpeta del proyecto (Proyecto_Final), esté donde esté R:
# 1) si R quedó en scripts/, sube una carpeta;
# 2) si se corre con "Source" en RStudio, usa la ubicación de este archivo.
if (!file.exists("data/processed/hogares_salud.csv")) {
  if (file.exists("../data/processed/hogares_salud.csv")) {
    setwd("..")
  } else {
    ruta <- tryCatch(dirname(sys.frame(1)$ofile), error = function(e) NULL)
    if (is.null(ruta) && requireNamespace("rstudioapi", quietly = TRUE) && rstudioapi::isAvailable()) {
      ruta <- dirname(rstudioapi::getSourceEditorContext()$path)
    }
    if (!is.null(ruta) && nzchar(ruta)) setwd(file.path(ruta, ".."))
  }
}
if (!file.exists("data/processed/hogares_salud.csv")) {
  stop("No encuentro data/processed/hogares_salud.csv. Corre primero scripts/main.do en Stata ",
       "y abre R en la carpeta Proyecto_Final (Session > Set Working Directory).")
}
cat("Carpeta de trabajo:", getwd(), "\n")
dir.create("output/figuras", showWarnings = FALSE, recursive = TRUE)
dir.create("output/tablas",  showWarnings = FALSE, recursive = TRUE)

fuente <- "Fuente: elaboración propia con la IX Encuesta de Presupuestos Familiares (INE, 2021–2022). 
Promedios ponderados con el factor de expansión."
colores <- c("Fonasa" = "#2b6cb0", "Isapre" = "#dd6b20")
pesos <- label_dollar(prefix = "$", big.mark = ".", decimal.mark = ",")

tema <- theme_minimal(base_size = 12) +
  theme(
    plot.title         = element_text(face = "bold", size = 13),
    plot.title.position = "plot",
    plot.caption       = element_text(color = "grey40", size = 8, hjust = 0),
    plot.caption.position = "plot",
    legend.position    = "top",
    legend.title       = element_blank(),
    panel.grid.minor   = element_blank(),
    panel.grid.major.x = element_blank()
  )

# ------------------------------------------------------------
# Datos: muestra de análisis (misma que el modelo de 02_modelo.do)
# ------------------------------------------------------------
hogares <- read.csv("data/processed/hogares_salud.csv") |>
  filter(muestra == 1) |>
  mutate(sistema = factor(isapre, levels = c(0, 1), labels = c("Fonasa", "Isapre")))

# Quintiles de ingreso del hogar, ponderados con el factor de expansión:
# cada quintil representa al 20 % de los hogares del país (zonas urbanas).
hogares <- hogares |>
  arrange(ingreso) |>
  mutate(acum = cumsum(fe) / sum(fe),
         quintil = pmin(ceiling(acum * 5), 5),
         quintil = factor(quintil, labels = paste0("Q", 1:5)))


# ------------------------------------------------------------
# Figura 1: gasto en salud por quintil de ingreso y sistema
# ------------------------------------------------------------
fig1_datos <- hogares |>
  group_by(quintil, sistema) |>
  summarise(gasto = weighted.mean(gasto_salud_w, fe),
            hogares = n(), .groups = "drop")
write.csv(fig1_datos, "output/tablas/fig1_datos.csv", row.names = FALSE)
print(fig1_datos)

fig1 <- ggplot(fig1_datos, aes(x = quintil, y = gasto, fill = sistema)) +
  geom_col(position = position_dodge(width = 0.8), width = 0.75) +
  geom_text(aes(label = pesos(round(gasto, -3))),
            position = position_dodge(width = 0.8), vjust = -0.4, size = 3) +
  scale_fill_manual(values = colores) +
  scale_y_continuous(labels = pesos, expand = expansion(mult = c(0, 0.1))) +
  labs(
    title    = "Con igual nivel de ingreso, los hogares en Isapre gastan más de su bolsillo en salud",
    subtitle = "Gasto mensual promedio del hogar en salud, según quintil de ingreso y sistema de salud del jefe/a de hogar",
    x = "Quintil de ingreso del hogar (Q1 = 20 % de menores ingresos)",
    y = "Gasto mensual en salud (pesos)",
    caption = paste(fuente, "Gasto acotado al percentil 99,5.")
  ) +
  tema
print(fig1)   # muestra la figura en el panel Plots de RStudio
ggsave("output/figuras/fig1_gasto_por_quintil.png", fig1, width = 9, height = 5.5, dpi = 300, bg = "white")


# ------------------------------------------------------------
# Figura 2: en qué gastan, por sistema de salud
# ------------------------------------------------------------
tipos <- c(g_medicamentos  = "Medicamentos y productos médicos",
           g_ambulatorio   = "Consultas y atención ambulatoria",
           g_examenes      = "Exámenes y diagnóstico",
           g_hospitalario  = "Servicios hospitalarios",
           g_no_desglosado = "Otros (no desglosados)")

fig2_datos <- hogares |>
  pivot_longer(all_of(names(tipos)), names_to = "tipo", values_to = "gasto") |>
  group_by(sistema, tipo) |>
  summarise(gasto = weighted.mean(gasto, fe), .groups = "drop") |>
  mutate(tipo = factor(tipos[tipo], levels = rev(tipos)))
write.csv(fig2_datos, "output/tablas/fig2_datos.csv", row.names = FALSE)
print(fig2_datos)

fig2 <- ggplot(fig2_datos, aes(x = gasto, y = tipo, fill = sistema)) +
  geom_col(position = position_dodge(width = 0.8), width = 0.75) +
  geom_text(aes(label = pesos(round(gasto, -2))),
            position = position_dodge(width = 0.8), hjust = -0.1, size = 3) +
  scale_fill_manual(values = colores) +
  scale_x_continuous(labels = pesos, expand = expansion(mult = c(0, 0.18))) +
  labs(
    title    = "La mayor diferencia está en consultas y atención ambulatoria",
    subtitle = "Gasto mensual promedio del hogar en cada tipo de gasto en salud, según sistema de salud del jefe/a de hogar",
    x = "Gasto mensual promedio (pesos)",
    y = NULL,
    caption = paste(fuente, "Gasto por producto de la base de gastos, sin acotar.")
  ) +
  tema +
  theme(panel.grid.major.x = element_line(color = "grey90"),
        panel.grid.major.y = element_blank())
print(fig2)   # muestra la figura en el panel Plots de RStudio
ggsave("output/figuras/fig2_composicion_gasto.png", fig2, width = 9, height = 5.5, dpi = 300, bg = "white")

cat("Figuras guardadas en output/figuras/\n")
