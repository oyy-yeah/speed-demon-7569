#!/usr/bin/env perl
# Index: 25k docs, 5k Boolean + exact-phrase queries. Stock perl, no XS.
# Assumed input: docs file "id\ttext", queries file "qid\tquery"
# Query grammar: OR < AND (explicit or implicit) < NOT < term | "phrase"
# Sets are bitstrings: AND/OR/NOT are C-level string ops, not hash walks.
use strict; use warnings;
my ($docf, $qf) = @ARGV;
open my $df, '<', $docf or die $!;
my (%pos, %bits, $maxid);
$maxid = 0;
while (<$df>) {
  chomp; my ($id, $text) = split /\t/, $_, 2; $text //= '';
  $maxid = $id if $id > $maxid;
  my $p = 0;
  while ($text =~ /([a-z0-9]+)/gi) {
    $pos{lc $1} .= pack 'V2', $id, $p++;
  }
}
close $df;
my $NB = int($maxid / 8) + 1;
my $ZERO = "\0" x $NB;
sub termbits {
  my $t = shift;
  return $bits{$t} if exists $bits{$t};
  my $b = $ZERO;
  if ($pos{$t}) {
    my @p = unpack 'V*', $pos{$t};
    for (my $i = 0; $i < @p; $i += 2) { vec($b, $p[$i], 1) = 1 }
  }
  $bits{$t} = $b;
}
sub phrasebits {
  my @w = @_;
  return termbits($w[0]) if @w == 1;
  return $ZERO unless $pos{$w[0]};
  my %cand;  # docid -> set of start positions still alive
  my @p0 = unpack 'V*', $pos{$w[0]};
  for (my $i = 0; $i < @p0; $i += 2) { $cand{$p0[$i]}{$p0[$i+1]} = 1 }
  for my $k (1 .. $#w) {
    return $ZERO unless $pos{$w[$k]};
    my %next; my @pk = unpack 'V*', $pos{$w[$k]};
    for (my $i = 0; $i < @pk; $i += 2) {
      my ($d, $p) = @pk[$i, $i+1];
      $next{$d}{$p - $k} = 1 if $cand{$d} && $cand{$d}{$p - $k};
    }
    %cand = %next; return $ZERO unless %cand;
  }
  my $b = $ZERO;
  vec($b, $_, 1) = 1 for keys %cand;
  $b;
}
my @tok; my $ti;
sub parse_or { my $l = parse_and();
  while ($ti <= $#tok && $tok[$ti] eq 'OR') { $ti++; $l |= parse_and() } $l }
sub parse_and { my $l = parse_not();
  $l = $ZERO if ref $l;  # leading NOT alone: no universe known
  while ($ti <= $#tok && $tok[$ti] ne 'OR' && $tok[$ti] ne ')') {
    $ti++ if $tok[$ti] eq 'AND';
    my $r = parse_not();
    $l &= ref $r ? ~$r->[1] : $r;
  }
  $l }
sub parse_not {
  if ($tok[$ti] eq 'NOT') { $ti++; return ['NOT', parse_not()] }
  parse_atom() }
sub parse_atom {
  my $t = $tok[$ti++];
  if ($t eq '(') { my $r = parse_or(); $ti++; return $r }  # skip ')'
  if ($t =~ /^"(.*)"$/) { return phrasebits($1 =~ /([a-z0-9]+)/gi) }
  termbits(lc $t) }
open my $qh, '<', $qf or die $!;
my $out = '';
while (<$qh>) {
  chomp; my ($qid, $q) = split /\t/, $_, 2; $q //= '';
  @tok = $q =~ /"[^"]*"|\(|\)|[^\s()]+/g; $ti = 0;
  my $res = @tok ? parse_or() : $ZERO;
  my $bits = unpack 'b*', $res;
  my @ids;
  while ($bits =~ /1/g) { push @ids, pos($bits) - 1 }
  $out .= "$qid " . scalar(@ids) . (@ids ? " @ids" : "") . "\n";
}
print $out;
