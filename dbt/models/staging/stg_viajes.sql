-- Staging de viajes: saca duplicados exactos y tipa las columnas.
-- No filtra viajes inválidos: esa regla de negocio se aplica en marts.

with origen as (
    -- dos filas son el mismo viaje si coinciden en todas sus columnas
    select distinct *
    from {{ source('tp_raw', 'viajes') }}
)

select
    cast(vendor_id as int64)            as vendor_id,
    pickup_datetime,
    -- la bajada viene en dos formatos: aaaa-mm-dd y dd/mm/aaaa
    coalesce(
        safe.parse_datetime('%Y-%m-%d %H:%M:%S', dropoff_datetime),
        safe.parse_datetime('%d/%m/%Y %H:%M:%S', dropoff_datetime)
    )                                   as dropoff_datetime,
    passenger_count,
    trip_distance,
    cast(pickup_location_id as int64)   as pickup_location_id,
    cast(dropoff_location_id as int64)  as dropoff_location_id,
    cast(payment_type as int64)         as payment_type,
    fare_amount,
    tip_amount,
    total_amount

from origen