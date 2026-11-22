---
title: Virtual Gears privacy policy
description: See which setup choices stay on your device and which live readings pass to your riding app over local Bluetooth. No accounts or analytics.
---
# Privacy Policy for Virtual Gears

Last updated: 7 November 2026

## The short version

Virtual Gears does not collect personal data or upload ride records. It relays
live trainer readings to your riding app over local Bluetooth, not the internet.

## What the app stores

Virtual Gears remembers a few things on your device so you don't have to set them up
again each ride:

- Which trainer you last used, so it can reconnect on its own.
- Which gears you chose.
- Whether you shift in Virtual Gears or in Zwift or another app that implements the Zwift protocol.
- Which optional shift controller or Headwind fan it should reconnect to.

These stay on your iPhone or iPad. Deleting the app deletes them.

Demo Mode uses a separate in-memory setup. Its simulated equipment and gear
choices are discarded when you leave the demo and are not written over the
equipment or gears saved for real rides.

## What the app does not do

- **No accounts.** There is nothing to sign up for.
- **No internet.** The app contains no networking code at all. It cannot upload
  anything, because there is nothing in it that talks to a server.
- **No tracking, no analytics, no advertising.** No third-party code of any kind is
  bundled in the app.
- **No location.** The app never asks for your location.
- **No health or fitness records.** Your power, speed and cadence pass through the
  app from your trainer to the app you ride with, and are never written down.

## Bluetooth

The app asks for Bluetooth permission because that is how it works: it connects to
your trainer, optional shift buttons and optional fan, and it appears as a trainer
to the app you ride with on your computer. When Zwift or another compatible app controls shifting, your riding app sends trainer commands and gear
ratios to Virtual Gears, which reports the confirmed ratio and live readings
back locally. If you use a Click, pair it with the riding app in this mode.

Diagnostic messages can include requested trainer settings, gear ratios and
command failures. They are not a recording of measured power, speed or cadence,
and the app does not upload them. Development builds also keep a bounded local
Zwift handshake log for connection troubleshooting. It contains protocol
commands and replies, not central-device identifiers or measured telemetry;
release builds do not create this file. iOS
requires this permission for any app that uses Bluetooth; it is not used to
determine where you are.

## Children

The app collects no data from anyone, including children.

## Changes

If this policy ever changes, the updated version will be published on this page.

## Contact

Questions about this policy can be raised at
<https://github.com/sbroenne/VirtualGears/issues>.
