Create view vw_exception_resolve_outstanding as 
with ExceptionsCalc as (
select
    fieldname,
    case when exceptionstatus = 'resolved' then 1 else 0 end as ResolvedExceptions,
    case when exceptionstatus = 'outstanding' then 1 else 0 end as OutstandingExceptions
from data_quality_exceptions)

select
	fieldname,
    sum(ResolvedExceptions) as TotalResolvedExceptions,
    sum(OutstandingExceptions) as TotalOutstandingExceptions
From ExceptionsCalc
Group by fieldname
