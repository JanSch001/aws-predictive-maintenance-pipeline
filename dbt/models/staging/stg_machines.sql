-- Staging model for all machines: renames columns and sets data types
select
    cast(machineid as integer)  as machine_id,
    model,
    cast(age as integer) as age
from {{ source('raw', 'machines') }}