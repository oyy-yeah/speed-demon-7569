# Traverse: 174k nodes, 500k edges, 200 shortest-path queries.
# CRuby, YJIT off. Assumed: graph file "u v w" per line (undirected),
# queries file "s t". Bidirectional Dijkstra per query: on small-world
# graphs this settles a fraction of the nodes a one-way search does.
graph_f, query_f = ARGV
us = []; vs = []; ws = []
File.foreach(graph_f) do |line|
  a = line.split
  next if a.size < 3
  us << a[0].to_i; vs << a[1].to_i; ws << a[2].to_i
end
idmap = {}
remap = lambda do |x|
  v = idmap[x]
  v.nil? ? (idmap[x] = idmap.size) : v
end
m = us.size
eu = Array.new(m); ev = Array.new(m)
m.times { |i| eu[i] = remap.call(us[i]); ev[i] = remap.call(vs[i]) }
n = idmap.size
adj = Array.new(n) { [] }
m.times do |i|
  adj[eu[i]] << ev[i] << ws[i]
  adj[ev[i]] << eu[i] << ws[i]  # undirected; if directed, build reverse adj for backward search
end
us = vs = eu = ev = nil
INF = 1 << 62

# one bidirectional search; dist arrays reused via touched-list reset
dist_f = Array.new(n, INF); dist_b = Array.new(n, INF)
def bidir(src, dst, adj, dist_f, dist_b)
  return 0 if src == dst
  touched_f = [src]; touched_b = [dst]
  dist_f[src] = 0; dist_b[dst] = 0
  hf_d = [0]; hf_v = [src]; hb_d = [0]; hb_v = [dst]
  mu = INF
  loop do
    break if hf_d.empty? || hb_d.empty?
    break if hf_d[0] + hb_d[0] >= mu
    # expand the side with the smaller frontier minimum
    if hf_d[0] <= hb_d[0]
      hd, hv, dist, other, touched = hf_d, hf_v, dist_f, dist_b, touched_f
    else
      hd, hv, dist, other, touched = hb_d, hb_v, dist_b, dist_f, touched_b
    end
    d = hd[0]; v = hv[0]
    ld = hd.pop; lv = hv.pop
    unless hd.empty?
      hd[0] = ld; hv[0] = lv
      i = 0; sz = hd.size
      loop do
        l = i * 2 + 1; r = l + 1; s = i
        s = l if l < sz && hd[l] < hd[s]
        s = r if r < sz && hd[r] < hd[s]
        break if s == i
        hd[i], hd[s] = hd[s], hd[i]; hv[i], hv[s] = hv[s], hv[i]; i = s
      end
    end
    next if d != dist[v]
    if other[v] < INF
      cand = d + other[v]
      mu = cand if cand < mu
    end
    nbrs = adj[v]; j = 0; lim = nbrs.size
    while j < lim
      to = nbrs[j]; nd = d + nbrs[j + 1]; j += 2
      if nd < dist[to]
        touched << to if dist[to] == INF
        dist[to] = nd
        if other[to] < INF
          cand = nd + other[to]
          mu = cand if cand < mu
        end
        hd << nd; hv << to
        i = hd.size - 1
        while i > 0
          p = (i - 1) >> 1
          break if hd[p] <= hd[i]
          hd[p], hd[i] = hd[i], hd[p]; hv[p], hv[i] = hv[i], hv[p]; i = p
        end
      end
    end
  end
  touched_f.each { |v| dist_f[v] = INF }
  touched_b.each { |v| dist_b[v] = INF }
  mu == INF ? -1 : mu
end

out = String.new
File.foreach(query_f) do |line|
  a = line.split
  next if a.size < 2
  s = a[0].to_i; t = a[1].to_i
  si = idmap[s]; ti = idmap[t]
  ans = (si && ti) ? bidir(si, ti, adj, dist_f, dist_b) : -1
  out << "#{s} #{t} #{ans}\n"
end
print out
