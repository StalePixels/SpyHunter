# Test

`play.scn` starts the program from NextZXOS, and `play.lua` plays a novice game. Each key waits for the place in the program that reads it. For each second of play, `play.lua` writes PC, the passes of the main loop and the game's state from 0x5B00 to the file in `SPY_OUT`. It takes a snapshot at each time in `SPY_SNAPS`, in seconds of play. There are about 20 passes in a second.

It needs a scenario runner for MAME's `tbblue` in `HARNESS`, the project's folder in `SPY_PROJECT`, and `debug` or `release` in `SPY_BUILD`:

    SPY_BUILD=release SPY_SNAPS="8 14" SPY_OUT=out.txt PINESY_HARNESS_PROBE=$SPY_PROJECT/test/play.lua $HARNESS/run.py $SPY_PROJECT/test/play.scn
