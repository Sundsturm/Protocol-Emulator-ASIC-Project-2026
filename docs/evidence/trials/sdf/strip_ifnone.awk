# Copy a cell model without the "ifnone" edge-sensitive paths that Icarus cannot
# compile with -gspecify ("sorry: ifnone with an edge-sensitive path is not supported").
#   awk -f strip_ifnone.awk sg13cmos5l_stdcell.v > out/cells.v
/^[ \t]*ifnone[ \t]*$/ { held = $0; next }
held != "" {
    if ($0 ~ /(posedge|negedge)/) { removed++; held = ""; next }
    print held; held = ""
}
{ print }
END { print "// strip_ifnone.awk removed " removed " paths" > "/dev/stderr" }
