# 04-balance_materia_semanal.R
# Resumen semanal del balance de materia a partir de los datos diarios de
# fabricación (02-fab_queso_sim.csv). Genera 04-balance_materia_semanal.csv.
#
# Criterio: todas las cantidades semanales son TOTALES (suma de los kg de
# cada día). Las concentraciones (g/L, %) no se suman: si se necesitan, se
# obtienen dividiendo los totales de componente entre los totales de leche
# o de queso.
#
# La semana va de domingo a sábado: la leche se recibe de domingo a jueves y
# se fabrica de lunes a viernes, de modo que el viernes se vacía el depósito.
# Así cada semana cierra sin stock y el balance líquido no necesita
# corregirse por la variación de existencias.

library(tidyverse)

diario <- read_csv2("02-fab_queso_sim.csv",
                    locale = locale(decimal_mark = ",", grouping_mark = ".",
                                    encoding = "latin1"),
                    show_col_types = FALSE) |>
  mutate(fecha = dmy(fecha))

# Kilos de cada componente por día
diario_kg <- diario |>
  mutate(
    entrada_mg_kg  = entrada_litros  * entrada_grasa_g_l  / 1000,
    entrada_mp_kg  = entrada_litros  * entrada_prot_g_l   / 1000,
    cuba_fab_mg_kg = cuba_fab_litros * cuba_fab_grasa_g_l / 1000,
    cuba_fab_mp_kg = cuba_fab_litros * cuba_fab_prot_g_l  / 1000,
    queso_mg_kg    = queso_kg * queso_mg_pct / 100,
    queso_esm_kg   = queso_kg * (queso_est_pct - queso_mg_pct) / 100,
    # semana de domingo a sábado, identificada por su domingo de inicio y
    # numerada con la semana ISO de su lunes
    fecha_inicio = floor_date(fecha, unit = "week", week_start = 7),
    semana       = isoweek(fecha_inicio + 1)
  )

semanal <- diario_kg |>
  group_by(fecha_inicio, semana) |>
  reframe(
    dias_fabricacion    = sum(!is.na(queso_kg)),
    entrada_kg          = sum(entrada_kg,      na.rm = TRUE),
    entrada_litros      = sum(entrada_litros,  na.rm = TRUE),
    entrada_mg_kg       = sum(entrada_mg_kg,   na.rm = TRUE),
    entrada_mp_kg       = sum(entrada_mp_kg,   na.rm = TRUE),
    cuba_fab_litros     = sum(cuba_fab_litros, na.rm = TRUE),
    cuba_fab_mg_kg      = sum(cuba_fab_mg_kg,  na.rm = TRUE),
    cuba_fab_mp_kg      = sum(cuba_fab_mp_kg,  na.rm = TRUE),
    stock_cierre_litros = coalesce(last(stock_cierre_litros), 0),
    queso_kg            = sum(queso_kg,        na.rm = TRUE),
    queso_mg_kg         = sum(queso_mg_kg,     na.rm = TRUE),
    queso_esm_kg        = sum(queso_esm_kg,    na.rm = TRUE)
  ) |>
  mutate(
    # Balance líquido: leche en cuba frente a leche recibida (negativo = pérdida)
    balance_liquido_mg = cuba_fab_mg_kg - entrada_mg_kg,
    balance_liquido_mp = cuba_fab_mp_kg - entrada_mp_kg,
    perdida_mg_pct     = 100 * balance_liquido_mg / entrada_mg_kg,
    perdida_mp_pct     = 100 * balance_liquido_mp / entrada_mp_kg,
    # Balance de producción: queso frente a cuba
    balance_produccion_mg = queso_mg_kg - cuba_fab_mg_kg,
    recuperacion_mg_pct   = 100 * queso_mg_kg  / cuba_fab_mg_kg,
    coef_esm_mp_pct       = 100 * queso_esm_kg / cuba_fab_mp_kg,
    litraje_l_kg          = cuba_fab_litros / queso_kg
  )

write.csv2(semanal, "04-balance_materia_semanal.csv",
           row.names = FALSE, fileEncoding = "ISO-8859-1")
