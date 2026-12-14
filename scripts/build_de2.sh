#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ "${1:-}" != "EP2C35F672C6" ]]; then
  echo 'Confirm physical board marking. Usage: bash scripts/build_de2.sh EP2C35F672C6' >&2
  exit 2
fi
command -v quartus_sh >/dev/null || { echo 'Add Quartus II 13.0sp1 bin directory to PATH'; exit 2; }
version="$(quartus_sh --version)"
echo "$version"
grep -q '13.0.1' <<<"$version" || { echo 'Original Cyclone II DE2 requires Quartus II 13.0sp1 (13.0.1)'; exit 2; }
python3 scripts/generate_bist.py --check
python3 scripts/generate_extended.py --check
mkdir -p build/de2
# Stage a self-contained project with identical relative source paths.
cp -r rtl fpga build/de2/
cp fpga/de2/de2.qpf fpga/de2/de2.qsf build/de2/
(cd build/de2 && quartus_sh --flow compile de2 2>&1 | tee compile.log)
echo 'Inspect build/de2/output_files/de2.fit.rpt and de2.sta.rpt before programming.'
echo 'No automatic programming. Verify pin map, device and timing, then use Quartus Programmer JTAG .sof.'
