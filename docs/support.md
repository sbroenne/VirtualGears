---
title: Trainer discovery, Zwift Click pairing and shifting help
description: Get help if Zwift does not shift, your Click pairs with the wrong app, FulGaz shows no gear number or your KICKR is missing.
---
# Pairing and shifting help

Virtual Gears is a free app written by one person. Support runs in the open on
GitHub, so answers stay visible to the next rider with the same question.

| I want to… | Go here |
|---|---|
| Ask a question | [Q&A discussions][qa] |
| Report something broken | [Open an issue][issues] |
| Suggest a feature | [Ideas discussions][ideas] |
| Say it works on my trainer | [Show and tell][showandtell] |

You can read the answers without an account. To post a question or report,
sign in with a free GitHub account.

## Before you write

Most problems have a known answer already:

- **Zwift's gears have no effect.** Check that Zwift is paired to **Virtual
  Gears** as the trainer, not directly to the KICKR. Choose **Shift in Zwift** on the
  Virtual Gears start screen, reconnect in Zwift if you changed modes, then
  tap **Start Shifting** in Virtual Gears. See [the mode names for your
  version](first-ride.md).
- **My riding app has no virtual shifting.** Choose **Shift in Virtual Gears**.
  Pair Virtual Gears as the trainer, then use the on-screen **Easier** and
  **Harder** buttons. Your riding app still controls the hills.
- **My optional Zwift Click won't shift.** Pair it with the app that handles
  your gears. In **Shift in Zwift**, pair it with your riding app, whether
  that's Zwift, ROUVY or RealVelo. In **Shift in Virtual Gears**, pair the
  original Click with Virtual Gears instead. On the start screen or in
  Settings, tap **Zwift Click → Switch to another Zwift Click** and wake the
  one you want. If several appear, [choose or identify yours](first-ride.md#adding-a-zwift-click).
- **I can't see a gear number in FulGaz.** That's expected: select **Shift in Virtual Gears**, then use the iPhone or iPad for the buttons and gear display. [See how the modes work](how-it-works.md#choose-who-controls-the-gears).
- **Some gears in Zwift feel the same.** Check that the chain is in the
  position you confirmed in setup and that the normal wheel size is correct.
  Virtual Gears shows the ratio the trainer applied, which can be different
  from the one the riding app requested.

- **The screen says Restoring trainer.** Wake the same KICKR you last used.
  [Virtual Gears needs to restore its normal wheel size](safety.md) before
  you can switch trainers or start shifting. You can still open **Wahoo
  Headwind** and, in **Shift in Virtual Gears**, **Zwift Click**.
- **Virtual Gears can't find the KICKR.** Turn the pedals to wake it and
  disconnect it from any other app, then try again.
- **The riding app shows your Apple device's name instead of "Virtual Gears".** That
  is normal and it is the right device to pick. See
  [how to pair your riding app](first-ride.md).
- **Every gear feels too hard, or too easy, by about the same amount.** Your
  chain is probably not where Virtual Gears thinks it is. In Settings, open
  **Gear the bike is in**, tap the recommended gear and put your chain there.
- **The start screen asks me to put my chain on a gear.** Virtual Gears needs to
  know where your chain is before it can work out the gears. Move the chain to
  the gear shown and tap **My chain is there**, or tap **Use a different gear**
  to choose another. It asks again if you change the chainrings, cassette or
  sprocket in Settings, or if your gears can't all work from where the chain is.
- **The ride screen says "Trainer reconnecting".** Short dropouts normally fix
  themselves and your gear is restored. If the trainer still isn't found after
  about 20 seconds, keep pedalling to wake it and check that no other app is
  using it. If the message mentions Bluetooth, fix that first.
- **Gears feel wrong after using the app.** Set **Wheel circumference**
  in Virtual Gears Settings to the value you use in the Wahoo app. Virtual
  Gears uses 2105 mm (700×25 road) by default. See
  [If you set a custom wheel circumference](safety.md#if-you-set-a-custom-wheel-circumference).
- **A Windows riding app disconnected mid-ride and won't come back.** A weak
  Bluetooth link can time out, and some riding apps on Windows do not scan for
  your Apple device again on their own afterwards. Restart the riding app to make it
  look again. If it still can't find Virtual Gears, leave the iPhone or iPad
  unlocked while you pair.

## What to include in a bug report

The more of this you can give, the better the odds of a fix:

- Your trainer model, Apple device model, and iOS or iPadOS version
- The riding app you were using, and on what computer
- Which shifting mode was selected
- What you did, what you expected, and what happened instead
- Whether the app showed an error, and its exact wording
- If you used a Zwift Click or Headwind, which app it was connected to

## What to expect

This is a spare-time project, so there is no guaranteed response time. Bugs that
affect safety or make the app unusable come first. Questions in the open often
get answered by other riders before I get there.

[See tested KICKR models and riding apps](requirements.md) · [Try Demo](demo.md) · [Safety](safety.md) · [Privacy](PRIVACY.md)

  [qa]: https://github.com/sbroenne/VirtualGears/discussions/categories/q-a
  [issues]: https://github.com/sbroenne/VirtualGears/issues/new/choose
  [ideas]: https://github.com/sbroenne/VirtualGears/discussions/categories/ideas
  [showandtell]: https://github.com/sbroenne/VirtualGears/discussions/categories/show-and-tell
