---
title: Which Wahoo KICKRs and riding apps support virtual shifting?
description: Check tested KICKR models and riding apps, keep your cassette or fit a Cog, and learn where to pair an optional original Zwift Click before your first ride.
---
# Can I use Virtual Gears with my KICKR?

**KICKR V5: yes, including in Zwift.** You can keep your bike and cassette. Other older direct-drive KICKRs are expected to work but haven't been verified model by model.

| | |
|---|---|
| **Apple device** | An iPhone or iPad running iOS/iPadOS 17 or later |
| **Trainer** | A compatible direct-drive Wahoo KICKR. [See below](#which-trainers-work). |
| **Riding app** | Zwift or another app that implements its trainer protocol for in-app gears; a Bluetooth FTMS riding app for Virtual Gears' own gears. Run the riding app on a separate device. |
| **Shifting** | No Click or Cog needed to shift on the iPhone or iPad. For gears inside Zwift, use the shift controls supported by Zwift. |
| **Fan** | Optional. A Wahoo KICKR HEADWIND. |

## Which trainers work

Virtual Gears shifts gears by changing the wheel size the trainer is set up for.
That is not how every trainer with KICKR written on it works, so the model
matters.

| Trainer | Works? |
|---|---|
| **KICKR V5** | **Yes** — the trainer the app was built and physically tested with |
| Other direct-drive **Wahoo KICKR** models, including CORE and MOVE | Expected to work, but not yet physically tested |
| **KICKR ROLLR** | Unknown. The app allows you to try it but does not claim support |
| **KICKR Snap** | No. It changes gear a different way |
| **KICKR Bike** | No. It has its own gear levers already |
| Tacx, Elite, Saris, Zwift Hub, anything else | No |

The app lists every KICKR it can see and tells you plainly if yours is one it
cannot work with, rather than leaving you to wonder why nothing happens.

### If you set a custom wheel circumference

Virtual Gears cannot read the wheel circumference previously set through the
Wahoo app. Set **Wheel circumference** in Virtual Gears Settings to the same
value before shifting. With no saved value, the default is 2105 mm (700×25
road). Common-size shortcuts and direct entry cover the supported 1800–2400 mm
range. A wheel size supplied by the riding app takes precedence.

Stopping shifting restores that normal value, or the latest value from the
riding app, without disconnecting the riding app from Virtual Gears.

### If your KICKR is not the V5

Finding a trainer over Bluetooth is not a shift test. If you try another direct-drive model, check whether you can feel a change after **Start Shifting**, then [report your model, app and result](support.md).

### What about Zwift's own virtual shifting?

If your trainer already shifts directly in Zwift and that is all you want, you don't need this app. On a V5, Virtual Gears provides that connection instead. On newer KICKRs it can also give you on-screen gears outside Zwift.

It is not available on a KICKR V5, and never will be. Wahoo's own
[support page][wahoo] lists the trainers that can do it — KICKR MOVE, KICKR V6,
KICKR CORE 1 and 2 — and then answers the obvious question directly:

> "We have reviewed the hardware and firmware capabilities of KICKR v5 (2020)
> and preceding KICKR versions. Unfortunately, these older models are unable to
> support the required protocols for virtual shifting using the Zwift protocol
> and will not be receiving a future update for this functionality."

That is a firmware limitation of the trainer itself. Virtual Gears provides a
separate bridge on your iPhone or iPad, with two modes:

- **Shift in Virtual Gears** supplies and displays its own gears.
  It appears as an ordinary FTMS trainer, bringing gears to compatible apps that
  do not provide their own. FTMS cannot report our gear number to the riding app.
- **Shift in Zwift or an app that implements the Zwift protocol** exposes the Zwift trainer protocol. The riding
  app selects and displays the gears; Virtual Gears applies and reports the
  ratio. This requires that app to recognise our trainer service, not merely
  offer virtual shifting for some other hardware.

  [wahoo]: https://support.wahoofitness.com/hc/en-us/articles/16865097915666-Virtual-shifting-with-Wahoo-smart-trainers

### Why not other brands

Tacx trainers do not speak this part of the Bluetooth standard at all — they use
a different protocol inherited from ANT+. Elite, Saris and most others do speak
it, but no trainer is known to actually act on the wheel-size instruction, and a
KICKR will answer "yes" to instructions it has no intention of carrying out, so
asking politely proves nothing.

Other apps get around this by lying about the hill instead: you ask for a harder
gear and they tell the trainer the road is steeper than it is. That works
anywhere, but your riding app then has the wrong gradient, so your speed and the
course profile drift away from the truth. Virtual Gears changes the trainer's own
idea of the bike and leaves the road alone.

## Which riding apps work

**For gears in your riding app:** Zwift has been tested on a physical KICKR V5. RealVelo on Windows has separately been ridden in this mode on the V5. Other apps that implement the same protocol have not been verified.

**For gears on your iPhone or iPad:** choose **Shift in Virtual Gears**. Your riding app connects to a standard Bluetooth smart trainer (FTMS). These combinations have been ridden:

| Riding app | Status |
|---|---|
| FulGaz on macOS | Works, including power and cadence |
| FulGaz on Windows | Works, including power and cadence |
| RealVelo on Windows | Works |
| MyWhoosh on Windows | Works, including power and cadence |
| Others | Expected to work, not tested |

MyWhoosh ignored FTMS ride data in direct testing and read power and cadence
from Cycling Power Service instead. Virtual Gears now publishes that service,
and the complete iPhone-to-Windows path has been ridden end to end.

The table records Shift in Virtual Gears only. Zwift and RealVelo on Windows
have been ridden with the app-controlled ratio path on a KICKR V5. RealVelo
recognised virtual shifting, a phone trace confirmed its ratio commands and
Virtual Gears' replies, and the rider confirmed shifting on the trainer.

The iPad interface is exercised on iPad mini and 13-inch iPad simulators. That
proves the layouts and navigation, not Bluetooth. DEVELOPMENT.md records the
physical iPad check as completed on an iPad Air with a KICKR V5 and original
Zwift Click: connection, trainer advertising, shifting, Stop restoration and an
uninterrupted riding-app connection all worked. No separate trace was captured,
so this result is the rider's reported check rather than independently recorded
hardware evidence.

## Your first ride

1. Wake the KICKR by pedalling. Open Virtual Gears on your iPhone or iPad and allow Bluetooth. If it finds several trainers, choose yours.
2. Tell the setup guide which chainrings and cassette are fitted (or choose the single sprocket if you use a Cog). Move the chain to the recommended gear and confirm it. Leave it there.
3. For **Zwift**, choose **Shift in Zwift or an app that implements the Zwift protocol**. If you're using the released 1.0 app, select **Shift with Zwift or a compatible app** yourself. On the device running Zwift, pair **Virtual Gears** as the trainer, not the KICKR directly. If using a Click, pair it in Zwift.
4. Tap **Start Shifting** in Virtual Gears. Make your first shift in Zwift and look for the gear there. **Stop Shifting** restores normal wheel size without ending your Zwift ride.

**Want the phone buttons instead?** Select **Shift in Virtual Gears** (called **Shift with Virtual Gears** in 1.0), confirm the recommended gear, and reconnect Virtual Gears as the trainer in your riding app. Tap **Start Shifting**, then **Easier** or **Harder** on your Apple device. You do not need a Click or Cog. To change modes on a ride, stop shifting first.

You can explore the app without any equipment by tapping **Try Demo** while it
looks for a trainer. The simulated ride does not use Bluetooth or control
exercise equipment. A real ride still requires the compatible hardware above.

### What name to look for

Virtual Gears tells your riding app it is called **Virtual Gears**, and most apps
show that. Some show your Apple device's own name instead — "iPhone Anna", say —
and a few add a short code after it.

Either name is the right one to pick. There is only ever one of them in the
list, because your trainer itself is already busy talking to Virtual Gears and
so does not appear.

This is not something the app can fix. Apple devices report their own name over
Bluetooth, and Apple does not let an app change it. If seeing "Virtual Gears"
in the list matters to you, rename the device itself in Settings → General →
About → Name — but that changes its name everywhere else too.

## Adding a Zwift Click

The **original Zwift Click** adds handlebar buttons; the **Zwift Cog** replaces your cassette with one sprocket. Keep your cassette if you want buttons only. Fit a Cog without a Click if you prefer on-screen gears. Neither accessory is needed for **Shift in Virtual Gears**.

In **Shift in Zwift or an app that implements the Zwift protocol**, pair the Click with your riding app.
Virtual Gears leaves it disconnected, even if a saved Click exists. Switching
back to Shift in Virtual Gears retains that saved device.

Wake the Click by pressing a button before opening Virtual Gears. The app finds,
connects and remembers it automatically in **Shift in Virtual Gears**, as soon
as it sees it rather than after the full search. Until a Click is saved, the
start screen still lists it as "Looking…" or "Not set up". It shifts the same gears as the
on-screen buttons, and pressing it visibly presses the matching on-screen button.
Virtual Gears validates the original Click handshake before saving an identity;
an old saved identity that fails validation is forgotten so discovery can
resume. The gear number still changes only after the trainer confirms the shift.
Nothing ever waits for the Click, so one that runs out of battery mid-ride
costs you nothing but the buttons on the handlebar.

If the app finds more than one Click at once, choose yours in Settings rather than
letting it guess. Some Clicks advertise the same name. In that case, keep
pressing either button on the Click you want while Virtual Gears briefly tries
each one; it confirms the Click whose connected button stream reports the press.

The app shows the Click's battery level in Settings, and warns you on the ride
screen if it drops below 20%.

## Adding a Wahoo Headwind

Turn on the Headwind before opening Virtual Gears. The app finds, connects and
remembers it automatically. During a ride, the fan button switches between
Automatic control from the Headwind's paired sensor and a manual speed from
0–100%. Manual has a slider and one-tap buttons for Off, 25%, 50%, 75% and 100%.

If the app finds more than one Headwind, choose yours by name in Settings.

Manual mode remains on the Headwind after Bluetooth disconnects. Virtual Gears
therefore sends an explicit sensor-control command and waits for the fan to
confirm it before switching to another Headwind.

## Choosing your gears

Select **Shift in Virtual Gears** to use the gear choices below. In
**Shift in Zwift or an app that implements the Zwift protocol**, select gears in your riding app instead. Confirm
the parked-gear recommendation again if switching modes changes its safe range.
Both modes keep **Start Shifting** and **Stop Shifting**.

The starting choice is a 24-step virtual ladder with extra room for easy
climbing. If you would rather ride the gears of a real bike, pick a groupset
from Shimano, SRAM or Campagnolo — or set the chainrings and cassette yourself
if your bike is not listed — and the app builds that instead.

The ladder is built the way Shimano Synchronized Shift and SRAM AXS Sequential
build theirs: one cog per press, with the front change folded in and paired with
a compensating rear jump. Campagnolo has no synchronised mode, so its entries
model Campagnolo gearing and shift points rather than a Campagnolo algorithm.

Virtual Gears also asks which gear your bike is parked in, because the bike never
shifts and that ratio is what every virtual gear is scaled from. It recommends
the quietest gear that works, so this is normally one tap.

Virtual Gears is not affiliated with or endorsed by Zwift, Wahoo, Shimano, SRAM
or Campagnolo.

You can change this mid-ride without interrupting the riding app. The trainer
must confirm the newly selected gear before the app shows it.
