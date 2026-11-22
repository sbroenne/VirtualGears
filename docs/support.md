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
  Gears** as the trainer, not directly to the KICKR. Choose Zwift mode on the
  Virtual Gears start screen, reconnect in Zwift if you changed modes, then
  tap **Start Shifting** in Virtual Gears. See [the mode names for your
  version](requirements.md#your-first-ride).
- **The Click will not connect to the riding app.** With the Zwift option
  selected, Virtual Gears intentionally disconnects it. Pair it in the riding
  app's controller settings. In **Shift in Virtual Gears**, pair the original Click with Virtual Gears instead.
- **I can't see a gear number in FulGaz.** That's expected: select **Shift in Virtual Gears**, then use the iPhone or iPad for the buttons and gear display. [See how the modes work](how-it-works.md#choose-who-controls-the-gears).
- **Some gears in Zwift feel the same.** Check that the chain is in the
  position you confirmed in setup and that the normal wheel size is correct.
  Virtual Gears shows the ratio the trainer applied, which can be different
  from the one the riding app requested.

- **The trainer is not found.** Turn the pedals to wake it, and close any other
  app that may already be connected to it, then try again.
- **The riding app shows your Apple device's name instead of "Virtual Gears".** That
  is normal and it is the right device to pick. See
  [What name to look for](requirements.md#what-name-to-look-for).
- **Your trainer is not a KICKR V5.** Check
  [which trainers work](requirements.md#which-trainers-work) first. Several
  models cannot work at all, and the page says which.
- **Every gear feels too hard, or too easy, by about the same amount.** Check
  the **Gear the bike is in** setting matches the gear the chain is actually
  parked in. Every virtual gear is scaled from that ratio, so if it is wrong the
  steps still feel right but the whole ladder is shifted. Tapping the
  recommended gear and parking the chain there fixes it.
- **The Start button says "Set the gear you are in".** Virtual Gears needs to
  know which gear the bike is parked in before it can build the gears. Open
  Settings, park the chain in the gear it recommends and confirm.
- **Gears feel wrong after using the app.** Set **Wheel circumference**
  in Virtual Gears Settings to the value you use in the Wahoo app. Virtual
  Gears uses 2105 mm (700×25 road) by default. See
  [If you set a custom wheel circumference](requirements.md#if-you-set-a-custom-wheel-circumference).
- **A Windows riding app disconnected mid-ride and won't come back.** A weak
  Bluetooth link can time out, and some riding apps on Windows do not scan for
  your Apple device again on their own afterwards. Restart the riding app to make it
  look again. If it still can't find Virtual Gears, leave the iPhone or iPad
  unlocked while you pair.

## What to include in a bug report

The more of this you can give, the better the odds of a fix:

- Your trainer model, Apple device model, and iOS or iPadOS version
- The riding app you were using, and on what computer
- Which shifting mode was selected, and where the Click was paired
- What you did, what you expected, and what happened instead
- Whether the app showed an error, and its exact wording
- Whether a Zwift Click or Headwind was connected

## What to expect

This is a spare-time project, so there is no guaranteed response time. Bugs that
affect safety or make the app unusable come first. Questions in the open often
get answered by other riders before I get there.

## Trying the app without a trainer

Tap **Try Demo** while the app looks for a trainer. You can try the on-screen
gears without connecting anything. See [what you can try in Demo Mode](demo.md).

## Privacy and safety

Virtual Gears collects no data at all — see [Privacy](PRIVACY.md). For what the
app does and does not do to your trainer, see [Safety](safety.md).

  [qa]: https://github.com/sbroenne/VirtualGears/discussions/categories/q-a
  [issues]: https://github.com/sbroenne/VirtualGears/issues/new/choose
  [ideas]: https://github.com/sbroenne/VirtualGears/discussions/categories/ideas
  [showandtell]: https://github.com/sbroenne/VirtualGears/discussions/categories/show-and-tell
