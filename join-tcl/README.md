# join-tcl — Tcl (builtins only)

`main.tcl records.csv regions.csv` — appends region name to each record.
Assumed: regions `region_id,name`, records `id,region_id,...`.
Tricks: appending a field to the original CSV text is valid even for
quoted/multiline rows, so only the first two fields are ever parsed;
quote-free rows use `string first` comma scans. BOM/CRLF handled.
Full-size synthetic: 3.8s (332k records, 200k regions, 60% hostile rows).
