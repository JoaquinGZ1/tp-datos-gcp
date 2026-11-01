-- Regla de negocio: todo viaje de viajes_validos cumple las condiciones
-- de "viaje válido" de la consigna. Devuelve los viajes que no las cumplen.

select *
from {{ ref('viajes_validos') }}
where not (
        fecha_subida between date '2026-09-14' and date '2026-10-11'
    and dropoff_datetime > pickup_datetime
    and fare_amount > 0
    and trip_distance > 0
)
