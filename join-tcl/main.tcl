# Join: hostile CSV records (332k) joined to regions (200k). Stock Tcl, builtins only.
# Assumed: regions.csv "region_id,name,..." ; records.csv "id,region_id,..."
# Output: original record row + "," + region name (appending a field to the
# original CSV text is valid even when fields are quoted/multiline, so we
# never re-parse or re-escape whole rows -- only the first two fields).
proc first_two {s} {
    # returns {field1 field2} handling quoted fields
    set out {}; set i 0; set n [string length $s]
    for {set f 0} {$f < 2} {incr f} {
        if {[string index $s $i] eq "\""} {
            set cur ""; incr i
            while {$i < $n} {
                set ch [string index $s $i]
                if {$ch eq "\""} {
                    if {[string index $s [expr {$i+1}]] eq "\""} { append cur "\""; incr i 2 } \
                    else { incr i; break }
                } else { append cur $ch; incr i }
            }
            lappend out $cur
            # skip to comma
            set c [string first , $s $i]
            if {$c < 0} { lappend out ""; return $out }
            set i [expr {$c + 1}]
        } else {
            set c [string first , $s $i]
            if {$c < 0} { lappend out [string range $s $i end]; lappend out ""; return $out }
            lappend out [string range $s $i [expr {$c - 1}]]
            set i [expr {$c + 1}]
        }
    }
    return $out
}
proc esc {s} {
    if {[string first , $s] >= 0 || [string first "\"" $s] >= 0 || [string first "\n" $s] >= 0} {
        return "\"[string map {\" \"\"} $s]\""
    }
    return $s
}
proc next_row {chan bufvar} {
    upvar $bufvar buf
    while {[gets $chan line] >= 0} {
        if {$buf eq ""} {
            if {[string first "\"" $line] < 0} { return $line }
            set buf $line
        } else { append buf "\n" $line }
        if {[expr {[llength [split $buf "\""]] % 2}] == 1} {
            set row $buf; set buf ""; return $row
        }
    }
    if {$buf ne ""} { set row $buf; set buf ""; return $row }
    return "\x00EOF"
}

lassign $argv recf regf
set regions [dict create]
set fh [open $regf r]; fconfigure $fh -encoding utf-8 -translation binary -buffersize 1048576
set buf ""; set first 1
while {[set row [next_row $fh buf]] ne "\x00EOF"} {
    if {[string index $row end] eq "\r"} { set row [string range $row 0 end-1] }
    if {$first} { set first 0; if {[string match "\ufeff*" $row]} { set row [string range $row 1 end] } }
    if {[string first "\"" $row] < 0} {
        set c1 [string first , $row]
        if {$c1 < 0} continue
        set c2 [string first , $row [expr {$c1 + 1}]]
        set name [expr {$c2 < 0 ? [string range $row [expr {$c1+1}] end]
                                 : [string range $row [expr {$c1+1}] [expr {$c2-1}]]}]
        dict set regions [string range $row 0 [expr {$c1-1}]] $name
    } else {
        lassign [first_two $row] rid name
        dict set regions $rid [esc $name]
    }
}
close $fh

set fh [open $recf r]; fconfigure $fh -encoding utf-8 -translation binary -buffersize 1048576
fconfigure stdout -encoding utf-8 -buffering full -buffersize 1048576
set buf ""; set first 1; set outbuf {}
while {[set row [next_row $fh buf]] ne "\x00EOF"} {
    if {[string index $row end] eq "\r"} { set row [string range $row 0 end-1] }
    if {$first} { set first 0; if {[string match "\ufeff*" $row]} { set row [string range $row 1 end] } }
    if {[string first "\"" $row] < 0} {
        set c1 [string first , $row]
        set c2 [string first , $row [expr {$c1 + 1}]]
        set rid [string range $row [expr {$c1+1}] [expr {$c2 < 0 ? "end" : $c2 - 1}]]
    } else {
        set rid [lindex [first_two $row] 1]
    }
    set name [expr {[dict exists $regions $rid] ? [dict get $regions $rid] : ""}]
    lappend outbuf "$row,$name"
    if {[llength $outbuf] >= 8192} { puts [join $outbuf "\n"]; set outbuf {} }
}
if {[llength $outbuf]} { puts [join $outbuf "\n"] }
close $fh
