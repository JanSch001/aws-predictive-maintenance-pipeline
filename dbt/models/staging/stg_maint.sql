-- Staging model for maintanence events: renames columns and sets data types
select
    machineid                   as machine_id,
    cast(datetime as timestamp) as maintained_at,
    comp                        as component,       
    cast(dt as date)            as load_date
from {{ source('raw', 'maint') }}
