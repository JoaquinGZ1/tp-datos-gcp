-- Staging de clima: hay horas repetidas con valores idénticos.
-- Se dejan una sola vez para que el join con viajes no multiplique filas.

select distinct
    fecha_hora,
    temperatura_c,
    precipitacion_mm,
    viento_kmh,
    codigo_clima

from {{ source('tp_raw', 'clima') }}