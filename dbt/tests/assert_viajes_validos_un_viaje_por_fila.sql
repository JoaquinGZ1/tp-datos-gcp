-- Granularidad: cada fila de viajes_validos es un viaje distinto.
-- Si un join multiplicó filas (por ejemplo, una hora de clima repetida),
-- aparecen filas idénticas. Devuelve las filas que se repiten.

select
    to_json_string(v) as fila,
    count(*)          as veces
from {{ ref('viajes_validos') }} v
group by fila
having count(*) > 1
