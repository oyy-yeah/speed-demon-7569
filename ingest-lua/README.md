# ingest-lua — Lua (PUC 5.4, no JIT)

`main.lua [logfile]` — per endpoint+hour: count, p50/p95/p99 latency, 5xx rate.
Assumed line: `2027-01-29T15:04:05Z GET /api/x 200 123` (adapt 2027-01-27).
Tricks: plain `string.find` field splitting (no patterns), nested bucket
tables (no key concat), latency arrays sorted once at the end.
Full-size synthetic: 0.49s (310k lines).
