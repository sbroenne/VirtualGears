# Putting Virtual Gears on the App Store

Everything Apple will ask you for, written out so you can copy and paste it.
Work top to bottom.

!!! success "Version 1.0 is available on the App Store"

    The universal iPhone/iPad target, iPad screenshots and shared-device wording
    are complete. Version 1.0.1 build 22, which adds KICKR timeout diagnostics
    and a physical terrain stress probe, was uploaded on 24 November 2026 and
    entered App Store Connect processing. The prior build 20 is available to the
    internal `Insiders` TestFlight group. The new build's group assignment still
    needs to be confirmed after processing. The version has not been submitted
    for App Review.

The listing below is the repository's copy source for both shifting modes. The
last recorded App Store Connect update was on 24 November 2026 for 1.0.1 (22); live
metadata must be checked and synchronized separately before the next submission.
The RealVelo/KICKR hardware check of the Zwift-compatible path was reported
complete before upload. Zwift itself has not been tested with this mode.

---

## Stage 1 — Join the Apple Developer Program

<https://developer.apple.com/programs/enroll/>

- $99 a year, renews automatically.
- Enrol as an **individual** unless you want the app published under a company name;
  a company enrolment needs a D-U-N-S number and takes much longer.
- Apple usually approves within 24–48 hours. Everything below is blocked until then.

Once approved, open Xcode → Settings → Accounts and sign in with the same Apple ID.
Xcode creates the distribution certificate for you the first time you upload.

## Stage 2 — Publish the privacy policy page

Apple requires a public web address for a privacy policy, even for an app that
collects nothing.

This is already done. The policy is published as part of the project website:

    https://sbroenne.github.io/VirtualGears/PRIVACY/

The site is built from `docs/` by `.github/workflows/docs.yml` and republishes
itself whenever `main` changes, so the policy cannot drift out of date.

## Stage 3 — Create the app record

<https://appstoreconnect.apple.com> → Apps → **+** → New App.

| Field | Value |
|---|---|
| Platform | iOS |
| Name | `Virtual Gears` |
| Primary language | English (U.S.) |
| Bundle ID | `com.sbroenne.VirtualGears` |
| SKU | `virtualgears-001` (any private string; never shown to anyone) |
| User access | Full Access |

Apple accepted `Virtual Gears` as the public name. The app uses the same name on
iPhone and iPad and when advertising itself as a trainer.

## Stage 4 — Proposed next-version English (U.S.) listing

Read-only comparison on 22 November: App Information shows **Virtual Gears**
and **Virtual shifting for KICKR**. Live 1.0 and editable 1.0.1 still show
the previous promotional text and keywords reproduced below. Both description
fields have 1,562 characters remaining; an equal count does not establish that
every character matches. The draft review notes still deny support for shifting
in Zwift: replace them with the Stage 6 notes **before** submitting.
No proposed field or asset in this section has been uploaded.

| Field | Proposed value |
|---|---|
| Name | Virtual Gears |
| Subtitle | Indoor trainer shifting |
| Keywords | cycling,bike,cassette,sprocket,drivetrain,handlebar,climbing,turbo,resistance,groupset |
| Promotional text | Shift in Zwift on your KICKR V5 without replacing your trainer. Keep your cassette, or choose on-screen gears on your iPhone or iPad for rides in FulGaz. |

**Description** (paste the paragraphs below, not the heading):

> Shift in Zwift on your KICKR V5 without replacing your trainer. Keep your cassette, leave the chain in one gear and change how hard it feels to pedal. Virtual Gears connects your trainer to your riding app through an iPhone or iPad.
>
> You don't need a Zwift Click or Cog to start. Choose Shift in Virtual Gears and tap Easier or Harder on your iPhone or iPad. Prefer buttons on the handlebars? Add an original Zwift Click. Prefer one sprocket to a cassette? Use a Zwift Cog. You can use either accessory on its own.
>
> SHIFT IN ZWIFT OR AN APP THAT IMPLEMENTS THE ZWIFT PROTOCOL
>
> Choose and see your gear in Zwift. Connect to Virtual Gears as the trainer in Zwift, pair a Click there if you use one, then tap Start Shifting in Virtual Gears. This mode has been ridden in Zwift on a KICKR V5, and separately in RealVelo on Windows with the V5.
>
> SHIFT IN VIRTUAL GEARS
>
> Keep riding your favourite routes while your iPhone or iPad handles the gears. Read the gear on your device and tap the buttons, or pair an original Click with Virtual Gears. Tested with FulGaz on macOS and Windows, and RealVelo and MyWhoosh on Windows. Use 24 ready-made gears or copy the gear steps of your outdoor bike.
>
> GET READY FOR YOUR FIRST RIDE
>
> Tell Virtual Gears what is fitted to your bike and confirm where to leave the chain. Open your riding app on a separate device and connect to Virtual Gears. Tap Start Shifting when you're ready; Stop Shifting restores normal gearing without ending your ride.
>
> No trainer nearby? Tap Try Demo to try the on-screen gears without connecting any equipment. No account, advertising or tracking.
>
> COMPATIBILITY
>
> Built and ridden on a Wahoo KICKR V5. Other direct-drive KICKRs are expected to work, not verified model by model. KICKR ROLLR is unverified; SNAP and KICKR BIKE are unsupported. For route riding, not fixed-power ERG workouts. Check your trainer and riding app at https://sbroenne.github.io/VirtualGears/requirements/.
>
> Virtual Gears is an independent app, not affiliated with Wahoo or Zwift.

**What's New (proposed for the matching build):** New installs start with shifting
in Zwift selected. Your saved mode and bike setup stay as they are. Setup now
explains which app owns the gear buttons and where to pair an optional Click.

**Search and publishing:** The name, subtitle, keywords and categories help
Apple match searches. Reserve brand names for factual compatibility in the
description rather than adding third-party trademarks to keywords. The opening
and screenshots help riders decide; promotional text is editable separately
and isn't a search-ranking field. Keep the remaining edits for a reviewed
version. [Apple's search guidance](https://developer.apple.com/app-store/search/).

**Local screenshot drafts:** `docs/app-store/next/` holds the proposed artwork;
the older sibling folders document what was uploaded for 1.0. Use the numbered
order in each next-version device folder: (1) shift in Zwift and keep the V5,
(2) keep the cassette, (3) choose on-screen buttons instead, (4) fit a Cog if
preferred, (5) choose familiar gear steps, (6) try Demo. These are app-owned
simulator screens, not photos of a physical ride or of Zwift. The proposed
header says “Keep your KICKR. Shift virtually.” The search image has no overlaid
text so it can be cropped. Review in Apple's preview before any upload.

### Historical reference — 1.0 listing copy and uploaded assets

The text and asset inventory below are retained for comparison, **not for
copying into 1.0.1**. The support, privacy and marketing URLs remain unchanged.

### Subtitle (30 characters max)

    Virtual shifting for KICKR

### Promotional text (170 characters max, editable any time without review)

    Add virtual shifting to KICKR V5 and older. Shift on your iPhone or iPad, or use a compatible app. Tested with RealVelo; Zwift itself is untested.

### Description

    Your KICKR has no gears. Now it does.

    Wahoo brought virtual shifting to the KICKR MOVE, KICKR V6 and KICKR CORE, but
    says the KICKR V5 and older models will never get it. Virtual Gears adds it.

    Leave your bike in one gear, keep riding in your favourite app, and shift with
    big on-screen buttons or a Zwift Click. Hills still come from your riding app;
    the gears come from us.

    TWO WAYS TO RIDE
    • Shift with Virtual Gears: your iPhone or iPad becomes the shifter. Tap the
      buttons or press an original Zwift Click, and the current gear fills the
      screen.
    • Shift with Zwift or a compatible app: let a compatible riding app control
      the gears. This mode has been tested with RealVelo on Windows; Zwift itself
      is untested. Pair your Click with that app; Virtual Gears applies the gears
      to the KICKR and shows what it is doing.

    Pick a mode on the start screen. Stop Shifting at any time to go back to
    normal trainer resistance without ending your ride.

    SET UP IN A MINUTE
    Tell Virtual Gears what is on your bike: chainrings and cassette, a Zwift Cog
    or a single sprocket. It tells you which gear to leave the chain in and gives
    you 24 ready-made gears. Prefer the feel of a real groupset? Pick Shimano, SRAM
    or Campagnolo, or enter your own.

    GEARS YOU CAN FEEL
    The gear ladder shows small steps as short bars and big jumps as tall ones, so
    you always know what the next shift will feel like. Hold a button to shift
    several gears at once. A gear only appears once the trainer has confirmed it.

    WORKS WITH YOUR RIDING APP
    Virtual Gears shows up as an ordinary Bluetooth smart trainer, so most apps
    that work with smart trainers will work with Virtual Gears.

    MORE
    • Try Demo: explore the app without a trainer.
    • Optional KICKR HEADWIND control, automatic or manual.
    • VoiceOver, larger text, Reduce Motion and Differentiate Without Color.
    • No account, no internet, no tracking. Nothing leaves your device.

    GOOD TO KNOW
    • Built and tested on a Wahoo KICKR V5. Other direct-drive KICKRs should work
      but have not been tested. KICKR SNAP, KICKR BIKE and other brands are not
      supported.
    • KICKR already has virtual shifting built in? Zwift and Rouvy can use it
      directly; Virtual Gears can still bring gears to other riding apps.
    • Virtual Gears is for riding in gears, not ERG workouts. Workouts that set a
      target power are refused.

    Virtual Gears is not affiliated with or endorsed by Wahoo, Zwift, Shimano, SRAM
    or Campagnolo. These names only describe compatible hardware or gearing.

### Keywords (100 characters max, comma separated, no spaces)

    trainer,gears,shifting,cycling,indoor,bike,turbo,gearing,shifter,virtual,kickr,ride

### URLs

- Support URL: `https://sbroenne.github.io/VirtualGears/support/`
- Marketing URL: `https://sbroenne.github.io/VirtualGears/`
- Privacy Policy URL: `https://sbroenne.github.io/VirtualGears/PRIVACY/`

Support runs on the public GitHub repository: [Q&A discussions][supportqa] for
questions and [Issues][supportissues] for bugs. The support page linked above
routes users to the right one and answers the common problems first, so a
reviewer or a rider without a GitHub account still gets a useful page. Both
Issues and Discussions must stay enabled on the repository.

  [supportqa]: https://github.com/sbroenne/VirtualGears/discussions/categories/q-a
  [supportissues]: https://github.com/sbroenne/VirtualGears/issues

### Category and rating

- Primary category: **Health & Fitness**
- Secondary category: **Sports**
- Age rating: **4+** (with regional equivalents). For the current app, select
  **None** for content frequencies and **No** for the listed features, including
  Shared Location and Dating and Relationships. Leave Age Categories and
  Override as **Not Applicable**; this is not a Made for Kids app.

### Screenshots

Apple's required iPhone size changed (checked 8 November 2026): App Store
Connect now requires **iPhone with Dynamic Island (medium display)**, 1206 × 2622
or 1179 × 2556 (iPhone 17 Pro, iPhone 18 Pro). The 1320 × 2868 set in
`docs/screenshots/` is the optional large-display size. Both sets are kept:

- **Medium display (required):** `docs/app-store/iphone-medium/`, 1206 × 2622,
  captured on an iPhone 18 Pro simulator. Uploaded on 8 November 2026.
- **Large display (optional):** `docs/screenshots/`, 1320 × 2868, captured on an
  iPhone 17 Pro Max simulator. The two landscape images there are 2868 × 1320
  documentation views, not part of the upload set.

Both iPhone folders hold the same six scenes. Upload them in this order:

1. `riding.png` — the ride screen, which is what the app is for.
2. `setup.png` — required first-run setup for the physical chainrings and
   cassette.
3. `bike-setup.png` — the directly visible Zwift Cog/other single-sprocket
   choice and tooth count.
4. `parked-gear.png` — the exact quiet, reachable chain position the app
   recommends.
5. `gears.png` — the 24 virtual gears drawn as bars.
6. `headwind-control.png` — optional Automatic/Manual Headwind control with
   one-tap speeds.

Required iPad set: **13-inch iPad**. The matching portrait images under
`docs/app-store/ipad-13/` are 2064 × 2752 simulator captures:

1. `riding.png`
2. `setup.png`
3. `bike-setup.png`
4. `parked-gear.png`
5. `gears.png`
6. `headwind-control.png`

These assets prove the app-owned layout at App Store dimensions. They do not
prove Bluetooth behavior. All six were uploaded to the 13-inch iPad screenshot
set with build 19 after the physical iPad gate below passed.

iPhone Duo set (optional now): the same six scenes under
`docs/app-store/iphone-duo/` are 1398 × 2034 captures of the folded Duo's outer
screen on the iPhone Duo simulator. On the folded Duo, iOS shows the clock and
battery in a side column, which is why they sit to the right of the content.
Uploading them adds a "made for iPhone Duo" badge to the product page. Apple
will require Duo screenshots from April 2027 for apps built with the iOS 27.1
SDK or later. The inner (unfolded) screen, 2007 × 2853, has not been captured or
checked. Uploaded on 8 November 2026.

### Product page header and search image

App Store Connect now also accepts a custom product page header and a search
results image ("New Ways to Market Apps"). Neither is required; both are
uploaded for version 1.0 (8 November 2026) and live in
`docs/app-store/creative/`:

- `header.png`, **3840 × 1646** (21:9), the custom product page header. The
  app-icon blue background with the 24-bar gear ladder, the headline "Your
  KICKR has no gears. / Now it does." in the centre, and the gear-picker and
  ride screenshots either side.
- `search-result.png`, **3840 × 2560** (3:2), the search results image. The same
  background with the bike-setup, ride and gear-picker screenshots and no text,
  because App Store search crops the edges.

Both are built from the medium iPhone screenshots in `docs/app-store/iphone-medium/`.
They show only the app itself, with no Wahoo or Zwift logos and no claim of
affiliation. Regenerate them whenever those screenshots change. If the search
image is removed, the App Store falls back to the screenshots.

### App preview video

An optional 29-second app preview for the 6.9-inch iPhone slot, **886 × 1920**,
30 fps, H.264 with a silent stereo AAC track. It was made with HyperFrames
(HeyGen's HTML-to-video tool) from iPhone 18 Pro Max simulator footage driven by
a UI test: the mode choice, Demo Mode shifting, the ride screen, the
Zwift-compatible ride screen and the gear choices, with short captions and a
title card. Like the screenshots, it shows simulated app screens, not hardware
evidence, and has no Wahoo or Zwift logos. It is not committed; the video and
its HyperFrames project are kept outside the repository. It is separate from
the App Review recording in `DEMO_VIDEO.md`, which must be physical footage.

### Privacy answers ("App Privacy" section)

Answer **"No, we do not collect data from this app."** That is accurate: nothing is
collected and there is no networking code. This matches `PrivacyInfo.xcprivacy` in
the app.

## Stage 5 — Upload the build

Before changing `CURRENT_PROJECT_VERSION`, archiving or uploading:

1. Confirm `xcrun devicectl list devices` shows a physical iPad.
2. Install the development build on that iPad.
3. Connect to the physical KICKR, complete setup and advertise Virtual Gears to a
   riding app.
4. Start shifting, confirm easier and harder changes, stop shifting, and confirm
   the normal wheel circumference is restored without dropping the riding app.
5. If available, also connect the original Zwift Click and Headwind. Record
   exactly what was tested in `DEVELOPMENT.md`.

An iPad Air (`iPad14,10`, iPadOS 26.6.1) was connected by USB and paired on
25 August 2026. After Developer Mode was enabled, automatic provisioning
registered the device and the signed 1.0 (18) development build installed and
launched successfully. Physical XCTest still times out while enabling automation
mode. The corrected build physically found and selected the sole original Zwift
Click automatically on the startup screen. The same iPad then passed the complete
KICKR flow above, including connected Click shifts, normal wheel-size restoration
and riding-app continuity across Stop. The physical Bluetooth gate is complete;
simulator coverage remains the evidence for the automated layout matrix.

Build 19 was archived and uploaded successfully on 25 August 2026. App Store
Connect reported it as `Validated`, with minimum iOS 17.0, arm64 architecture and
device family `iPhone, iPad`. It was `Ready to Submit` in TestFlight, belonged to
the internal `Insiders` group, and was attached to App Store version 1.0. The
universal promotional text, description, review notes and six iPad screenshots
were saved live. At that point the version had not been submitted for review;
the released version now uses build 21.

Build 22 was archived and uploaded on 24 November 2026 as version 1.0.1.
It is a diagnostic build for investigating intermittent RealVelo/KICKR command
timeouts. The upload completed and entered processing. Group availability must
be confirmed after processing.

In Xcode:

1. Choose **Any iOS Device** as the destination (not a simulator).
2. Product → **Archive**.
3. When the Organizer opens: **Distribute App** → **App Store Connect** → **Upload**.
4. Accept the automatic signing offers.

The build appears in App Store Connect after processing. Attach it to the
version, then use **Add for Review** → **Submit** only when the release should be
sent to App Review.

## Stage 6 — The review notes (do not skip this)

The reviewer does not need a smart trainer to inspect the app, but App Review
still asked for a screen recording. Both matter.

This note block was saved live with build 19 after the physical iPad gate. It
answers, in order, the seven questions App Review asked when they rejected
1.0 (5) under Guideline 2.1:

    VIRTUAL GEARS - APP REVIEW NOTES

    WHAT THE APP DOES, AND FOR WHOM (point 3)
    Virtual Gears adds virtual shifting to a compatible direct-drive Wahoo KICKR. The rider can keep the existing trainer and cassette. An iPhone or iPad connects over Bluetooth to the trainer and to the riding app on a separate device. It applies the gear chosen in Zwift or another app that implements its trainer protocol, or supplies its own gear buttons and display for standard FTMS riding apps.

    HOW TO SET UP AND REACH THE MAIN FEATURES (point 4)
    No account, login, credentials or sample files are needed. No hardware is needed either.
    On the first screen, tap "Try Demo". A blue "Demo Mode - Simulated" notice confirms no trainer is connected and Bluetooth is not in use. Demo Mode gives you the production gear picker, the gear ladder, the large Easier and Harder controls, virtual and real-bike gearing, Settings, and simulated trainer, Click, Headwind and riding-app status. Tap "Exit Demo" to return to real trainer discovery. Demo Mode is in-memory only: it does not scan, advertise, connect or send Bluetooth commands, and it does not replace saved equipment.
    With hardware: wake the KICKR and complete the physical bike and parked-chain setup. New installs start with "Shift in Zwift or an app that implements the Zwift protocol". Connect to Virtual Gears as the trainer in Zwift, pair a Click there only if using one, tap Start Shifting here and shift in Zwift. For the on-device buttons select "Shift in Virtual Gears", reconnect the riding app, tap Start Shifting and tap Easier or Harder. No Click or Cog is required for that path. Stop shifting before switching modes.

    DEVICES AND SYSTEMS TESTED ON (point 2)
    Physically tested: iPhone 17 Pro, iOS 26.6; iPad Air (iPad14,10), iPadOS 26.6.1.
    Simulator-tested interface: iPad mini (A17 Pro) and iPad Pro 13-inch (M5), portrait and landscape; iPhone Duo outer screen (folded), portrait.
    Trainer: Wahoo KICKR V5. Accessories: original Zwift Click, Wahoo KICKR HEADWIND. Riding apps driven end to end: FulGaz on macOS and Windows, plus RealVelo and MyWhoosh on Windows.

    EXTERNAL SERVICES, TOOLS AND PLATFORMS (point 5)
    None. The app contains no networking code at all. There are no servers, accounts, analytics, adverts, tracking, payment processors, data providers or AI services. Everything happens on the device and over local Bluetooth. Nothing leaves the device.

    REGIONAL DIFFERENCES (point 6)
    None. The app behaves identically in every region. It has no region-specific features, content or pricing behaviour.

    REGULATION AND THIRD-PARTY MATERIAL (point 7)
    Not a regulated industry. This is exercise-equipment control, not a medical device, and the app makes no health or medical claims. It speaks the public Bluetooth SIG Fitness Machine Service (FTMS) standard, which requires no licence or credential. Wahoo, KICKR, HEADWIND, Zwift and the riding apps are named only to say which hardware and software the app works with. The app is not affiliated with, authorised by or endorsed by those companies, and contains none of their material.

    LIMITS WE STATE PLAINLY
    Shift in Virtual Gears supplies and displays its own gears over ordinary FTMS. Shifting inside the riding app requires that app to implement the Zwift trainer protocol. Tested in Zwift on a physical KICKR V5, separately from RealVelo on Windows on the V5. This is not an official Zwift affiliation or certification.
    Demo Mode shows the app's interface and local gearing behaviour. It is not a claim that simulated accessories prove physical compatibility.

    WHY BLUETOOTH BACKGROUND MODE
    A ride is a continuous Bluetooth session that has to survive an incoming call or a notification. Losing it mid-ride would disconnect the rider's trainer.

A screen recording is **required**, not optional. App Review asked for one
explicitly. `DEMO_VIDEO.md` has the shot list, what Apple demands of the
recording, and the reply to send with it.


## Likely rejection reasons, and what to say

| Reason | Response |
|---|---|
| "We were unable to review because we don't have the hardware" | Point to **Try Demo** on the first screen and repeat the review steps above. This did not prevent the 1.0 (5) rejection: App Review still required a screen recording made on a physical device. Send both. |
| Guideline 2.1, information needed | What happened to 1.0 (5). They wanted a screen recording plus six written answers. The answers are now in the Notes field; the recording is covered by `DEMO_VIDEO.md`. |
| Trademark concern over "KICKR" or "Wahoo" | The app name and subtitle contain no third-party brand. The description names the required hardware factually and states plainly that there is no affiliation, which is permitted. |
| Bluetooth background mode questioned | Answer as in the notes: the ride is a live session that must survive interruptions. |
| Safety of controlling exercise equipment | Gears rescale wheel circumference within the supported range. Terrain comes from the riding app. ERG power targets are refused in both modes. Applied ratios are reported only after trainer confirmation; Start is required and Stop restores normal wheel size. |

## Later versions

For each update, raise `MARKETING_VERSION` (1.0 → 1.1) and
`CURRENT_PROJECT_VERSION` in the Xcode target's Build Settings, then archive and
upload again. `CURRENT_PROJECT_VERSION` must increase on every single upload, even
a re-upload of the same version.

The current TestFlight build is 1.0 (20). Build 5 added the Demo Mode that shows
the wheel size and command bytes changing. Build 6 removed a wheel-size limit
that was never real: a physical KICKR V5 accepts every value the command can
express, so the app now states the range of riding-app wheel sizes it supports
instead of guessing at a trainer limit. It also stopped describing itself to
riders as starting a session, because it does not — it puts their gears on.
Build 7 mirrors an accepted Zwift Click press on the matching on-screen shift
button while keeping the gear number and haptic tied to trainer confirmation.
Build 8 restores the explicit Start Shifting step while making the transparent
trainer proxy available as soon as the KICKR is ready, and keeps every configured
equipment status visible on the shifting screen.

Build 1.0 (10) was uploaded to TestFlight on 15 August 2026. Build 9 was never
uploaded, so build 10 carries everything since build 8. It fixes the case where a
riding
app waiting to connect replaced the KICKR, Click and fan statuses; each connection
now keeps its own status. It also adds adaptive status layout for
Accessibility Dynamic Type, clearer startup/status/gear/demo wording, and
deterministic UI coverage for failure, reconnect, waiting, low-battery,
pending-shift and physical-press states. It moves the ride status out of the
title bar, where it was squeezed until only a wordless warning icon remained, to
a legible line beside the gear, and gives the stop confirmation a visible Cancel
so a rider is never shown a destructive choice with no way out. The ride screen
was then reworked around what only it can show: the position rail fills in the
gears already ridden through so a position can be seen instead of counted, the
line under the gear became a caption rather than a rival to it, easier and harder
are told apart by weight as well as by symbol, every equipment status sits on one
row, and a low Click battery is drawn as a warning. Settings stopped saying
"Zwift Click" twice in one row, the gears row leads with the gears chosen rather
than a count of them, cassettes that share a name are told apart by their cog
count, and retrying a failed start says "Try Again".

Every change in build 10 was made against the simulator. The gear rail, shift
button weighting, one-row status footer and battery warning have not yet been
checked on a physical KICKR while riding.

Build 1.0 (11) was uploaded to TestFlight on 16 August 2026. It fixes the two
problems found while riding build 10: the chain-position reminder now stays in a
fixed position across every startup state, and Demo Mode's shift buttons use the
same easier/harder weighting as the real controls.

Build 11 also separates the transparent trainer proxy from virtual shifting.
Virtual Gears appears as a trainer as soon as the KICKR is ready; **Start
Shifting** applies the gears and **Stop Shifting** removes them without ending
the riding app's ride. A saved normal wheel circumference supplies the fallback
when the riding app sends none. Cycling Power Service adds the power and cadence
path MyWhoosh actually reads. FulGaz on Windows is supported by the
hardware-proven combination of advertising FTMS and Cycling Power together and
making both live measurements readable and notifiable. The iPhone stays awake
while the trainer proxy is available so computer riding apps can discover it
before connecting.

Build 1.0 (14) was uploaded to TestFlight on 18 August 2026. It adds the setup
guide, custom virtual-gear ladders, exact normal wheel-circumference entry, and
separate physical cassette or single-sprocket setup. It also includes defensive
Bluetooth recovery and the first complete designed-state UX matrix.

Build 1.0 (15) was uploaded to TestFlight on 20 August 2026. It makes first-time
setup beginner-friendly with three paths: choose a groupset, enter the bike's
parts, or use standard virtual gears. Every path records whether the bike uses a
cassette, Zwift Cog, or another 9–30T single sprocket. Settings now presents one
ordered **Finish setup** action, and changing simulated gears refreshes the
parked-gear recommendation instead of preserving an unsafe chain position. This
build includes refreshed public screenshots and 67 maintained app-owned UX
states.

Build 1.0 (16) was uploaded to TestFlight on 21 August 2026. It replaces that
three-path guide with a required physical-bike-first flow: bike parts, then
parked chain position. Standard 24 is selected automatically. Wheel
circumference moves to optional Settings shortcuts with a 2105 mm default, and
the maintained UX contract contains 65 app-owned states.

Build 1.0 (17) was uploaded to TestFlight on 21 August 2026. It removes the
white panels behind the setup wizard's main actions, groups physical chainring
choices into numerically ordered one-ring and two-ring lists, and removes the
redundant parked-chain reminder from the startup screen.

Physical testing of build 17 found that a newly discovered sole Zwift Click
could remain on "Found one. Checking for others..." because the Settings view
could miss the moment Bluetooth scanning began and therefore never start its
eight-second selection window. Startup also waited for Click and Headwind
discovery together, so one accessory failing to start scanning could delay the
other. Build 1.0 (18) was uploaded to TestFlight on 21 August 2026. It gives each
accessory its own discovery window and uses
the trainer's existing rule: one result is saved and connected automatically;
more than one requires a choice. Settings ties its window to the scan generation
itself, and a UI regression test waits for one discovered Click to become the
saved Click. The corrected development build was physically checked on the
iPhone 17 Pro with the original Click that exposed the regression. Build 17
should not be submitted for App Review; use build 18.

Build 19 makes the target universal for iPhone and iPad while
keeping iOS/iPadOS 17 as the minimum. It adds all four iPad orientations without
requiring full screen, caps ride controls at deliberate iPad sizes, and runs the
UI suite on iPhone 17 Pro, iPad mini and iPad Pro 13-inch simulators. The
physical iPad gate above passed before build 19 was uploaded. Its universal
description and screenshots were saved live in the editable App Store version.

Build 20, uploaded on 8 November 2026, adds the second shifting mode, "Shift
with Zwift or a compatible app", in which a Zwift-protocol riding app sends the
gear changes. It also fixes the layout on the folded iPhone Duo's outer screen.
It replaced build 19 on App Store version 1.0 and was made available to the
`Insiders` TestFlight group. The released version 1.0 now uses build 21.

Uploading without opening Xcode:

```sh
xcodebuild -project VirtualGears.xcodeproj -scheme VirtualGears \
  -configuration Release -destination 'generic/platform=iOS' \
  -archivePath /tmp/VG.xcarchive archive
xcodebuild -exportArchive -archivePath /tmp/VG.xcarchive \
  -exportOptionsPlist TestFlightExportOptions.plist -exportPath /tmp/VGexport
```

The export options plist needs `destination: upload` and
`method: app-store-connect`. Signing is automatic and uses the Apple ID already
signed in to Xcode.
