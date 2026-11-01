-- Staging de zonas: zone_id viene como texto y algunas zonas están repetidas
-- (mismo nombre y distrito). Se deja una fila por zona y el id como entero.

select
    cast(zone_id as int64)  as zone_id,
    any_value(zone_name)    as zone_name,
    any_value(borough)      as borough

from {{ source('zonas', 'taxi_zone_geom') }}
group by zone_id