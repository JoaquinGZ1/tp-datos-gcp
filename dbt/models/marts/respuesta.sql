-- Las cuatro preguntas del TP, calculadas sobre la tabla de hechos.

with viajes as (
    select * from {{ ref('viajes_validos') }}
)

select
    (select count(*) from viajes)                       as p1_viajes_validos,

    (select round(sum(total_amount), 2)
     from viajes
     where borough = 'Manhattan')                       as p2_total_manhattan,

    (select pickup_location_id
     from viajes
     where fecha_subida = date '2026-09-26'
     group by pickup_location_id
     order by count(*) desc
     limit 1)                                           as p3_zona_top_sabado,

    (select countif(hora_con_lluvia) from viajes)       as p4_viajes_con_lluvia