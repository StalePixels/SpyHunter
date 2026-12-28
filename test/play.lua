-- Plays a novice game: each key waits for the place in the program that reads it.
-- Writes the state to SPY_OUT, and snapshots at SPY_SNAPS seconds after the start of play.
local pinesy = ...
local machine = manager.machine
local cpu = machine.devices[":maincpu"]
local out = io.open(os.getenv("SPY_OUT"), "w")
local GAME = 0x40000 + 10 * 0x2000 + 0x1b00
local snaps = {}
for s in (os.getenv("SPY_SNAPS") or ""):gmatch("[%d.]+") do snaps[#snaps + 1] = tonumber(s) end
-- a range of PC, then the keys
local steps = { {0x0030, 0x0090, "x"}, {0xdeea, 0xdf0a, "0"}, {0xdf96, 0xdfb8, "opqam"},
                {0xe030, 0xe04a, "1"}, {0xccc8, 0xccf4, "n"}, }
local step, seen, wait, start, last, prev, passes = 1, 0, 0, nil, 0, nil, 0
local function now() return machine.time:as_double() end
spy_note = emu.add_machine_frame_notifier(function()
  local t, pc, sp = now(), cpu.state["PC"].value, cpu.state["SP"].value
  if step <= #steps then
    local s = steps[step]
    local at = (pc >= s[1] and pc <= s[2]) or (step == 5 and pc >= 0xab8f and pc <= 0xaba9)
    local host = pinesy.ram_read(0x40000 + 37 * 0x2000, 1)
    if t > 6 and at and not pinesy.typing() and (step > 1 or sp > 0x1ff0 and sp <= 0x2000) then seen = seen + 1 else seen = 0 end
    if seen > 12 then
      out:write(string.format("%.2f key %s at %04x\n", t, s[3], pc)); out:flush()
      pinesy.type(s[3]); step = step + 1; seen = 0
      if step > #steps then start = t end
    end
    return
  end
  local c = pinesy.ram_read(GAME + 14, 1):byte()
  if prev and (c - prev) % 256 < 10 then passes = passes + (c - prev) % 256 end
  prev = c
  if #snaps > 0 and t - start >= snaps[1] then
    machine.video:snapshot(); table.remove(snaps, 1)
  end
  if t - last >= 1 then
    last = t
    local s, h = pinesy.ram_read(GAME, 48), {}
    for i = 1, #s do h[i] = string.format("%02x", s:byte(i)) end
    out:write(string.format("%.2f pc=%04x passes=%d %s\n", t - start, pc, passes, table.concat(h))); out:flush()
  end
  if not held and t - start > 5 then held = true; pinesy.type(("q"):rep(30)) end
end)
