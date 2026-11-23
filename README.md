<p align="center">
  <img src="docs/banner.png" alt="Virtual Gears — virtual shifting for Wahoo KICKR">
</p>

# Virtual Gears

**Shift in Zwift on your KICKR V5 without replacing your trainer.** Run Virtual Gears on an iPhone or iPad and Zwift on a separate device. Change gear in Zwift and feel the change at the pedals without moving the chain. Zwift still controls the hills.

**[Download on the App Store](https://apps.apple.com/app/virtual-gears/id6798974307)** · [See compatible trainers and riding apps](docs/requirements.md) · [Read the rider guide](https://sbroenne.github.io/VirtualGears/)

## Where do you want to shift?

| Choose | Shift here |
|---|---|
| **Shift in Zwift or an app that implements the Zwift protocol** | Use your riding app's shift controls and see your gear there. Tested in Zwift and, separately, in RealVelo on Windows, both on a physical KICKR V5. |
| **Shift in Virtual Gears** | Tap **Easier** or **Harder** in Virtual Gears and see your gear there. [See tested riding apps](docs/requirements.md#which-riding-apps-work). |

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

**Optional accessories:** An original Zwift Click adds handlebar buttons, and a Zwift Cog replaces the cassette with a single sprocket. [See accessory setup](docs/first-ride.md#optional-equipment).

## Your first ride

[Set up your first ride](docs/first-ride.md): connect the KICKR, pair your riding app and make your first shift.

## What else can I do?

- **Keep riding my favourite routes:** [choose the mode for my riding app](docs/how-it-works.md#choose-who-controls-the-gears).
- **Practise with my outdoor bike's gear steps:** select **Shift in Virtual Gears** and [pick a groupset or enter your own gearing](docs/first-ride.md#choosing-your-gears). This changes what you feel, not what is fitted to the trainer.
- **Try without a trainer:** tap [**Try Demo**](docs/demo.md) while the app looks for a trainer. Shift, explore gear choices or try the optional fan controls. Demo does not use Bluetooth or change your saved setup.

## Before you ride

Virtual Gears is for route riding, not fixed-power ERG workouts. If you use a custom wheel circumference in the Wahoo app, [enter the same value before shifting](docs/safety.md#if-you-set-a-custom-wheel-circumference).

[Ride screenshots](docs/demo.md#what-a-ride-looks-like) · [Pairing help](docs/support.md) · [Accessibility](docs/accessibility.md) · [Safety](docs/safety.md) · [Privacy](docs/PRIVACY.md)

## Independent project

Virtual Gears is not affiliated with Wahoo Fitness or Zwift. Wahoo, KICKR, HEADWIND, Zwift and Zwift Click are trademarks of their respective owners.

## Acknowledgements

The FulGaz-on-Windows compatibility investigation was informed by the outward Bluetooth behavior of [QZ (qdomyos-zwift)](https://github.com/cagnulein/qdomyos-zwift), an independent GPL-3.0 project. Virtual Gears implements the standard Bluetooth services independently; no QZ source code is copied or bundled. Public Zwift trainer message schemas and observed protocol exchanges in QZ also informed the independently written Zwift-compatible codec; no generated protocol code, trainer identity or serial number is copied.

## Licence

Copyright &copy; 2026 Stefan Broenner. All rights reserved. The source is public so it can be read and checked, but it is not open source. Redistribution and publishing derived applications are not permitted. See [LICENSE](LICENSE).

[Development and hardware-testing documentation](DEVELOPMENT.md)
