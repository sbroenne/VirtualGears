---
title: Starting, stopping and restoring normal trainer resistance
description: Learn what Start Shifting and Stop Shifting do, why the physical chain position matters and how Virtual Gears restores the trainer's normal wheel size.
---
# Safety

Both shifting modes [change the KICKR's wheel size setting](how-it-works.md#how-does-virtual-shifting-work) to make pedalling easier or harder.

Tap **Stop Shifting** before moving the chain to another sprocket or changing
shifting modes. When the trainer confirms the reset, normal resistance returns
and your riding app stays connected. Tap **Start Shifting** when you're ready
to use virtual gears again.

If a connection drops while shifting, Virtual Gears reconnects to the trainer
and restores your gear. If it can't, reconnect the **same trainer** so
Virtual Gears can restore its normal wheel size before you start shifting
again. If you set a custom size in the Wahoo app,
[enter it in Virtual Gears](#if-you-set-a-custom-wheel-circumference)
before riding.

## Which wheel sizes work

Virtual Gears accepts a normal wheel circumference from **1800 mm to 2400 mm**.
If a riding app asks for a value outside that range, the trainer stays at the
previous setting. Here are some common examples:

| Wheel | Circumference | Accepted |
| --- | --- | --- |
| 650b | 1900 mm | yes |
| 26 inch | 2070 mm | yes |
| 700x23c | 2096 mm | yes |
| 700x25c | 2105 mm | yes |
| 700x28c | 2136 mm | yes |
| 700x38c | 2180 mm | yes |
| 29 inch | 2326 mm | yes |

## Why the chain position matters

Leave the chain in the gear you confirmed during setup. If the chain is in a
gear that's too easy or too hard, some virtual gears may be out of reach.
Virtual Gears recommends a position based on your bike and the shifting mode,
rather than giving everyone the same chainring and sprocket. If you change the
bike's chainrings, cassette or sprocket in Settings, it asks where the chain is
before you can start shifting again.

When a riding app asks for a gear outside that range, Virtual Gears shows
the ratio the KICKR actually applied, not the one the app requested.

## If you set a custom wheel circumference

The KICKR does not expose its current wheel circumference through FTMS, so
Virtual Gears cannot read that setting when it connects. It uses the optional
**Wheel circumference** saved in Settings, or 2105 mm (700×25 road) when none is
saved, unless the riding app supplies a different wheel size.

If you use a custom value in the Wahoo app, enter the same value in Virtual
Gears before shifting. Common-size shortcuts and direct entry cover values from
1800 to 2400 mm. Stopping shifting restores that saved value, or the latest
value supplied by the riding app, while keeping the riding app connected.

## What it is not

Virtual Gears is not a medical device and not a safety device. It controls
exercise equipment, and you use it at your own risk.
