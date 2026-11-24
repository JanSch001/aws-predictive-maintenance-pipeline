-- Machine scorecard: latest state per machine with baseline deviations and failure history

with latest_day as (
    select max(measured_day) as as_of_day
    from {{ ref('mart_machine_day_metrics') }}
),

history as (
    select
        machine_id,
        sum(failure_count) as failures_total,
        max(case when failure_count > 0 then measured_day end) as last_failure_day
    from {{ ref('mart_machine_day_metrics') }}
    group by machine_id
)

select
    m.machine_id,
    m.model,
    m.age,
    m.measured_day as as_of_day,

    -- latest daily sensor averages
    m.volt_avg,
    m.rotate_avg,
    m.pressure_avg,
    m.vibration_avg,

    -- deviation from the machine's own 30-day baseline
    m.volt_z_30d,
    m.rotate_z_30d,
    m.pressure_z_30d,
    m.vibration_z_30d,
    greatest(
        coalesce(abs(m.volt_z_30d), 0),
        coalesce(abs(m.rotate_z_30d), 0),
        coalesce(abs(m.pressure_z_30d), 0),
        coalesce(abs(m.vibration_z_30d), 0)
    ) as max_abs_z,

    -- recent events and history
    m.errors_7d,
    m.days_since_maint,
    h.failures_total,
    h.last_failure_day

from {{ ref('mart_machine_day_metrics') }} as m
inner join latest_day as l
    on m.measured_day = l.as_of_day
left join history as h
    on m.machine_id = h.machine_id