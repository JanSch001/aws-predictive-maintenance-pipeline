-- Staging model for error events: renames columns and sets data types
select
    machineid                   as machine_id,
    cast(datetime as timestamp) as occurred_at,
    errorid                     as error_id,
    cast(dt as date)            as load_date
from {{ source('raw', 'errors') }}
