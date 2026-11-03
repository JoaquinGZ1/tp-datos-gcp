{{ config(severity='warn') }}

-- Aviso (no corta el build): viajes válidos según la consigna, pero con valores
-- imposibles o muy sospechosos para un taxi en Nueva York. No se excluyen, porque
-- la consigna define el viaje válido con cinco reglas y agregar otras cambiaría
-- las respuestas. Quedan señalados para analizarlos uno por uno.
--
-- Reglas de aviso (un viaje puede tener más de un motivo):
--   · distancia mayor a 100 millas
--   · duración mayor a 10 horas
--   · más de 6 pasajeros
--   · propina negativa                (hoy no hay casos: queda como control)
--   · total menor que la tarifa       (hoy no hay casos: queda como control)

with viajes as (
    select
        *,
        datetime_diff(dropoff_datetime, pickup_datetime, second) / 3600 as duracion_horas
    from {{ ref('viajes_validos') }}
),

marcados as (
    select
        *,
        array_to_string([
            if(trip_distance > 100,         'distancia mayor a 100 millas', null),
            if(duracion_horas > 10,         'duración mayor a 10 horas',    null),
            if(passenger_count > 6,         'más de 6 pasajeros',           null),
            if(tip_amount < 0,              'propina negativa',             null),
            if(total_amount < fare_amount,  'total menor que la tarifa',    null)
        ], ', ') as motivo
    from viajes
)

select
    motivo,
    vendor_id,
    pickup_datetime,
    dropoff_datetime,
    pickup_location_id,
    dropoff_location_id,
    passenger_count,
    trip_distance,
    round(duracion_horas, 1)   as duracion_horas,
    fare_amount,
    tip_amount,
    total_amount

from marcados
where motivo != ''
