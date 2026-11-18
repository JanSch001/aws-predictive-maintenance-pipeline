-- Staging model for failure events: renames columns and sets data types
select
    machineid                   as machine_id,
    cast(datetime as timestamp) as failed_at,
    failure                        as component,       
    cast(dt as date)            as load_date
from {{ source('raw', 'failures') }}