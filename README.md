# TP Integrador · Ingeniería y Análisis de Datos en Google Cloud

UTN Facultad Regional Rosario x TheLab Technology · Joaquín Giménez

Plataforma de datos sobre viajes de taxi amarillo en Nueva York: los datos entran
crudos a BigQuery, se limpian y modelan con dbt, y terminan en una tabla con las
respuestas a las cuatro preguntas del TP.

## Estructura

```
├── README.md
├── RESPUESTAS.md       Las cuatro respuestas
├── schemas/            Schemas de la capa raw (viajes.json y clima.json)
└── dbt/
    ├── dbt_project.yml
    ├── models/
    │   ├── staging/    stg_viajes, stg_clima, stg_zonas y las tres fuentes
    │   └── marts/      viajes_validos y respuesta
    └── tests/          Tests singulares
```

## Parte 1 · Capa raw

`viajes.csv` y `clima.csv` se cargaron en el dataset `tp_raw` (ubicación US),
cada uno con su schema declarado en `schemas/`. Se verificó la carga: `viajes`
quedó con 399.634 filas y `clima` con 676.

Criterio de los schemas: lo confiable se tipa y lo ambiguo queda como texto, para
convertirlo en la capa siguiente.

- `dropoff_datetime` queda como `STRING` porque viene en dos formatos
  (`aaaa-mm-dd` y `dd/mm/aaaa`). Con `DATETIME` la carga falla.
- Los montos (`fare_amount`, `tip_amount`, `total_amount`) son `NUMERIC`: es
  dinero y se suma, y `NUMERIC` guarda decimales exactos.
- Las mediciones de clima son `FLOAT64`: vienen de un sensor y no necesitan
  precisión exacta.
- Los códigos e identificadores (`vendor_id`, zonas, `payment_type`,
  `codigo_clima`) quedan como texto en raw y se convierten en staging.
- Todas las columnas son `NULLABLE`: raw conserva lo que manda el origen y la
  validación del contenido se hace después, con tests.

## Parte 2 · Staging y marts

Las fuentes son `tp_raw.viajes`, `tp_raw.clima` y la tabla pública
`bigquery-public-data.new_york_taxi_trips.taxi_zone_geom`, declaradas en
`dbt/models/staging/_sources.yml`.

**Staging** limpia cada fuente por separado, sin aplicar reglas de negocio:

- `stg_viajes` saca las filas repetidas (dos filas con todas sus columnas iguales
  son el mismo viaje): quedan 398.001. Convierte la fecha de bajada desde sus dos
  formatos y pasa los códigos a número.
- `stg_clima` saca 4 horas repetidas: quedan 672, una por hora. Tres de esas
  horas tenían lluvia, así que sin esta limpieza el join con viajes contaba dos
  veces los viajes de esas horas.
- `stg_zonas` deja una fila por zona (la 56 y la 103 estaban repetidas) y pasa
  `zone_id` de texto a número.

**Marts** aplica las reglas de negocio y lee solo de staging:

- `viajes_validos` une los viajes con su zona de subida y con el clima de la hora
  de subida (un viaje de las 14:35 toma la medición de las 14:00), y se queda con
  los viajes válidos según las cinco reglas de la consigna.
- `respuesta` calcula las cuatro preguntas sobre `viajes_validos`. Sus valores
  son los de `RESPUESTAS.md`.

## Partición y clustering

Se declararon en el `config()` del modelo `dbt/models/marts/viajes_validos.sql`,
que se materializa como tabla.

**Partición por día sobre `fecha_subida`** (la fecha de `pickup_datetime`). Todas
las preguntas se responden sobre la fecha de subida del viaje, y la pregunta 3
filtra un solo día. Con la tabla particionada, una consulta que filtra por fecha
lee solo las particiones de esos días en lugar de la tabla entera. BigQuery
permite particionar por una sola columna, y la fecha del viaje es la que más se
usa para filtrar.

**Clustering por `borough` y `pickup_location_id`**, en ese orden. La pregunta 2
filtra por el distrito Manhattan y la pregunta 3 agrupa por zona de subida. Con
las filas ordenadas por esas columnas, BigQuery saltea los bloques que no tienen
el distrito o la zona buscados. Va primero `borough` porque cada zona pertenece a
un solo distrito: así las zonas de un mismo distrito quedan juntas.

## Decisión de diseño: dónde se aplican las reglas de viaje válido

**Decisión:** las reglas que definen un viaje válido (fecha de subida dentro del
período, bajada posterior a la subida, tarifa y distancia mayores a cero y zona
de subida existente) se aplican en el mart `viajes_validos`. Staging solo limpia
y tipa los datos, sin descartar viajes.

**Alternativa descartada:** filtrar los viajes inválidos ya en `stg_viajes`.

**Motivo:** staging prepara cada fuente para cualquier uso, y qué cuenta como
viaje válido es una regla de negocio de este análisis, no un problema del dato.
Si se filtrara en staging, los viajes descartados desaparecerían de todos los
modelos siguientes y no se podría revisar qué se sacó ni por qué. Además, la
regla de la zona necesita unir los viajes con la tabla de zonas, y unir fuentes
es trabajo de marts.

## Parte 3 · Tests

Cada capa testea lo suyo: staging, claves, valores obligatorios y formatos; marts,
granularidad y reglas de negocio.

**Genéricos** (en los `.yml` de cada carpeta de modelos):

- `not_null` en las fechas y la zona de `stg_viajes`. El de `dropoff_datetime`
  detecta si aparece un formato de fecha nuevo, porque la conversión con `SAFE`
  lo dejaría vacío sin avisar.
- `unique` y `not_null` en `stg_clima.fecha_hora` y `stg_zonas.zone_id`:
  verifican que la limpieza de repetidos funcionó.
- `relationships` entre la zona de subida de `viajes_validos` y `stg_zonas`: toda
  zona de subida existe en la tabla de zonas.
- `not_null` en columnas clave de `viajes_validos` y en las cuatro respuestas.

**Singulares** (en `dbt/tests/`):

- `assert_viajes_validos_cumplen_reglas`: devuelve los viajes de `viajes_validos`
  que no cumplen las reglas de la consigna.
- `assert_viajes_validos_un_viaje_por_fila`: devuelve filas repetidas en
  `viajes_validos`. Detecta un join que multiplique viajes.
- `warn_viajes_valores_imposibles`: un aviso con `severity: warn`, que no corta
  el build. Señala viajes que cumplen las cinco reglas pero tienen valores
  imposibles o sospechosos: más de 100 millas, más de 10 horas o más de 6
  pasajeros. No se excluyen, porque la consigna define el viaje válido con esas
  cinco reglas y agregar otras cambiaría las respuestas, pero quedan señalados
  para revisarlos uno por uno.

## Cómo correrlo

Con el entorno activado y el profile `analytics` configurado en
`~/.dbt/profiles.yml` (no se incluye en el repositorio):

```
cd dbt
dbt build
```

El build termina sin errores, con un aviso del test
`warn_viajes_valores_imposibles`.
