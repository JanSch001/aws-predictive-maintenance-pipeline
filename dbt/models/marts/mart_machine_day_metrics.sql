-- Machine-day features: rolling averages for early-warning analysis

-- Machine-day metrics: rolling averages, baseline deviations and early-warning signals

select
    *,

    -- 7-day rolling average of the daily sensor averages
    avg(volt_avg) over (
        partition by machine_id order by measured_day
        rows between 6 preceding and current row) as volt_avg_7d,
    avg(rotate_avg) over (
        partition by machine_id order by measured_day
        rows between 6 preceding and current row) as rotate_avg_7d,
    avg(pressure_avg) over (
        partition by machine_id order by measured_day
        rows between 6 preceding and current row) as pressure_avg_7d,
    avg(vibration_avg) over (
        partition by machine_id order by measured_day
        rows between 6 preceding and current row) as vibration_avg_7d,

    -- z-score vs. the machine's own 30-day baseline (previous days only)
    (volt_avg - avg(volt_avg) over (
        partition by machine_id order by measured_day
        rows between 30 preceding and 1 preceding))
    / nullif(stddev(volt_avg) over (
        partition by machine_id order by measured_day
        rows between 30 preceding and 1 preceding), 0) as volt_z_30d,

    (rotate_avg - avg(rotate_avg) over (
        partition by machine_id order by measured_day
        rows between 30 preceding and 1 preceding))
    / nullif(stddev(rotate_avg) over (
        partition by machine_id order by measured_day
        rows between 30 preceding and 1 preceding), 0) as rotate_z_30d,

    (pressure_avg - avg(pressure_avg) over (
        partition by machine_id order by measured_day
        rows between 30 preceding and 1 preceding))
    / nullif(stddev(pressure_avg) over (
        partition by machine_id order by measured_day
        rows between 30 preceding and 1 preceding), 0) as pressure_z_30d,

    (vibration_avg - avg(vibration_avg) over (
        partition by machine_id order by measured_day
        rows between 30 preceding and 1 preceding))
    / nullif(stddev(vibration_avg) over (
        partition by machine_id order by measured_day
        rows between 30 preceding and 1 preceding), 0) as vibration_z_30d,

    -- errors in the 2 days before the current day
    coalesce(sum(error_count) over (
        partition by machine_id order by measured_day
        rows between 2 preceding and 1 preceding), 0) as errors_prev_2d,

    -- errors in the last 7 days including the current day
    sum(error_count) over (
        partition by machine_id order by measured_day
        rows between 6 preceding and current row) as errors_7d,

    -- days since the last maintenance (null until the first maintenance is seen)
    date_diff('day',
        max(case when maint_count > 0 then measured_day end) over (
            partition by machine_id order by measured_day
            rows between unbounded preceding and current row),
        measured_day) as days_since_maint,

    -- 1 if a failure occurs within the next 2 days (label for the early-warning analysis)
    coalesce(max(has_failure) over (
        partition by machine_id order by measured_day
        rows between 1 following and 2 following), 0) as failure_within_2d

from {{ ref('mart_machine_day') }}