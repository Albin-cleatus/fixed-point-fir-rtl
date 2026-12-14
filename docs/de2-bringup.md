# Original Altera DE2 hardware trial

## Gate 0 — identify board before connecting/programming
Target: original Terasic/Altera DE2 with Cyclone II EP2C35F672C6, 50 MHz clock. DE2-70 and DE2-115 are different; stop if the part marking or JTAG ID differs. Cross-check the board's official pin assignment file and schematic with de2.qsf before enabling outputs. Obtain the lab-approved power supply, USB-Blaster programming cable, and lab permission. No external circuitry required.

Original DE2 needs Quartus II Web Edition 13.0sp1 plus Cyclone device support; current Quartus Prime does not support Cyclone II. Use the college's working legacy workstation if the installer fails on modern Ubuntu. Linux and Windows installers are linked in sources.md. Never download untrusted patched drivers.

## Gate 1 — simulation and compilation
From repo root:
    python3 scripts/generate_bist.py --check
    python3 scripts/generate_extended.py --check
    make -f Makefile.de2 check
    bash scripts/build_de2.sh EP2C35F672C6

Check fitter device, all assigned pins, unused pins tri-stated, no unexplained warnings, 20 ns clock, nonnegative setup/hold slack at applicable corners, unconstrained paths (only explicitly documented exceptions). Save .fit.rpt, .sta.rpt and compile.log. The script stages project under build/de2. It does not program automatically. If legacy Quartus fails on source syntax or ROM inference, fix and re-run; no SOF is supplied or represented as tested.

## Gate 2 — program and run
Use onboard USB-Blaster JTAG, power the board with lab supply, set configuration switch to RUN per manual. Open Quartus Programmer, Hardware Setup, select USB-Blaster, Auto Detect and verify EP2C35 device. Add output_files/de2.sof, select Program/Configure, Start. Use volatile JTAG programming, not flash. Press and release KEY0 to initialize/re-run. Do not connect external GPIO. The extended trial uses a synchronous ROM and checks one transaction at a time; completion is rapid, not a throughput benchmark.

- LEDG0: sticky PASS; LEDG1: running.
- LEDR8: full 4,096 correct retirements; LEDR[7:0]: modulo-256 progress. A pass requires LEDG0 and LEDR8 on, lower 8 off, and no failure/timeout.
- LEDR9: FAIL; LEDR10: timeout. Both must be off on pass.
- Press KEY0 again and repeat 10 times, then power-cycle and reprogram once.
- If failure: capture LEDs and reports, do not claim a passing board trial. A green LED alone is not sufficient: record count and failure flags.

## Gate 3 — evidence
Complete evidence/hardware-trial.md using actual board ID, date, commit, Quartus version, board photo with marking, video of reset and LEDs, fitter and TimeQuest reports, and SHA256 of SOF. Do not upload college asset tags or people without permission. Hardware trial is pending until performed. Obtain faculty sign-off if available. No Fmax claim from a 50 MHz PASS LED; report actual timing analysis separately.
