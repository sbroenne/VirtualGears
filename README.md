<p align="center">
  <img src="docs/banner.png" alt="Virtual Gears — virtual shifting for Wahoo KICKR">
</p>

# Virtual Gears

**Shift in Zwift on your KICKR V5 without replacing your trainer.** Run Virtual Gears on an iPhone or iPad and Zwift on a separate device. Change gear in Zwift and feel the change at the pedals without moving the chain. Zwift still controls the hills.

**[Download on the App Store](https://apps.apple.com/app/virtual-gears/id6798974307)** · [Check my trainer and riding app](docs/requirements.md#which-trainers-work) · [Read the rider guide](https://sbroenne.github.io/VirtualGears/)

## Where do you want to shift?

| Choose | Shift here |
|---|---|
| **Shift in Zwift or an app that implements the Zwift protocol** | Choose and see your gear in Zwift. If you use an original Zwift Click, pair it with Zwift. Tested on a physical KICKR V5; RealVelo on Windows has been ridden separately on the V5. |
| **Shift in Virtual Gears** | Shift with an original Zwift Click paired to Virtual Gears, or tap **Easier** or **Harder** on your iPhone or iPad. Virtual Gears shows your gear. [See tested riding apps](docs/requirements.md#which-riding-apps-work). |

Virtual Gears was built and physically tested with a KICKR V5. Other
direct-drive KICKR models are expected to work but have not yet been physically
tested. The KICKR SNAP, KICKR BIKE and trainers from other brands are not
supported.

The Bluetooth path has been physically tested on iPhone with a KICKR V5 and
original Zwift Click. DEVELOPMENT.md records the same hardware check as completed
on an iPad Air; no separate trace was captured for that rider-reported check.
The interface and ready/ride flows are also covered on iPad mini and 13-inch
iPad simulators, including portrait, landscape and accessibility text.

On the riding-app side, FulGaz on macOS and Windows, plus RealVelo and MyWhoosh
on Windows, have been ridden end to end with **Shift with Virtual Gears**.
RealVelo on Windows has also been ridden with **Shift with Zwift or a compatible
app** on a KICKR V5: it recognises the trainer's virtual shifting and the gears
reach the KICKR. Zwift itself and other apps that use its protocol are expected
to work but have not been tested. Other FTMS riding apps are expected to work
but have not been tested.

[Detailed compatibility information](https://sbroenne.github.io/VirtualGears/requirements/#which-trainers-work)

**No Click or Cog?** Keep your cassette and choose **Shift in Virtual Gears** for on-screen buttons. Prefer handlebar buttons? Add an original Zwift Click and pair it with the app that chooses the gears. Prefer one sprocket to a cassette? Fit a Zwift Cog. You do not have to buy them together.

## Your first ride

1. Wake the KICKR and open Virtual Gears on an iPhone or iPad running iOS/iPadOS 17 or later. Tell the setup guide which chainrings and cassette or single sprocket are fitted. Put the chain in the recommended gear and confirm it.
2. Choose where to shift. **1.0.1** selects Zwift mode on a fresh install and keeps your saved mode when you update. In **1.0**, select **Shift with Zwift or a compatible app** yourself.
3. On the device running Zwift or your other riding app, connect to **Virtual Gears** as the trainer. It may appear under your Apple device's name.
4. Tap **Start Shifting** in Virtual Gears, then shift in the app you chose. **Stop Shifting** restores normal wheel size without ending your ride. Stop before changing modes and reconnect the riding app afterwards.

## What else can I do?

- **Keep riding my favourite routes:** [choose the mode for my riding app](docs/how-it-works.md#choose-who-controls-the-gears).
- **Practise with my outdoor bike's gear steps:** select **Shift in Virtual Gears** and [pick a groupset or enter your own gearing](docs/requirements.md#choosing-your-gears). This changes what you feel, not what is fitted to the trainer.
- **Try without a trainer:** tap [**Try Demo**](docs/demo.md) while the app looks for a trainer. Shift, explore gear choices or try the optional fan controls. Demo does not use Bluetooth or change your saved setup.

## Before you ride

The **KICKR V5** has been physically tested. Other direct-drive KICKRs are expected to work but haven't been checked model by model. ROLLR is unknown; SNAP, KICKR BIKE and other brands are unsupported. If your trainer already shifts directly in Zwift, you don't need Virtual Gears for that. Neither mode supports fixed-power ERG workouts. If you use a custom wheel circumference in the Wahoo app, [enter the same value before shifting](docs/requirements.md#if-you-set-a-custom-wheel-circumference).

[Ride screenshots](docs/demo.md#what-a-ride-looks-like) · [Pairing help](docs/support.md) · [Accessibility](docs/accessibility.md) · [Safety](docs/safety.md) · [Privacy](docs/PRIVACY.md)

## Independent project

Virtual Gears is not affiliated with Wahoo Fitness or Zwift. Wahoo, KICKR, HEADWIND, Zwift and Zwift Click are trademarks of their respective owners.

## Acknowledgements

The FulGaz-on-Windows compatibility investigation was informed by the outward Bluetooth behavior of [QZ (qdomyos-zwift)](https://github.com/cagnulein/qdomyos-zwift), an independent GPL-3.0 project. Virtual Gears implements the standard Bluetooth services independently; no QZ source code is copied or bundled. Public Zwift trainer message schemas and observed protocol exchanges in QZ also informed the independently written Zwift-compatible codec; no generated protocol code, trainer identity or serial number is copied.

## Licence

Copyright &copy; 2026 Stefan Broenner. All rights reserved. The source is public so it can be read and checked, but it is not open source. Redistribution and publishing derived applications are not permitted. See [LICENSE](LICENSE).

[Development and hardware-testing documentation](DEVELOPMENT.md)
