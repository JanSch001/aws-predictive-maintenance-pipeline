-- Daily sensor aggregates (avg, max) per machine
select
    machine_id,
    cast(measured_at as date)   as measured_day,
    avg(volt)                   as volt_avg,
    max(volt)                   as volt_max,
    avg(rotate)                 as rotate_avg,
    max(rotate)                 as rotate_max,
    avg(vibration)              as vibration_avg,
    max(vibration)              as vibration_max,
    avg(pressure)               as pressure_avg,
    max(pressure)               as pressure_max
from {{ ref('stg_telemetry') }}

group by machine_id, cast(measured_at as date)