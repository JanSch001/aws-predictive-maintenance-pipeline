-- Staging model for hourly telemetry: renames columns and sets data types
select
    machineid                   as machine_id,
    cast(datetime as timestamp) as measured_at,
    volt,
    rotate,
    pressure,
    vibration,
    cast(dt as date)            as load_date
from {{ source('raw', 'telemetry') }}