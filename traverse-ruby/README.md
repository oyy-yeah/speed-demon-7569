# traverse-ruby — Ruby (CRuby, YJIT off)

`main.rb graph.txt queries.txt` — 200 shortest paths, `s t dist` out.
Assumed: edges `u v w` undirected (build reverse adj if directed).
Tricks: bidirectional Dijkstra per query (23x vs one-way on synthetic),
sparse ids remapped dense, flat adjacency arrays, parallel-array binary
heap, dist arrays reset via touched lists. Full-size synthetic: 3.6s
(174k nodes, 500k edges, 200 queries).
