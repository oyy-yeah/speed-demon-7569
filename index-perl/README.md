# index-perl — Perl (stock, no XS)

`main.pl docs.tsv queries.tsv` — Boolean (AND/OR/NOT/parens) + exact phrase.
Assumed: docs `id<TAB>text`, queries `qid<TAB>query`.
Tricks: sets are bitstrings (AND/OR/NOT = C-level string ops), term bitsets
cached, positions packed with `pack 'V2'` for phrase checks by surviving
start positions. Full-size synthetic: 3.1s (25k docs, 5k queries).
