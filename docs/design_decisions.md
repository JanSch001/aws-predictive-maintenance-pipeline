# Design decisions

## Daily load (Lambda `pdm-ingest-day`)

**Running a day twice is safe.**
The Lambda saves each daily file under a fixed name, for example
`raw/telemetry/dt=2015-12-01/telemetry.csv`.
If the same day runs again, the file is replaced. Nothing is added twice.

I tested this: I set the date back by one day and ran the Lambda again.
The telemetry file had 2401 lines before and after.

**Known limit.**
If two runs start at the same moment, both can read the same date
and load the same day. The data stays correct, because the same file is replaced.
But the date counter could move one day too far.
This does not happen here, because only one run starts per day.