#!/usr/bin/env bash
# TSE Judges on Loom pin traces (trial #12): ./judges.sh
# 1. fetch.sh gets Loom bd6dc4d and TSE 97104e6 into out/.
# 2. Three Loom firmware tests run in Icarus with WAVES=1 (../../loom_rtl.py).
# 3. fst2vcd changes each tb.fst to a VCD, because the Judges read VCD only.
# 4. The TSE Judges, without changes, check judges/manifest.txt (all must pass)
#    and judges/reset.txt (it must fail: Loom pins are 0 after reset).
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$HERE"
./fetch.sh
trace() {  # trace <name> <Loom module> <test>
    rm -rf "out/build_$1"
    WAVES=1 LOOM_FW_ONLY="$2" COCOTB_TEST_FILTER="$3" \
        python ../../loom_rtl.py out/loom "out/build_$1" test_fw > "out/$1.log" 2>&1
    grep -q 'FAIL=0' "out/$1.log" || { echo "Loom test $3 failed, see out/$1.log"; exit 1; }
    fst2vcd -f "out/build_$1/tb.fst" -o "out/$1.vcd" > /dev/null
}
trace uart_tx   test_fw_uart test_uart_tx_sends_a_host_pushed_string
trace spi_jedec test_fw_spi  test_reads_the_jedec_id_in_mode_0
trace i2c_rw    test_fw_i2c  test_write_then_random_read_back
cd out/tse
python -m verif.judges.run_judges "$HERE/judges/manifest.txt" --verbose
if python -m verif.judges.run_judges "$HERE/judges/reset.txt" > /dev/null; then
    echo "reset.txt passed, but Loom OUT0 must be 0 after reset"; exit 1
fi
echo "reset.txt fails as expected (OUT0 is 0 after reset)"
