-- Ingest: 310k log lines -> per endpoint+hour count, p50/p95/p99, 5xx rate
-- Assumed line: 2027-01-29T15:04:05Z GET /api/x 200 123   (latency ms, last field)
-- Adapt field positions when spec drops 2027-01-27. PUC Lua 5.4, no JIT.
local find, sub, tonumber, sort, concat = string.find, string.sub, tonumber, table.sort, table.concat
local buckets, order = {}, {}
local f = arg[1] and io.open(arg[1]) or io.stdin
for line in f:lines() do
  -- split first 5 space-separated fields without pattern matching
  local a = find(line, " ", 1, true); if not a then goto next end
  local b = find(line, " ", a + 1, true); if not b then goto next end
  local c = find(line, " ", b + 1, true); if not c then goto next end
  local d = find(line, " ", c + 1, true); if not d then goto next end
  local ep = sub(line, b + 1, c - 1)
  local q = find(ep, "?", 1, true); if q then ep = sub(ep, 1, q - 1) end
  local hour = sub(line, 12, 13) -- HH in ISO timestamp; fallback below
  if not tonumber(hour) then hour = line:match(":(%d%d):") or "00" end
  local status = tonumber(sub(line, c + 1, d - 1)) or 0
  local lat = tonumber(sub(line, d + 1)) or 0
  local byhour = buckets[ep]
  if not byhour then byhour = {}; buckets[ep] = byhour end
  local bk = byhour[hour]
  if not bk then bk = {0, 0, {}}; byhour[hour] = bk; order[#order + 1] = {ep, hour, bk} end
  bk[1] = bk[1] + 1
  if status >= 500 then bk[2] = bk[2] + 1 end
  local arr = bk[3]; arr[#arr + 1] = lat
  ::next::
end
sort(order, function(x, y) if x[1] ~= y[1] then return x[1] < y[1] end return x[2] < y[2] end)
local out = {}
for i = 1, #order do
  local ep, hour, bk = order[i][1], order[i][2], order[i][3]
  local arr, n = bk[3], bk[1]; sort(arr)
  local function pct(p) local k = math.ceil(p / 100 * n); if k < 1 then k = 1 end return arr[k] end
  out[#out + 1] = ep .. " " .. hour .. " " .. n .. " " .. pct(50) .. " " .. pct(95) .. " " .. pct(99)
    .. " " .. string.format("%.4f", bk[2] / n)
end
io.write(concat(out, "\n"), "\n")
