with dates as (
    select generate_series(
        date '2023-01-01',
        date '2030-12-31',
        interval '1 day'
    )::date as full_date
),

calendar as (
    select
        to_char(full_date, 'yyyymmdd')::int      as sk_date,
        full_date,
        extract(year from full_date)::int        as year,
        extract(quarter from full_date)::int     as quarter,
        extract(month from full_date)::int       as month_number,
        to_char(full_date, 'mm')                 as month_padded,
        to_char(full_date, 'FMMonth')            as month_name,
        to_char(full_date, 'yyyy-mm')            as year_month,
        extract(day from full_date)::int         as day,
        extract(isodow from full_date)::int      as weekday_number,
        to_char(full_date, 'FMDay')              as weekday_name,
        extract(isodow from full_date) in (6, 7) as is_weekend
    from dates
),

unknown_member as (
    select
        -1             as sk_date,
        null::date     as full_date,
        null::int      as year,
        null::int      as quarter,
        null::int      as month_number,
        null::text     as month_padded,
        'Unknown'      as month_name,
        'Unknown'      as year_month,
        null::int      as day,
        null::int      as weekday_number,
        'Unknown'      as weekday_name,
        null::boolean  as is_weekend
)

select * from calendar
union all
select * from unknown_member