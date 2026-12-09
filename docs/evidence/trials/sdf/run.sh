#!/usr/bin/env bash
# Icarus with SDF (trial #15): ./run.sh [GitHub run id of gds.yaml]
# Part A: the CI netlist of tt_um_example. OpenSTA writes the SDF from the
#         netlist and the SPEF of the tt_submission artifact.
# Part B: the registered adder of the pyuvm trial, mapped by Yosys, for the
#         timing checks (the template design has no flip-flops).
# Icarus needs: a copy of the cell models without "ifnone" edge paths
# (strip_ifnone.awk), -gspecify, -ginterconnect, and -Tmax (OpenSTA writes
# min::max triples without a typical value).
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$HERE"
LIBREF="$PDK_ROOT/ihp-sg13cmos5l/libs.ref"
LIB="$LIBREF/sg13cmos5l_stdcell/lib/sg13cmos5l_stdcell_typ_1p20V_25C.lib"
RUN="${1:-$(gh run list --workflow gds.yaml --status success --limit 1 --json databaseId --jq '.[0].databaseId')}"
rm -rf out && mkdir -p out
gh run download "$RUN" -n tt_submission -D out/ci
SUB=out/ci/tt_submission
awk -f strip_ifnone.awk "$LIBREF/sg13cmos5l_stdcell/verilog/sg13cmos5l_stdcell.v" > out/cells.v
CELLS=("$LIBREF/sg13cmos5l_stdcell/verilog/sg13cmos5l_udp.v" out/cells.v)

# Part A
sta -no_init -exit /dev/stdin > out/sta_a.log <<TCL
read_liberty $LIB
read_verilog $SUB/tt_um_example.v
link_design tt_um_example
read_spef $SUB/tt_um_example.nom.spef
write_sdf -divider . out/tt_um_example.sdf
report_checks -unconstrained -from [get_ports {uio_in[0]}] -to [get_ports {uo_out[7]}] -format end -digits 3
TCL
iverilog -g2012 -gspecify -ginterconnect -Tmax -o out/comb.vvp -s comb_tb comb_tb.v "${CELLS[@]}" \
    $SUB/tt_um_example.v 2> out/iverilog_a.log
echo "A, STA:      $(grep -m1 'uo_out\[7\]' out/sta_a.log)"
echo "A, no SDF:   $(vvp -n out/comb.vvp | grep RESULT)"
vvp -n out/comb.vvp +sdf=out/tt_um_example.sdf > out/comb_sdf.log 2>&1
echo "A, SDF:      $(grep RESULT out/comb_sdf.log)  SDF errors: $(grep -c 'SDF ERROR' out/comb_sdf.log)"

# Part B
yosys -q -p "read_verilog -sv ../pyuvm/adder.sv; synth -top adder -flatten; dfflibmap -liberty $LIB; \
    abc -liberty $LIB; opt_clean; write_verilog -noattr out/adder_gl.v"
sta -no_init -exit /dev/stdin > /dev/null <<TCL
read_liberty $LIB
read_verilog out/adder_gl.v
link_design adder
write_sdf -divider . out/adder.sdf
TCL
iverilog -g2012 -gspecify -ginterconnect -Tmax -o out/seq.vvp -s seq_tb seq_tb.v "${CELLS[@]}" \
    out/adder_gl.v 2> out/iverilog_b.log
echo "B, no SDF:   $(vvp -n out/seq.vvp | grep RESULT)"
vvp -n out/seq.vvp +sdf=out/adder.sdf > out/seq_sdf.log 2>&1
echo "B, SDF:      $(grep RESULT out/seq_sdf.log)"
echo "B, warnings: $(grep -c 'TIMINGCHECK not supported' out/seq_sdf.log) TIMINGCHECK not supported," \
     "$(grep -c 'SDF ERROR' out/seq_sdf.log) SDF errors"
