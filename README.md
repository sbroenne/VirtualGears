<p align="center">
  <img src="docs/banner.png" alt="Virtual Gears simulator screens: the gear ratio set by the riding app, and gear 12 with Easier and Harder buttons.">
</p>

# Virtual Gears

Add Zwift virtual shifting to your older Wahoo KICKR.
And add virtual shifting to riding apps that don't offer it themselves.
Use a Zwift Cog and Click, or keep the cassette you already have.

Virtual Gears is a **free iPhone and iPad app**. In both modes, it changes the [wheel size setting on your KICKR](docs/how-it-works.md#how-does-virtual-shifting-work) to make pedalling easier or harder. Your chain stays in one gear.

**[Download on the App Store](https://apps.apple.com/app/virtual-gears/id6798974307)** · [Try the demo without a trainer](docs/demo.md) · [Set up your first ride](docs/first-ride.md)

## Will it work with my setup?

We've tested [Zwift virtual shifting on the **Wahoo KICKR V5**](docs/requirements.md#can-i-use-zwift-virtual-shifting-on-a-kickr-v5). We haven't verified other KICKR models. [Check your riding app](docs/requirements.md#which-riding-apps-have-been-tested) or [tell us how your setup works](docs/support.md).

**KICKR → Virtual Gears on iPhone or iPad → riding app on a separate device**

Connect your KICKR to Virtual Gears on iOS or iPadOS 17 or later. Pair your riding app with **Virtual Gears** as the trainer, not the KICKR. [Can I use one device?](docs/requirements.md#can-i-run-both-apps-on-one-device)

## Where do I shift?

**Prefer Shift in Zwift** for Zwift, ROUVY, RealVelo and other apps that support Zwift virtual shifting. For other apps, choose **Shift in Virtual Gears**. [See the Zwift Click pairing diagram](docs/how-it-works.svg).

| Shift in Zwift | Shift in Virtual Gears |
|:---:|:---:|
| Pair an optional Zwift Click with **your riding app**. | Pair an optional original Zwift Click with **Virtual Gears**. |
| <img src="docs/screenshots/zwift-riding.png" width="220" alt="Virtual Gears showing a ratio of 2.40"> | <img src="docs/screenshots/riding.png" width="220" alt="Gear 12 of 24 above the Easier and Harder buttons"> |
| Shift and see your gear number in your riding app. Virtual Gears shows the ratio. | Tap **Easier** or **Harder** and see your gear number in Virtual Gears. |

## Add virtual shifting to virtually any indoor riding app.

Your app controls the hills. Tap **Easier** or **Harder** in Virtual Gears to change gear. [Check app requirements and tested setups](docs/requirements.md#which-riding-apps-have-been-tested), including FulGaz and MyWhoosh.

You can start with your cassette and the on-screen buttons in **Shift in Virtual Gears** mode. [Add an original Zwift Click or a Zwift Cog](docs/requirements.md#do-i-need-a-zwift-cog-or-click) independently or together.

## Independent project

Virtual Gears is not affiliated with Wahoo Fitness or Zwift. Wahoo, KICKR, HEADWIND, Zwift and Zwift Click are trademarks of their respective owners.

## Acknowledgements

The FulGaz-on-Windows compatibility investigation was informed by the outward Bluetooth behavior of [QZ (qdomyos-zwift)](https://github.com/cagnulein/qdomyos-zwift), an independent GPL-3.0 project. Virtual Gears implements the standard Bluetooth services independently; no QZ source code is copied or bundled. Public Zwift trainer message schemas and observed protocol exchanges in QZ also informed the independently written Zwift-compatible codec; no generated protocol code, trainer identity or serial number is copied.

## Licence

Copyright &copy; 2026 Stefan Broenner. All rights reserved. The source is public so it can be read and checked, but it is not open source. Redistribution and publishing derived applications are not permitted. See [LICENSE](LICENSE).

[Development and hardware-testing documentation](DEVELOPMENT.md)
