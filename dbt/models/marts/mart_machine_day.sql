-- Daily machine mart: sensor aggregates, machine info and error count


with errors_daily as (
    select
        machine_id,
        cast(occurred_at as date) as error_day,
        count(*) as error_count
    from {{ ref('stg_errors') }}
    group by machine_id, cast(occurred_at as date)
),

maint_daily as (
    select 
        machine_id,
        cast(maintained_at as date) as maint_day,
        count(*) as maint_count
    from {{ ref('stg_maint') }}
    group by machine_id, cast(maintained_at as date)
),

failures_daily as (
        select
        machine_id,
        cast(failed_at as date) as fail_day,
        count(*) as failure_count
    from {{ ref('stg_failures') }}
    group by machine_id, cast(failed_at as date)
)



select
    t.*,
    m.model,
    m.age,
    coalesce(e.error_count, 0) as error_count,
    coalesce(ma.maint_count, 0) as maint_count,
    coalesce(fa.failure_count, 0) as failure_count,
    case when fa.failure_count > 0 then 1 else 0 end as has_failure

from {{ ref('mart_telemetry_daily') }} as t
left join {{ ref('stg_machines') }} as m
    on t.machine_id = m.machine_id


left join errors_daily as e
on t.machine_id = e.machine_id
and t.measured_day = e.error_day

left join maint_daily as ma
on t.machine_id = ma.machine_id
and t.measured_day = ma.maint_day

left join failures_daily as fa
on t.machine_id = fa.machine_id
and t.measured_day = fa.fail_day