---
title: Starting, stopping and restoring normal trainer resistance
description: Learn what Start Shifting and Stop Shifting do, why the physical chain position matters and how Virtual Gears restores the trainer's normal wheel size.
---
# Safety

Virtual Gears applies gears by changing the trainer's idea of your wheel size.
Terrain commands still come from your riding app. When you shift in Zwift or another app that implements the Zwift protocol,
the app also supplies gear ratios. ERG power targets are refused in both modes.

Both modes require **Start Shifting** before gears are applied. **Stop Shifting**
restores normal wheel size and keeps the riding app connected. A mode or physical
gear change requires stopping first. An interrupted ride keeps its recovery
target associated with the selected trainer. Virtual Gears restores that target
before starting again or advertising a normal trainer; if the trainer is
unavailable, the recovery record remains until that same trainer reconnects.

App-requested ratios are limited to the existing supported scale range if they
would exceed it. The actual KICKR-confirmed ratio is returned, and the limiting
event is logged. Failed writes do not produce a successful ratio reply. Wheel
sizes outside the supported 1800–2400 mm range are rejected without changing
the trainer's previous value. The normal wheel size is persisted before the
first gear write in either mode, so recovery can restore it even if the trainer
applies a command but its confirmation is lost.

The physical measurements below establish the underlying Wahoo wheel-size
command behavior. The RealVelo/KICKR V5 check of the Zwift-compatible path is
recorded as completed in DEVELOPMENT.md; it was a rider-reported check, with no
separate hardware trace captured.
They are not a claim that every KICKR or riding app works; see the
[tested combinations](requirements.md#which-riding-apps-work).

Demo Mode is separate from this hardware path. It uses local simulated gear
state, does not use Bluetooth, does not run the interrupted-ride baseline reset
and cannot send a command to exercise equipment.

## The trainer has no wheel-size limit we could find

This is worth stating plainly, because Virtual Gears got it wrong for a long
time.

A physical KICKR V5 was probed across the whole span the command can express,
and it acknowledged **every value from 0.1 mm to 6553.5 mm**. 6553.5 mm is
simply the largest number that fits in the command. Six later runs staged
sixty-four more values — 425 to 500 mm, 500 to 647 mm, 647 to 4800 mm, 4800 to
5350 mm, and 5350 to 5525 mm — with the 2070 mm reference reset between every
probe. Not one was refused, and replies came back in 58 to 268 ms.

The [original KICKR test recordings](https://github.com/sbroenne/VirtualGears/tree/58f665ee0cd5d72af5ce0f4cc3094f9a363db804/docs)
are available in the project history as `kickr-wheel-size-sweep*.log`.

So there is exactly one hard limit, and it belongs to the protocol rather than
the trainer: a wheel size larger than 6553.5 mm cannot be expressed at all.

Virtual Gears used to carry a narrower range and describe it as what the trainer
had been "proven to accept". That was not true. It was a record of which values
someone had happened to probe, and it was quietly doing a second job it was
never designed for — see below. It has been removed.

## What Virtual Gears supports, and why that is a decision

Because the trainer takes anything, the only question left is which wheel sizes
make sense for a bicycle. Virtual Gears accepts wheel sizes from a riding app
between **1800 mm and 2400 mm**.

That is a product decision, not a measurement, and it is stated in one place in
the code with a test that walks every tenth of a millimetre in it and checks all
24 gears can be built. Its width is bounded by one real thing: at 2400 mm the
hardest gear reaches 5490 mm, and the command stops at 6553.5 mm.

| Wheel | Circumference | Accepted |
| --- | --- | --- |
| 650b | 1900 mm | yes |
| 26 inch | 2070 mm | yes |
| 700x23c | 2096 mm | yes |
| 700x25c | 2105 mm | yes |
| 700x28c | 2136 mm | yes |
| 700x38c | 2180 mm | yes |
| 29 inch | 2326 mm | yes |

### Why this needed fixing

Virtual Gears rebuilds its whole gear ladder around whatever wheel size the
riding app asks for. The wheel sizes it would accept were never written down
anywhere. They fell out of where the 24 gears happened to sit inside that old
"proven range", so nobody could look them up, and nothing failed until a real
riding app asked for one that did not fit.

It kept costing real riders, one at a time. A 700x25c wheel at 2105 mm — an
ordinary road wheel — was refused. So was a 650b. FulGaz was then watched
directly, by having a Mac pretend to be the trainer it connects to, and the
wheel size it sent was refused as well, which meant Virtual Gears and FulGaz
could not have worked together at all. See the
[original FulGaz recording](https://github.com/sbroenne/VirtualGears/blob/58f665ee0cd5d72af5ce0f4cc3094f9a363db804/docs/fulgaz-app-tap-run.log).

That last one also settled how riding apps behave here. The wheel size is
whatever the rider has typed into the riding app's own settings, so there is no
per-app value to design around — only a range wide enough for the wheels people
actually ride.

All three are now accepted, and the window is declared rather than emergent, so
the next one cannot be discovered by a rider.

A request outside the window is refused rather than clamped, and the trainer
keeps the wheel size it already had. Virtual Gears records the refusal in its
log; whether the riding app displays the rejected command depends on that app.

Wheel size is sent in tenths of a millimetre, so what the trainer receives is
exactly what the safety check judged.

## The gear the bike is parked in has a floor

The same 6553.5 mm command ceiling puts a limit on the other end of the
calculation. Your bike is parked in one gear all ride and every virtual gear is
scaled from it, so a parked gear that is too easy leaves the hardest gears
unable to encode:

    2400 mm  x  5.49 (hardest gear)  /  6553.5 mm  =  2.011

Park below that and the top of the ladder stops working the moment a riding app
sets a big wheel. This is why the app computes the gear it recommends instead of
printing a fixed sentence: literal "small ring, middle cog" advice lands a 105 on
34/17 = 2.00 and a GRX on 31/17 = 1.82, both under the floor.

There is a limit at the other end too. Parked in the big ring on the smallest cog
every gear still fits inside the command, but the easiest one would ask the
trainer for a 238 mm wheel — a rider a riding app would draw as having stopped.
Setup refuses a parked gear outside the workable window rather than letting the
ride discover it.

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
