# reaktor

Library of IEC 61131-3 Structured Text (ST) function blocks, functions and
programs for batch chemical reactor control. Targets CODESYS V3 / TwinCAT 3
runtimes; tested against CODESYS 3.5 SP19 and TwinCAT 3.1.4024.

## Scope

`reaktor` provides reusable POUs for the typical operations of a stirred-tank
batch reactor:

- Charging and dosing (mass flow integration, pump control)
- Temperature control (single-loop and cascade jacket / vessel)
- Agitator and valve sequencing with feedback voting
- Recipe / phase execution (ISA-88-style state machine)
- Alarm management with first-out detection
- Safety interlocks and ESD latching

The library is structured as a CODESYS PLC project under `src/`:

```
src/
  GVL/                Global variable lists (tags, limits)
  DUT/                Data types (structs, enums)
  POU/Functions/      Pure functions (scaling, clamp, CRC, units)
  POU/FunctionBlocks/ Stateful blocks (PID, ramp, totalizer, ...)
  POU/Programs/       Cyclic programs (Main, Safety, Comms)
test/                 Stand-alone test harnesses
docs/                 Architecture notes
```

## Conventions

- Engineering units are SI throughout (kg, s, K, Pa). Where instruments deliver
  other units the conversion is performed at the I/O boundary (see
  `F_KgPerHourToKgPerSec`, `PRG_Comms`).
- Integer ranges: `INT` for register-mapped values, `DINT` for counters,
  `LREAL` for accumulators that integrate over the batch.
- Cycle time is provided to time-dependent blocks via `CycleMs : UDINT`
  (milliseconds since last call).
- Array indices are 1-based, matching the ST default `ARRAY[1..N]` style.

## Build / Deploy

Open `reaktor.plcproj` in CODESYS or TwinCAT, attach to a target runtime, and
download. The `MAIN` task in `PRG_Main` should be assigned a 10 ms cyclic task
with `PRG_Safety` running on a 5 ms higher-priority task.

## License

Proprietary — internal use only.
