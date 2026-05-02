# reaktor — architecture

## Tasks

```
+-----------------------------+         +-----------------------------+
|  SAFE  (5 ms, prio 4)       |         |  MAIN  (10 ms, prio 16)     |
|  PRG_Safety                 |         |  PRG_Main                   |
|   - trip latches            |         |   - I/O scaling             |
|   - master ESD              |         |   - sequencer (FB_RecipeExec)|
+-------------+---------------+         |   - cascade temp control    |
              |                         |   - dose pumps              |
              v                         |   - agitator PID            |
        ESD bus + GVL_Tags <----+ -----+  - drive outputs            |
              ^                  |     +-----------------------------+
              |                  |
              |             +----+--------------------------+
              |             |  COMMS  (50 ms, prio 24)      |
              +------------ |  PRG_Comms                    |
                            |   - Modbus/TCP holdings       |
                            |   - recipe staging + commit   |
                            +-------------------------------+
```

## Data flow

1. **Inputs**: raw INT registers (Siemens-style 0..27648) are scaled to
   engineering units (`F_LinearScale`) and units harmonised at the I/O
   boundary (`F_KgPerHourToKgPerSec`). Results are written to
   `GVL_Tags.*_K`, `*_Pa`, `*_kgs`, etc.

2. **Sequencer**: `FB_RecipeExec` walks the active recipe one phase at a
   time. Each phase carries setpoints for temperature, agitator and
   dose, plus a transition rule (timed / pv-cross / operator-ack).

3. **Control loops**:
   - `FB_TempCascade` (master = body, slave = jacket).
   - `FB_DosePump` per feed line, with `FB_Totalizer` for batch-tracking.
   - A standalone `FB_PID` for the agitator speed loop.

4. **Outputs**: PID outputs (0..100 %) are scaled back to the raw register
   range and written to `%QW…`.

## Persistence

Latched alarms and ESD trip state must survive a power cycle. The
relevant variables in `FB_EdgeLatch` and `FB_AlarmMgr` are declared
with the appropriate retentive attribute on their VAR sections.

## Determinism

All timing-sensitive blocks accept `dt_ms` rather than reading the
system tick directly, so the same FB instance can be driven at
different rates (e.g. simulation vs. on-target).
