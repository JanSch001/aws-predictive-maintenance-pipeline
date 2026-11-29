-- Daily z-score signal per machine, bucketed for the early-warning page

with base as (

    select
        machine_id,
        measured_day,
        failure_within_2d,
        volt_z_30d,
        rotate_z_30d,
        pressure_z_30d,
        vibration_z_30d,
        -- days available for the 30-day baseline
        count(*) over (
            partition by machine_id
            order by measured_day
            rows between 30 preceding and 1 preceding
        ) as baseline_days
    from {{ ref('mart_machine_day_metrics') }}

),

signal as (

    select
        machine_id,
        measured_day,
        failure_within_2d,
        -- largest absolute z-score of the four sensors; nulls count as 0
        greatest(
            coalesce(abs(volt_z_30d), 0),
            coalesce(abs(rotate_z_30d), 0),
            coalesce(abs(pressure_z_30d), 0),
            coalesce(abs(vibration_z_30d), 0)
        ) as max_abs_z_30d
    from base
    -- keep only days with a full 30-day baseline
    where baseline_days = 30

)

select
    machine_id,
    measured_day,
    failure_within_2d,
    max_abs_z_30d,
    case
        when max_abs_z_30d >= 3 then '3+'
        when max_abs_z_30d >= 2 then '2-3'
        when max_abs_z_30d >= 1 then '1-2'
        else '0-1'
    end as z_bucket
from signal