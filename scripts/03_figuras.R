# ============================================================
# 03 — Figuras: gasto de bolsillo en salud, Fonasa vs Isapre (IX EPF)
# Proyecto: Fonasa o Isapre: gasto de bolsillo en salud
# Autor: Cristobal Sepulveda      Fecha: 2026-11-26
#
# Entrada: data/processed/hogares_salud.csv   (lo genera 01_limpieza.do en Stata)
# Salida:  output/figuras/fig1_gasto_por_quintil.png
#          output/figuras/fig2_composicion_gasto.png
#          output/tablas/fig1_datos.csv y fig2_datos.csv (los números de cada figura)
#
# ¿Por qué esta parte va en R y no en Stata?
#   Stata hizo la limpieza y el modelo. Para las figuras usamos ggplot2, que
#   da más control del diseño: título con el hallazgo, ejes en pesos chilenos,
#   colores consistentes y etiquetas con los valores (lo trabajado en la T4).
#
# Cómo correrlo: en RStudio, abrir este archivo y apretar "Source"
#   (Ctrl + Shift + S). Las figuras aparecen en el panel Plots y se guardan
#   como PNG en output/figuras/.
# ============================================================


# ------------------------------------------------------------
# PASO 0. Paquetes
# ------------------------------------------------------------
# ggplot2: hacer las figuras · dplyr: filtrar, agrupar y resumir datos
# tidyr: pasar de formato ancho a largo · scales: formato de pesos en los ejes
library(ggplot2)
library(dplyr)
library(tidyr)
library(scales)


# ------------------------------------------------------------
# PASO 1. Pararse en la carpeta del proyecto
# ------------------------------------------------------------
# Las rutas del script son relativas a Proyecto_Final (por ejemplo
# "data/processed/..."), así el proyecto corre en cualquier computador.
# Si R está en otra carpeta, el script la busca solo:
#   - si R quedó en scripts/, sube una carpeta;
#   - si se usó "Source" en RStudio, toma la ubicación de este archivo.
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
# Si igual no encuentra los datos, se detiene con un mensaje claro
# (lo más probable: no se ha corrido la parte de Stata).
if (!file.exists("data/processed/hogares_salud.csv")) {
  stop("No encuentro data/processed/hogares_salud.csv. Corre primero scripts/main.do en Stata ",
       "y abre R en la carpeta Proyecto_Final (Session > Set Working Directory).")
}
cat("Carpeta de trabajo:", getwd(), "\n")
dir.create("output/figuras", showWarnings = FALSE, recursive = TRUE)
dir.create("output/tablas",  showWarnings = FALSE, recursive = TRUE)


# ------------------------------------------------------------
# PASO 2. Estilo común de las figuras
# ------------------------------------------------------------
# Se define una sola vez y se usa en las dos figuras, para que se vean iguales.
# - fuente: nota al pie obligatoria (de dónde salen los datos y cómo se calcularon)
# - colores: Fonasa siempre azul e Isapre siempre naranjo, en todas las figuras
# - pesos: formato chileno en los ejes ($1.000, con punto de miles)
# - tema: fondo limpio, sin líneas innecesarias (sin "chart junk")
fuente <- paste0("Fuente: elaboración propia con la IX Encuesta de Presupuestos Familiares (INE, 2021–2022).\n",
                 "Promedios ponderados con el factor de expansión.")
colores <- c("Fonasa" = "#2b6cb0", "Isapre" = "#dd6b20")
pesos <- label_dollar(prefix = "$", big.mark = ".", decimal.mark = ",")

tema <- theme_minimal(base_size = 12) +
  theme(
    plot.title            = element_text(face = "bold", size = 13),
    plot.title.position   = "plot",
    plot.caption          = element_text(color = "grey40", size = 8, hjust = 0),
    plot.caption.position = "plot",
    legend.position       = "top",
    legend.title          = element_blank(),
    panel.grid.minor      = element_blank(),
    panel.grid.major.x    = element_blank()
  )


# ------------------------------------------------------------
# PASO 3. Cargar los datos y preparar las variables
# ------------------------------------------------------------
# Se lee la base de hogares que dejó Stata (una fila por hogar) y se usa la
# misma muestra del modelo (muestra == 1: 13.652 hogares, 10.596 Fonasa y
# 3.056 Isapre). Así las figuras y la regresión hablan de los mismos hogares.
# "sistema" convierte el 0/1 de isapre en un factor con nombres, para que la
# leyenda diga "Fonasa" e "Isapre" en vez de 0 y 1.
hogares <- read.csv("data/processed/hogares_salud.csv") |>
  filter(muestra == 1) |>
  mutate(sistema = factor(isapre, levels = c(0, 1), labels = c("Fonasa", "Isapre")))

# Quintiles de ingreso: se ordenan los hogares de menor a mayor ingreso y se
# cortan en 5 grupos con el mismo peso. Se usa el factor de expansión (fe):
# cada hogar de la encuesta "representa" a fe hogares del país, así que cada
# quintil queda con el 20 % de los hogares de Chile urbano, no el 20 % de la
# muestra. Q1 = 20 % de menores ingresos; Q5 = 20 % de mayores ingresos.
hogares <- hogares |>
  arrange(ingreso) |>
  mutate(acum    = cumsum(fe) / sum(fe),            # % acumulado de hogares
         quintil = pmin(ceiling(acum * 5), 5),      # 1 a 5 según ese %
         quintil = factor(quintil, labels = paste0("Q", 1:5)))


# ------------------------------------------------------------
# PASO 4. Figura 1: gasto en salud por quintil de ingreso
# ------------------------------------------------------------
# Qué se calcula: el gasto mensual promedio en salud de los hogares Fonasa y
# de los hogares Isapre DENTRO de cada quintil de ingreso (promedio ponderado
# con fe). Se usa el gasto acotado al percentil 99,5 (gasto_salud_w), igual
# que en el modelo, para que unos pocos gastos gigantes no muevan el promedio.
# Por qué así: la pregunta es si los hogares en Isapre gastan más "con igual
# ingreso". Comparar dentro de cada quintil es la forma visual de mantener el
# ingreso parecido (lo que la regresión hace con el control de ingreso).
fig1_datos <- hogares |>
  group_by(quintil, sistema) |>
  summarise(gasto   = weighted.mean(gasto_salud_w, fe),
            hogares = n(),                          # cuántos hogares hay detrás de cada barra
            .groups = "drop")
write.csv(fig1_datos, "output/tablas/fig1_datos.csv", row.names = FALSE)
print(fig1_datos)

# Barras lado a lado (position_dodge): en cada quintil, Fonasa a la izquierda
# e Isapre a la derecha; encima de cada barra, su valor redondeado a miles.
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

# CÓMO SE INTERPRETA LA FIGURA 1
#   - En los 5 quintiles la barra naranja (Isapre) es más alta que la azul
#     (Fonasa): aun comparando hogares de ingreso parecido, los hogares en
#     Isapre gastan más de su bolsillo en salud. Por ejemplo, en Q3 gastan
#     unos $113.000 al mes contra $86.000 en Fonasa; en Q5, $251.000 contra $170.000.
#   - El gasto sube con el ingreso en ambos sistemas: los hogares con más
#     ingreso gastan más en salud, sea cual sea su sistema.
#   - Esto calza con el modelo de 02_modelo.do: al controlar por ingreso, la
#     diferencia baja de ~$118.000 a ~$53.000-66.000, pero no desaparece.
#   - Cuidado: en Q1 hay solo 125 hogares en Isapre (columna "hogares" de
#     fig1_datos), así que su barra es poco precisa. Y es una ASOCIACIÓN, no un
#     efecto causal: los hogares eligen su sistema (quizás usan más la salud).


# ------------------------------------------------------------
# PASO 5. Figura 2: en qué gastan los hogares de cada sistema
# ------------------------------------------------------------
# Qué se calcula: el gasto mensual promedio en cada TIPO de gasto en salud,
# para Fonasa y para Isapre. Los tipos vienen de la base de gastos del INE
# (un registro por producto comprado), que en 01_limpieza.do se sumaron por
# hogar con collapse y se unieron con merge.
# "tipos" traduce el nombre de cada variable a un texto legible para el eje.
tipos <- c(g_medicamentos  = "Medicamentos y productos médicos",
           g_ambulatorio   = "Consultas y atención ambulatoria",
           g_examenes      = "Exámenes y diagnóstico",
           g_hospitalario  = "Servicios hospitalarios",
           g_no_desglosado = "Otros (no desglosados)")

# pivot_longer pasa de "una columna por tipo" (formato ancho) a "una fila por
# hogar y tipo" (formato largo), que es lo que ggplot necesita para dibujar
# una barra por tipo. Después se promedia por sistema y tipo (ponderado con fe).
fig2_datos <- hogares |>
  pivot_longer(all_of(names(tipos)), names_to = "tipo", values_to = "gasto") |>
  group_by(sistema, tipo) |>
  summarise(gasto = weighted.mean(gasto, fe), .groups = "drop") |>
  mutate(tipo = factor(tipos[tipo], levels = rev(tipos)))
write.csv(fig2_datos, "output/tablas/fig2_datos.csv", row.names = FALSE)
print(fig2_datos)

# Barras horizontales: los nombres de los tipos son largos y se leen mejor en
# el eje vertical. Cada valor va escrito al final de su barra.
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

# CÓMO SE INTERPRETA LA FIGURA 2
#   - La mayor brecha está en consultas y atención ambulatoria: los hogares en
#     Isapre gastan unos $94.500 al mes contra $33.600 en Fonasa (~$61.000 más).
#   - Le siguen los medicamentos ($71.600 vs $33.500) y los servicios
#     hospitalarios ($30.300 vs $6.200).
#   - Una lectura posible: en Isapre se usan más prestadores privados, con
#     copagos más altos por consulta; en Fonasa parte de la atención es en la
#     red pública, con copago bajo o cero. No lo verificamos con estos datos:
#     la EPF registra cuánto se gastó, no dónde ni por qué.
#   - Son promedios sin controlar por ingreso: parte de la diferencia es que los
#     hogares en Isapre tienen más ingresos (ver figura 1 y el modelo).

cat("Figuras guardadas en output/figuras/\n")

