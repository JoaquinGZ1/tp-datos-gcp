-- Tabla de hechos: un viaje válido por fila, con su zona y el clima de su hora.
-- Partición por día de subida: las preguntas filtran por fecha.
-- Clustering por distrito y zona de subida: las preguntas filtran por Manhattan
-- y agrupan por zona.

{{ config(
    materialized='table',
    partition_by={
        'field': 'fecha_subida',
        'data_type': 'date',
        'granularity': 'day'
    },
    cluster_by=['borough', 'pickup_location_id']
) }}

with viajes as (
    select * from {{ ref('stg_viajes') }}
),

zonas as (
    select * from {{ ref('stg_zonas') }}
),

clima as (
    select * from {{ ref('stg_clima') }}
)

select
    v.*,
    date(v.pickup_datetime)                     as fecha_subida,
    z.zone_name                                 as pickup_zone_name,
    z.borough,
    c.precipitacion_mm,
    coalesce(c.precipitacion_mm > 0, false)     as hora_con_lluvia

from viajes v
-- inner join: la zona de subida tiene que existir en la tabla de zonas
inner join zonas z
    on z.zone_id = v.pickup_location_id
-- cada viaje toma la medición de la hora de su subida (14:35 -> 14:00)
left join clima c
    on c.fecha_hora = datetime_trunc(v.pickup_datetime, hour)

where date(v.pickup_datetime) between date '2026-09-14' and date '2026-10-11'
  and v.dropoff_datetime > v.pickup_datetime
  and v.fare_amount > 0
  and v.trip_distance > 0