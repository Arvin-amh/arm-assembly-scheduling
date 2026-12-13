# ARM Assembly Task Scheduling

An ARM Cortex-A9 assembly implementation that stores task schedules in memory. It applies multiple scheduling policies to two task sets and records the results in designated output regions for inspection.

## What it does

- Computes FCFS, SJF, EDF, round-robin, and priority schedules entirely in ARMv7 assembly.
- Loads task definitions from memory and writes each policy’s result into a distinct output region.
- Includes two task sets and a report that shows how to verify their simulated memory output.

## Repository contents

- `code.s` — ARM assembly entry point, task data, scheduler routines, and output buffers.
- `Report & Screenshots.pdf` — Examples showing memory layout and scheduler results for the test sets.

## Run or reproduce

Use an ARM Cortex-A9 environment with GNU assembler syntax, such as the ARMv7 DE1-SoC simulator in CPUlator. Open `code.s`, assemble it, and compare the memory output with the addresses in the report.

## Notes

The report documents simulation and memory inspection. The video presentation was a separate recording.
