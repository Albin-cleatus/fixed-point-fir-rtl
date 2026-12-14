"""Compare generic netlists produced under identical Yosys settings."""
import collections,json
from pathlib import Path
counts={}
for variant in ("direct","shiftadd"):
    design=json.loads(Path(f"build/{variant}.json").read_text())
    cells=design["modules"]["fir4"]["cells"]
    counts[variant]=dict(sorted(collections.Counter(c["type"] for c in cells.values()).items()))
a,b=(sum(counts[v].values()) for v in ("direct","shiftadd"))
assert a and b
report={"tool_version":Path("build/yosys-version.txt").read_text().strip(),
        "metric":"generic mapped cell count; not physical area, timing, or power",
        "direct":a,"shiftadd":b,"delta_cells":b-a,
        "reduction_percent":100*(a-b)/a,"cell_types":counts}
Path("build/comparison.json").write_text(json.dumps(report,indent=2)+"\n")
print(json.dumps(report,indent=2))
