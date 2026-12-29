# Developing Virtual Gears

This document covers building, testing and working on the source, including the
physical hardware measurements behind it. Rider instructions live in the
[README](README.md) and on the
[Virtual Gears website](https://sbroenne.github.io/VirtualGears/).

## Requirements

- macOS
- Xcode 26 or later
- Swift 6
- An iPhone or iPad running iOS/iPadOS 17 or later for Bluetooth and trainer testing

The simulator can build and display the app, but it cannot prove Bluetooth
behavior with a trainer, controller or fan.

The app target and UI-test target are universal (`TARGETED_DEVICE_FAMILY =
"1,2"`). iPad supports portrait, upside-down portrait and both landscape
orientations without requiring full screen, so normal full screen, Split View
and Stage Manager remain available.

The in-app Demo Mode is intentionally simulator-safe. `DemoRideState` contains
only a drivetrain and selected gear, while its `ConfigurationStore` has no
`UserDefaults` backing. Entering the demo stops discovery and the app suppresses
foreground reconnect and interrupted-ride reset work until the demo is closed.
The demo therefore checks product navigation and local gear behavior only; it
does not add any physical-hardware evidence.

Build 1.0 (17) exposed a real-device discovery regression on 2026-08-21: Settings
found one original Zwift Click but remained on "Checking for others" and never
saved it, so the Ready to shift screen correctly had no configured Click status
to show. The discovery deadline had been owned by a SwiftUI change callback that
could miss scanning starting during first appearance. The fix at the time
tracked both the scan generation and scanning state, including scans already
underway when the view appeared. Startup began looking for the Click and
Headwind independently, connecting a single result without guessing between
multiple devices. The corrected development build was installed over USB on the same
iPhone 17 Pro that exposed the regression; after waking the original Click with
a button press, it was saved, connected automatically and appeared in the app.

## Build and test

### Two shifting modes

New installs start in `.zwiftCompatible`. An explicit stored mode wins. Older saved setups without a mode, unreadable configuration records, and equipment or recovery settings without a configuration use `.independent`. A pre-update install that never saved any app state cannot be distinguished from a fresh install. Demo stays independent and never writes real setup.
Shift in Zwift publishes an additional trainer service with notify
(`0002`), write (`0003`) and indicate (`0004`) characteristics under
`00000001-19CA-4651-86E5-FA29DCDD09D1`. This UUID is also advertised in the
Zwift option, alongside FTMS and Cycling Power, so a scanner can identify the
protocol before connecting. The other mode still advertises FTMS and Cycling
Power only; iOS cannot publish arbitrary manufacturer data. Virtual
Gears retains its own name and does not impersonate a KICKR CORE or copy a
serial number.

`ZwiftTrainerProtocol` is an independently written, bounded protobuf/varint
codec. Public wire-format facts from
[QZ's trainer schema](https://github.com/cagnulein/qdomyos-zwift/blob/master/src/devices/zwifthubbike/Zwift%20hub.proto)
and [iOS peripheral implementation](https://github.com/cagnulein/qdomyos-zwift/blob/master/src/ios/virtualbike_zwift.swift)
informed it. No GPL implementation or generated code is included.

Start remains explicit. Ratios arriving before Start are staged; queries and
replies do not claim they were applied. Active app ratios scale the normal
circumference by `requested ratio / parked ratio`, are bounded by the existing
scaling window and are reported at the actual confirmed command precision.
The recovery baseline is saved before app-ratio writes. Stop waits for in-flight
commands, restores the baseline and leaves the riding app's connection intact.
Mode publication changes invalidate queued subscription generations.

Zwift simulation fields are merged across partial updates and translated to
FTMS units with checked numeric conversions. ERG power targets are refused in
both modes: FTMS Set Target Power returns "op code not supported", and a Zwift
power target is ignored and logged (a command carrying only a power target is
rejected).
The Click stays disconnected here; its saved identity is retained for
Shift in Virtual Gears. The mode and physical gear cannot be changed on the live
Zwift-compatible ride screen.

### Zwift-style shifting test in RealVelo

Existing RealVelo FTMS evidence is for Shift with Virtual Gears only.
The new mode was accepted after this physical check:

1. Install this branch's signed development build on the connected iPhone 17 Pro.
2. Cover Shift with Virtual Gears regressions with the core and simulator tests;
   retain the existing physical evidence rather than repeat the hardware test.
3. Choose Shift in Zwift on the start screen and confirm its parked-gear advice.
4. In RealVelo, reconnect Virtual Gears as the trainer and pair the Click there.
5. Confirm RealVelo offers virtual shifting and shifting is visible after Start.
6. Disconnect and reconnect the trainer in RealVelo; confirm virtual shifting
   is offered again.

Wheel-size writes, confirmation and Stop restoration use the same trainer path
as Shift with Virtual Gears, which already has physical evidence. Pre-Start
staging happens inside the app and is covered by core tests. These are not
repeated on hardware.

**Separate Zwift evidence:** the developer confirmed that virtual shifting in Zwift works on a physical KICKR V5. The Zwift host platform, controller, firmware and build were not recorded. Do not infer those details from the RealVelo run below.

**Separate ROUVY evidence:** on 19 December 2026 the developer reported testing both Shift in Zwift and Shift in Virtual Gears (classic). No per-mode results, trainer, host platform or Click pairing details were recorded.

On 7 November 2026, the branch build was installed on an iPhone 17 Pro running
iOS 27.2. The rider reported that RealVelo connected and offered virtual
shifting. Ratio application, pre-Start gating, Stop restoration, terrain and ERG
have not yet been checked. Testing was paused to move mode selection onto the
start screen; discovery alone does not satisfy the hardware gate.

Later that day, after selecting the Zwift option and reconnecting, the rider
reported RealVelo's "trainer does not support virtual shifting" rejection.
The phone's saved configuration confirmed `zwiftCompatible`. The original build
published the Zwift service but omitted it from advertising. The corrected
build advertises that UUID too; whether this resolves RealVelo's rejection
remains unverified. Device OS-log collection was blocked by the Mac's root
permission requirement, so no RealVelo handshake trace has been captured yet.

The advertisement-only correction did not resolve the rejection. A second QZ
comparison included its current `characteristicwriteprocessor0003.cpp`, not just
the iOS implementation. QZ includes length-delimited device-information field 8
with bytes `08 01 10 14`; our initial reply omitted it. The corrected codec
includes that observed field while retaining Virtual Gears' own identity.
Its meaning is not documented in the public schema, and RealVelo compatibility
is still unverified. QZ also emits diagnostic-text notifications and differs in
its riding-data acknowledgements; these are not yet established requirements.

Development builds keep a bounded local `Documents/zwift-handshake.log` of the
last 128 publication, subscription, read and Zwift command/reply events. It
omits central identifiers and measured telemetry and is absent from release
builds. Retrieve it with `devicectl device copy from` for this app's data
container after reproducing a connection failure.

The captured RealVelo trace shows subscriptions to both Zwift channels followed
by `52 69 64 65 4F 6E 02 04` (`RideOn 02 04`). The decoder accepted only
`RideOn 02` and returned ATT result 6 (request not supported), preventing
negotiation before any device-information query. QZ matches the greeting's
prefix. The decoder now accepts this observed RealVelo variant and uses the
existing `RideOn 02 00` response, with regression coverage. End-to-end acceptance
still requires a new RealVelo connection and the remaining physical checks.

After installing the greeting fix, the rider confirmed that RealVelo offered
virtual shifting. The phone trace subsequently recorded combined simulation
and physical-ratio commands, successful ATT writes, and ratio replies including
`CC 3A` (0.75), `FC 43` (0.87), `AC 4D` (0.99), `DC 56` (1.11) and
`8C 60` (1.23). This verifies protocol recognition and command/reply exchange,
not yet the rider-observed resistance, pre-Start behavior, Stop restoration,
ERG or reconnect acceptance checks. Bike/rider weights in those commands remain
unforwarded; the KICKR retains its configured weight.

On 8 November 2026, the rider confirmed, "i can see that it is shifting,"
while testing RealVelo with the corrected build. This adds rider-observed
shifting to the command/reply evidence, satisfying steps 1-5. ERG pass-through
was removed from this mode on the same day, so no ERG hardware check is
required.

The rider later reported that the remaining hardware checks, including the
reconnect in step 6, had been completed on the KICKR V5. No separate trace was
captured for the reconnect; the evidence is the rider's report. The check is
therefore passed for RealVelo on Windows only.

Run the hardware-independent test suite:

```bash
swift test --enable-code-coverage
```

CI requires at least 90% line coverage for `Sources/VirtualGearsCore`, excluding
tests and hardware investigation tools.

Run the simulator UI regression suite:

```bash
xcodebuild test \
  -project VirtualGears.xcodeproj \
  -scheme VirtualGears \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' \
  -parallel-testing-enabled NO
```

Normal CI runs the full suite only on the iPhone:

```bash
xcodebuild test \
  -project VirtualGears.xcodeproj \
  -scheme VirtualGears \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' \
  -parallel-testing-enabled NO
```

The app still supports iPad, but normal PR and `main` runs do not repeat the
same behavior suite there. Enable the `run_ipad_ui` input when manually running
the GitHub Actions workflow for a release or iPad-specific change. The compact
iPad then runs the ready/ride/rotation check plus the dense setup and Settings
journeys; the large iPad runs only the ready/ride/rotation check:

```bash
xcodebuild test \
  -project VirtualGears.xcodeproj \
  -scheme VirtualGears \
  -destination 'platform=iOS Simulator,name=iPad mini (A17 Pro)' \
  -parallel-testing-enabled NO \
  -only-testing:VirtualGearsUITests/VirtualGearsUITests/testIPadReadyAndRideFlowsRemainUsableAcrossOrientations \
  -only-testing:VirtualGearsUITests/VirtualGearsUITests/testUXCoverageSetupWizardStates \
  -only-testing:VirtualGearsUITests/VirtualGearsUITests/testUXCoverageSettingsAndEquipmentStates

xcodebuild test \
  -project VirtualGears.xcodeproj \
  -scheme VirtualGears \
  -destination 'platform=iOS Simulator,name=iPad Pro 13-inch (M5)' \
  -parallel-testing-enabled NO \
  -only-testing:VirtualGearsUITests/VirtualGearsUITests/testIPadReadyAndRideFlowsRemainUsableAcrossOrientations
```

Run the same suite on the folded iPhone Duo simulator (Xcode with the iOS 27.2
simulator runtime). Its outer screen is 466 × 678 points and stays portrait, so
the tests skip landscape checks there and scroll short lists into view:

```bash
xcodebuild test \
  -project VirtualGears.xcodeproj \
  -scheme VirtualGears \
  -destination 'platform=iOS Simulator,name=iPhone Duo' \
  -parallel-testing-enabled NO
```

On 8 November 2026 the full suite passed on iPhone Duo (folded), iPhone 18 Pro,
iPad mini (A20 Pro) and iPad Pro 13-inch (M5) simulators. The Duo's unfolded
inner screen has not been checked.

Run the dense setup and Settings journeys on the smaller supported simulator:

```bash
xcodebuild test \
  -project VirtualGears.xcodeproj \
  -scheme VirtualGears \
  -destination 'platform=iOS Simulator,name=iPhone 17e' \
  -parallel-testing-enabled NO \
  -only-testing:VirtualGearsUITests/VirtualGearsUITests/testUXCoverageSetupWizardStates \
  -only-testing:VirtualGearsUITests/VirtualGearsUITests/testUXCoverageSettingsAndEquipmentStates
```

`VirtualGearsUITests` launches deterministic debug fixtures rather than pretending
the simulator has Bluetooth hardware. `DesignedUXState` is the maintained
coverage contract: it lists every intentionally designed, app-owned screen,
modal, loading state, warning, error and recovery state. The journey tests cover
all 75 entries and retain a stable `UX-...` screenshot for each one. The
completeness test fails if a state is not assigned to an executable journey.

The matrix includes the setup guide, startup, ride, Settings, every equipment
destination, virtual and physical gearing, Headwind and Demo Mode. It also
includes Accessibility Dynamic Type for the wizard, Settings and ride;
landscape ride and Headwind layouts; dark-mode ride and Headwind controls; and
the dense wizard and Settings journeys on the smaller iPhone 17e. CI runs the
full behavior suite once on an iPhone. The iPad mini runs the dense setup and
Settings journeys plus the iPad-specific ready/ride checks; the 13-inch iPad
runs only the large-layout ready/ride, landscape and upside-down assertions.
Assertions
check the state-specific message and action, plus important layout and visual
invariants. Whole-screen pixel comparisons are deliberately avoided; pixel
sampling is used only when XCTest cannot expose a meaningful property such as
button emphasis.

To add or change a user-visible state:

1. Add a debug-only `ScreenshotFixture` launch route that stages the real
   production view and model. Do not build a visual copy for the test.
2. Add the state to `DesignedUXState` and assign it to a journey in
   `uxCoverageManifest`.
3. In that journey, launch or navigate to the state, assert its defining message
   and available recovery action, then call `capture(_:)`.
4. Add an accessibility identifier only when the existing label is unstable or
   SwiftUI combines several children into one element.
5. Run the manifest test and all `testUXCoverage...` journeys. A state is not
   covered until its named screenshot is attached to a passing result.

OS-owned permission sheets and real Bluetooth timing are outside this simulator
matrix. Every response Virtual Gears owns after those events is still represented.
Protocol behavior and equipment lifecycle remain covered by the package tests and
physical-hardware evidence.

Open the app project:

```bash
open VirtualGears.xcodeproj
```

Select the `VirtualGears` scheme. To run on a physical iPhone or iPad:

1. Sign in to Xcode with the Apple ID used for device development.
2. Select the `VirtualGears` target.
3. Open **Signing & Capabilities** and choose the development team.
4. Select the physical device as the run destination.
5. Run the app.

CI performs the same package tests, builds the universal app for the iOS
simulator without code signing, and runs UI tests on iPhone 17 Pro, iPad mini
and iPad Pro 13-inch.

## Repository layout

| Path | Purpose |
|---|---|
| `Sources/VirtualGearsCore` | Gear calculations, trainer commands, proxy/shifting coordination and other hardware-independent logic |
| `VirtualGearsProduct` | SwiftUI screens and the real Bluetooth services |
| `Tests/VirtualGearsCoreTests` | Hardware-independent unit, proxy and shifting-lifecycle tests |
| `VirtualGearsUITests` | Simulator UI, navigation, accessibility and layout regression tests |
| `Tools` | macOS tools for inspecting the KICKR, Zwift Click and advertised trainer name |
| `docs` | MkDocs website, screenshots and hardware findings |
| `VirtualGears.xcodeproj` | Universal iPhone and iPad app project |

`DemoRideStateTests` cover the simulated gear ladder and drivetrain changes.
Bluetooth safety still depends on keeping Demo Mode outside `ProxyCoordinator`
and the CoreBluetooth services; do not replace its local state with staged
production services.

## Native iPad check

This passed once, before the first universal build, and is not repeated for
every release. iPhone and iPad share the Bluetooth and shifting code, so repeat
it only for an iPad-specific change.

Simulator coverage verifies app-owned layout and navigation at compact iPhone
widths and regular full-screen iPad widths. The same geometry-driven layout is
used when an iPad window becomes compact, but Split View and Stage Manager still
need a physical iPad when that behavior changes. CoreBluetooth changes need a
physical iPhone or iPad.

On 25 August 2026 the iPad was connected by USB and paired successfully:

```text
xcrun devicectl list devices
iPad Air (2) — iPad14,10 — iPadOS 26.6.1 (23G83)
UDID 00008112-001C381E3441A01E — wired — available (paired)
```

Developer Mode was enabled, and automatic provisioning registered the iPad.
The signed development build was then built, installed and launched successfully
with bundle identifier `com.sbroenne.VirtualGears`. `devicectl` confirmed the app
was running in the foreground on the unlocked iPad at its native 2732×2048
display resolution.

```text
Virtual Gears 1.0 (18) — com.sbroenne.VirtualGears — installed
/private/var/containers/Bundle/Application/.../VirtualGears.app/VirtualGears
```

Physical XCTest automation was attempted twice, including a single test, but
the runner timed out after 60 seconds while enabling automation mode. Launch is
therefore physically verified while app-owned layouts and multitasking remain
covered by the simulator matrix rather than physical XCTest.

The first physical Click discovery attempt found the original Click but remained
on "Found one. Checking for others…" after the search window. A direct Mac probe
then found the same Click at -59 dBm, connected, reported a 100% battery and read
its button presses, ruling out a sleeping or unavailable accessory. The fix
at the time used a timer so view updates couldn't discard the deadline.
The single-candidate regression passed on iPhone and iPad simulators.
The corrected build was installed on the iPad on 25 August 2026;
after the Click was woken, the startup screen found and selected the sole
original Click automatically. Physical sole-device discovery is therefore
validated.

The November change to connect the first Click immediately avoided waiting
eight seconds, but could select the wrong remote. Startup and Settings
(including switching a saved Click) now search for up to eight seconds for
the first Click, then allow 1.5 seconds for others, even on a late first sighting.
`ClickCentralService` owns the deadline so opening Settings during startup
doesn't create a second timer or restart the search.
Repeated advertisements from one Bluetooth ID don't restart the timer. One
ID connects automatically; with several, the rider chooses in Settings or
identifies a same-name Click by pressing a button. Reconnecting a saved
Click, the pairing protocol and the KICKR and HEADWIND search windows are
unchanged. The one-Click, same-name and replacement cases passed on iPhone
and iPad simulators.

On 19 December 2026, an iPhone 17 Pro running iOS 27.3 with the local
development build from `b9ba23e` connected automatically to one original
Zwift Click. Tapping **Switch to another Zwift Click** started a fresh
search and found that same Click again. The rider did not observe the
intermediate checking message. The exact delay was not measured on the
phone, and no second physical Click was available.

The KICKR V5 is the only physically verified trainer. Discovery no longer
rejects other KICKRs by name. An advertised name is not evidence that a
trainer accepts wheel-size commands. The service and characteristic checks,
command confirmations and wheel-size restoration still apply.

Startup and Settings share `EquipmentRows`. During an interrupted wheel-size
reset, both entry points lock trainer selection but leave the Headwind and
independent-mode Click accessible. `-shotRestoring` stages this state using
the isolated screenshot defaults, not a real interrupted ride.

The complete required Bluetooth gate was then checked manually on the same iPad
Air with the physically validated KICKR V5 and original Zwift Click: KICKR
discovery and connection, FTMS advertising to a riding app, Start Shifting,
confirmed easier and harder shifts including Click input, Stop Shifting, normal
wheel-circumference restoration and an uninterrupted riding-app connection all
worked. The Headwind path was not repeated on iPad; its existing physical iPhone
evidence remains the supported claim. With this evidence recorded, build 19 is
the first universal build eligible for TestFlight upload.

The proxy and shifting have deliberately separate lifecycles. Once the saved
KICKR is ready, `ProxyCoordinator.makeProxyAvailable()` publishes the FTMS
trainer and transparently forwards data and supported commands. `startShifting`
adds the virtual gear; `stopShifting` restores the configured normal wheel size,
or the latest size supplied by the riding app, without removing the FTMS service.
Only a full shutdown removes that service. Tests cover advertising before the
first Start, command forwarding while shifting is off and keeping the riding app
connected across Stop.

`AppConfiguration.normalWheelCircumferenceMillimeters` is optional on disk so
configurations saved by older builds still decode. Its effective value defaults
to 2105 mm (700×25 road) and accepts 1800–2400 mm. A standard wheel-size command from the
riding app always takes precedence.

## Documentation website

Install the pinned dependencies and start the local site:

```bash
python3 -m pip install -r docs/requirements.txt
mkdocs serve
```

Build it with the same strict checks used by CI:

```bash
mkdocs build --strict
```

## Hardware measurements and tools

Close Virtual Gears on the iPhone before connecting a Mac tool. The trainer and
Zwift Click accept limited simultaneous Bluetooth connections.

Some of what follows is a historical record rather than a procedure. Before the
proxy existed, the trainer and controller were proven with a scratch diagnostic
app. The shipping app now performs those conversations and keeps its own
diagnostic log. The Mac tools under `Tools/` remain runnable.

## What the KICKR V5 range validation found

This was run once with the diagnostic app, on a quiet trainer that nothing else
was connected to. The app unlocked the KICKR, confirmed the fixed 2070 mm
neutral value, and then worked through ten wheel sizes one at a time, restoring
2070 mm between each one and never sending another command when the Bluetooth
write state was uncertain.

All ten were confirmed by the trainer. The sequence covered the previously
tested range and a 4800 mm upper safety margin.

A second run covered the easy end of the ladder, which the first did not reach:
517.5, 525, 550, 575, 600, 625 and 647 mm. The trainer confirmed every one, in
60 to 180 ms, resetting to 2070 mm between each and again at the end. The full
output is in the [archived sweep](https://github.com/sbroenne/VirtualGears/blob/58f665ee0cd5d72af5ce0f4cc3094f9a363db804/docs/kickr-wheel-size-sweep.log), and the run can be repeated with
`Tools/KickrProbe/run.sh sweep`.

Between the two runs, both ends of the 517.5–4735.1 mm span the 24 virtual gears
need at a 2070 mm baseline have been confirmed on hardware.

A third run closed a gap the first two left: `TrainerSafety` declared an
operating range starting at 500 mm, but nothing below 517.5 mm had ever been
sent to a trainer. Eight values from 500 mm to 517.5 mm in 2.5 mm steps were all
confirmed, in 58 to 181 ms, with the reference reset between each and again at
the end. See the [low-end sweep](https://github.com/sbroenne/VirtualGears/blob/58f665ee0cd5d72af5ce0f4cc3094f9a363db804/docs/kickr-wheel-size-sweep-low-end.log).

Two further runs pushed the top to 5350 mm and then covered both ends at once,
425 to 500 mm and 5350 to 5525 mm. Every value was confirmed. They are in
the [FulGaz sweep](https://github.com/sbroenne/VirtualGears/blob/58f665ee0cd5d72af5ce0f4cc3094f9a363db804/docs/kickr-wheel-size-sweep-fulgaz.log) and
the [full-window sweep](https://github.com/sbroenne/VirtualGears/blob/58f665ee0cd5d72af5ce0f4cc3094f9a363db804/docs/kickr-wheel-size-sweep-full-window.log).

### The range these runs were measuring did not exist

All of this was chasing a limit the trainer does not have.

An earlier boundary probe had already shown the KICKR V5 acknowledging values
from **0.1 mm to 6553.5 mm** — the entire span the command can express. That
result was never written into the code or the docs, so the app went on carrying
a narrow range described as what the trainer had been "proven to accept", and
went on being widened one refused wheel at a time.

Worse, that number was doing a second job nobody had noticed. The 24 gears are
positioned inside it, so its width silently decided which wheel sizes a riding
app was allowed to set. That is why every widening was triggered by a real rider
or a real app hitting a refusal.

Both jobs are now separated and stated outright. `TrainerSafety` declares the
wheel sizes Virtual Gears supports — 1800 mm to 2400 mm — and a test walks every
tenth of a millimetre of that window checking all 24 gears build. The only limit
left on the trainer side is the one that is real: 6553.5 mm is the largest wheel
size the command can carry. The starting gear was pinned at the same time, after
changing the range was found to move the shipped gears and make the easiest one
13% harder.

The same ground can be covered today from a Mac with `Tools/KickrProbe`, which
also restores 2070 mm before it exits, including after a failure. Whatever is
used, reconnect before riding so the 2070 mm baseline is set first.

## What a KICKR V5 puts in its advertisement

Measured on a woken KICKR V5 from this Mac, reading only - nothing was
connected to and nothing was written.

    FOUND "Wahoo KICKR 2A93" -73dBm services=[1818,1826] connectable=true

So the trainer names both Cycling Power (1818) and Fitness Machine (1826)
before anything connects to it, and a scan filtered on those two finds it every
time.

The app scans for those two services rather than looking at every Bluetooth
device in range. A trainer only has to name one of them to be found, because
Bluetooth matches any entry in the list rather than all of them - so a trainer
would have to name neither to be missed, and such a trainer could not be found
by Zwift or FulGaz either. That is stronger evidence than the measurement
above: every riding app discovers trainers this way.

## What the original Zwift Click proof found

This proof was independent of the KICKR and sent no trainer commands. Starting
from displayed gear 6, each tap of `+` and `-` moved exactly one gear and played
the single-shift sound. Holding a button kept the display moving while held and
stopped on release without adding gears afterwards. The repeat ran on a fixed
timer: half a second of hold before it started, then a gear every 300 ms,
whatever anything else was doing. Duplicate packets caused no extra shifts,
pressing both buttons did nothing, and a disconnect and reconnect changed none
of it.

The shipping app no longer repeats on a timer: holding a button asks for the
next gear only once the trainer has confirmed the last one, so a slow trainer
simply sweeps more slowly. That is a recent change and has not yet been
confirmed on a real ride.

`Tools/ClickTrace` below is the Mac equivalent, and it sees more than the app
ever could.

### Click buttons are not Zwift-native shifting

Virtual Gears reads button messages from an original Zwift Click and turns those
presses into Virtual Gears gear changes. The Click is an input device; those
button messages are not a virtual-shifting protocol and do not make the trainer
compatible with Zwift's native gear system.

Zwift-native shifting requires communication between the riding app and a
compatible trainer. Virtual Gears does not implement or emulate that proprietary
trainer-side communication. Wahoo says the KICKR V5 cannot support the required
"Zwift protocol":

<https://support.wahoofitness.com/hc/en-us/articles/16865097915666-Virtual-shifting-with-Wahoo-smart-trainers>

As of 7 August 2026, no public specification or working open-source
implementation was found for that trainer-side communication. Future
investigation therefore starts with hardware evidence, not guessed code: a
supported newer trainer, a Zwift or Rouvy native-shifting session, and a BLE
capture that identifies what the riding app and trainer exchange. Until then,
native Zwift support is explicitly out of scope.

## Recording what a Zwift Click really sends

`Tools/ClickTrace` connects a Mac straight to a Click and prints every packet
with the gap since the previous one. Nothing is interpreted, so it answers
questions the app's own logs cannot: by the time the app logs a shift, the press
has already been turned into one.

```bash
./Tools/ClickTrace/run.sh
```

Close Virtual Gears on the iPhone first. The Click accepts one connection at a
time, so the phone and the Mac cannot both hold it. Wake the Click by pressing a
button, then allow the Bluetooth prompt the first time.

The tool is wrapped in a small signed app bundle and launched with `open`,
because macOS judges Bluetooth permission by the program that started the
process. Run straight from a terminal, the terminal is judged, and it never
declared that it wants Bluetooth, so the tool is killed the moment it asks.
Output therefore goes to `/tmp/click-trace.log`, which the script tails.

The [original Click button trace](https://github.com/sbroenne/VirtualGears/blob/58f665ee0cd5d72af5ce0f4cc3094f9a363db804/docs/zwift-click-button-trace.log) was recorded this way. What it shows:

- This Click advertised only the generic name `Zwift Click`; a unique suffix is
  not guaranteed. Button state is available only after connection, not in the
  advertisement. The duplicate-name setup flow therefore tries candidates one
  at a time and confirms the one whose connected stream reports the rider's
  press.
- The Click streams its button state every 90-120 ms for about 1.3 seconds after
  anything changes, then goes quiet. It does not send an event per press.
- A button reads `0` when pressed and `1` when released.
- A firm press, of the kind used on the bike, lasts about 210 ms. Presses are
  clean: one press and one release each, with no bounce.
- A packet of `19 10 64` arrives every five seconds regardless of the buttons.
  It is the Click reporting its battery: the last byte is a percentage, so
  `64` in hex is 100%. Two independent projects that reverse-engineered these
  controllers, qdomyos-zwift and ajchellew/zwiftplay, both name message type 25
  the battery level message, which matched what the trace showed. The app uses
  this to keep the battery reading current while riding, because the standard
  Bluetooth battery reading is only reliable once, when the Click connects.

That recording is why holding a button now asks for the next gear only once the
trainer has confirmed the last one. Repeats used to be sent on a fixed 300 ms
timer that never waited for the trainer, so a hold could queue gears that kept
arriving after the rider let go.

## Measuring how the trainer itself responds

`Tools/KickrProbe` is a small Mac tool that connects straight to the trainer and
measures two things the app's own logs cannot show:

- how long the trainer takes to confirm a gear change, and
- whether the trainer takes control away when it is told to stop.

It shifts through real gears using the same gear engine the app uses, and it
always puts the wheel size back to 2070 mm before it exits, including after a
failure.

```bash
./Tools/KickrProbe/run.sh
```

Close the iPhone app first and wake the trainer by turning the pedals. A KICKR
accepts only one controlling connection, and the iPhone advertises itself as a
fitness machine too, so the tool picks the trainer by name.

To reproduce the RealVelo command pattern without the riding app, send a
sustained stream of FTMS terrain updates with occasional Wahoo gear changes:

```bash
./Tools/KickrProbe/run.sh terrain-stress 120
```

The number is the count of updates. The default is 120. This is a physical
trainer stress check, not proof of the iPhone proxy's behaviour; it tests
whether the KICKR itself drops or delays the same command pattern.

### What a Wahoo KICKR 2A93 measured

Idle, with no riding app connected and nobody pedalling, eight consecutive gear
changes were confirmed in 59 to 238 ms, averaging 138 ms. So on an otherwise
quiet connection the old 300 ms repeat was *not* outrunning the trainer, and the
overshoot a rider sees must also owe something to a busier connection during a
real ride. Waiting for confirmation removes the question entirely: it cannot ask
for a gear the trainer has not yet applied, whatever the connection is doing.

The trainer also kept control through an FTMS Stop: a Wahoo write immediately
afterwards was still accepted. Refusing to re-take control during a stop is
therefore precautionary on this trainer rather than a fix for something it does.

### Why Virtual Gears uses Wahoo's command and not the standard one

The Bluetooth fitness-machine standard has a wheel-size command of its own
(opcode `0x12`, in tenths of a millimetre). Virtual Gears does not use it on the
trainer. This mode asks the trainer directly:

```bash
./Tools/KickrProbe/run.sh features
```

It reads what the trainer advertises, sends the standard wheel-size command at
the neutral value, and then sends a command the trainer never advertised, to see
whether a "yes" from this trainer means anything at all.

On a Wahoo KICKR 2A93 the answer was that it does not:

| Question | Answer |
| --- | --- |
| Feature bits | `03 40 00 00 0C 60 00 00` |
| Advertises wheel size? | Yes |
| Standard wheel-size command | Accepted (`80 12 01`) |
| Announced the change afterwards? | No |
| A command it never advertised | **Also accepted** (`80 14 01`) |

The last row is the important one. The trainer answered "success" to a target
cadence it does not claim to support, so its acceptance of the wheel-size
command proves nothing. It may work, it may be discarded; the reply cannot tell
them apart, and there is no way to read the wheel size back to check.

Wahoo's own command does not have this problem. It replies with the wheel size
it actually applied, which Virtual Gears compares against what it asked for
before reporting the gear as changed. Two further reasons to prefer it:

- It is a **separate channel**. The riding app's terrain commands occupy the
  standard control point, which carries one request at a time. Gear changes on
  their own characteristic never queue behind them.
- It is the route that has been **proven on hardware**, across seventeen wheel
  sizes from 517.5 mm to 4800 mm and timed at 59 to 238 ms per change.

This mode changes nothing and leaves the trainer on 2070 mm.

## What the riding app FTMS probe found

Before the proxy was built, the diagnostic app was made to pretend to be a
simple indoor bike, with nothing connected to the KICKR at the time. It was run
against RealVelo. Zwift speaks the same standard FTMS interface, but the probe
was not run against it and it is not covered by what follows. MyWhoosh is covered in "What MyWhoosh reads" below. FulGaz is covered
separately in the next section.

RealVelo found the foreground iPhone as a Bluetooth FTMS trainer, showed the
fixed speed, cadence, and power it published, and followed those values as they
were moved. It drove its normal start, pause, stop, ERG, resistance, and
simulation controls through it. It subscribed to the Control Point before
requesting control, and after a disconnect and reconnect it found the probe
again and repeated the same subscriptions and control request.

This section used to claim RealVelo drove wheel-circumference controls too.
That was wrong: RealVelo does not support setting the wheel size at all. The
claim mattered more than a stray sentence should, because it was the only
evidence behind the app's assumption that a riding app can change the wheel size
at any moment, and a good deal of state exists to cope with that. Nothing else
supported it. It has been replaced by the measurement below, and independently
confirmed by the wire capture in "What RealVelo sends": across a five-minute
ride it sent no wheel size at all.

That is the shape the shipping app presents today, and it is why the proxy works
at all. If a riding app stops seeing Virtual Gears, the app's own diagnostic log
records the same writes in the same order, so read that before changing the FTMS
service shape on a hunch.

## When a riding app sets the wheel size

Rather than reason about this, a riding app was watched. `Tools/AppTap` makes a
Mac pretend to be an indoor trainer, so a riding app pairs with it directly and
every command it sends is written down and timed. No phone, trainer or bike is
involved. Run it with `./Tools/AppTap/run.sh`.

**The riding app has to be on a different machine.** macOS does not loop
Bluetooth advertisements back to itself, so a riding app running on this Mac can
never see a tap advertising from this Mac — it will happily find the phone
instead and report itself connected while the tap sits silent. FulGaz and
RealVelo were traced from another device for this reason. MyWhoosh was traced
from an iPad against the Mac.

It advertises as "AppTap", not as "Virtual Gears". The phone is usually
advertising the real name a few feet away, and a riding app that picks the phone
instead looks exactly like a tap that sees nothing: connected on one screen,
silent on the other. Pass `--name "Virtual Gears"` to check whether a riding app
treats the real name differently — for RealVelo it did not — and quit the app on
the phone first when doing so.

That check only covers the **advertised** name. Once a riding app connects it
reads the GAP Device Name, which macOS fixes to the name of the Mac, exactly as
iOS fixes it to the name of the phone (see "What name a riding app shows for
Virtual Gears"). So a pairing list will show "AppTap" while it is scanning and
switch to the Mac's own name once connected, and both entries can sit in the
list at the same time. They are the same machine. Nothing the tap does can
change the connected name, so no `--name` run has ever tested it.

It also calls out anything unusual as it happens, so a surprise is not left
buried in a list of opcodes: a reset, repeated control requests, commands sent
without asking for control first, commands after a stop or pause, a wheel size
that is implausible or that changes mid-ride, command bytes it does not
recognise, and writes to characteristics that are not the control point.

FulGaz was observed for five minutes across two rides. The full capture is in
the [FulGaz trace](https://github.com/sbroenne/VirtualGears/blob/58f665ee0cd5d72af5ce0f4cc3094f9a363db804/docs/fulgaz-app-tap-run.log). It starts a ride with the same four commands in
the same order:

```
147.7s  0x00 request control
147.9s  0x07 start or resume
148.1s  0x12 SET WHEEL SIZE 2200.0 mm
148.2s  0x04 set resistance 0
```

Two things follow from this, and both matter.

**The wheel size is sent when a ride starts, and never again.** It was sent at
17.9 s and again at 148.1 s, each time within a fifth of a second of a start
command, and not once in between despite hundreds of terrain updates. So no
riding app has yet been seen changing the wheel size part-way through its own
ride.

That is *not* the same as saying it never arrives while Virtual Gears is already
running. FulGaz sends it when *its* ride starts, which need not line up with
ours: a rider who starts Virtual Gears first and then starts a course gets the
wheel size mid-ride from our point of view. The rebuilding machinery is
therefore still needed. What is wrong is the explanation attached to it, not the
code.

**The wheel size was refused**, so Virtual Gears and FulGaz could not have
worked together at all, and no amount of reading the code would have found it.

The 2200 mm in the capture is not a FulGaz constant: it is a rider setting, and
this rider had changed it from the 2098 mm default. That is the important part.
A riding app sends whatever its rider typed, so the app has to accept a range of
wheel sizes rather than a list of known values. See `docs/safety.md`.

Beyond the wheel size, FulGaz re-requests control every ten seconds for the
whole ride, and drives resistance through simulation parameters rather than
resistance commands — it sent exactly one of those, at startup.

The CPS-enabled iPhone build was then tested directly on 2026-08-16. FulGaz on
macOS connected to Virtual Gears and displayed live power and cadence. FulGaz on
Windows saw the same phone but initially failed before subscribing to any
app-owned characteristic. The same Windows installation connected to
CPS-enabled AppTap, and RideSim on a Mac connected to the phone, discovered FTMS
and CPS, exchanged control commands, received ride data, disconnected and
reconnected with all 15 checks passing.

[QZ (qdomyos-zwift)](https://github.com/cagnulein/qdomyos-zwift), an independent
GPL-3.0 project, supplied the missing comparison through its publicly visible
native iOS virtual-trainer behavior. Unlike the first implementation, it both
names CPS in the advertisement and makes Indoor Bike Data and Cycling Power
Measurement readable as well as notifiable. No QZ source code is copied or
bundled in Virtual Gears; the Bluetooth-standard behavior was implemented
independently and then proved with the four phone builds below:

| Advertisement | Measurements | FulGaz on Windows |
|---|---|---|
| FTMS only | Notify only | Connection failed |
| FTMS + CPS | Notify only | Connection failed |
| FTMS only | Read + notify | Connection failed |
| FTMS + CPS | Read + notify | Connected |

The last build delivered live power and cadence. FulGaz on Windows therefore
requires the advertised service list and readable measurement surface to agree;
neither half fixes the connection by itself. The shipping peripheral now uses
that proven combination, and RideSim checks both properties.

iOS also changes peripheral advertising when the phone locks. The app therefore
keeps the screen awake from the moment the trainer proxy is made available, not
only after shifting starts. This keeps the standard foreground advertisement
visible while a computer is still trying to connect.

## What RealVelo sends

RealVelo was watched the same way on 2026-08-14, over a five-minute ride the
rider stopped and restarted part-way through. The capture is in
the [RealVelo trace](https://github.com/sbroenne/VirtualGears/blob/58f665ee0cd5d72af5ce0f4cc3094f9a363db804/docs/realvelo-app-tap-run.log). It behaves nothing like FulGaz:

```
    1.7s  0x00 request control
    1.8s  0x01 reset
    1.9s  0x00 request control
    2.0s  0x07 start or resume
```

That first run advertised as "AppTap" so the rider could tell it apart from the
real thing, which is a deviation worth ruling out: a riding app may treat a
trainer name it does not recognise differently. It was run again under the
shipping name "Virtual Gears" and behaved identically, down to the order and the
timing — see the [shipping-name capture](https://github.com/sbroenne/VirtualGears/blob/58f665ee0cd5d72af5ce0f4cc3094f9a363db804/docs/realvelo-app-tap-run-shipping-name.log):

```
    1.3s  0x00 request control
    1.5s  0x01 reset
    1.6s  0x00 request control
    1.7s  0x07 start or resume
```

**There is no name-dependent behaviour here.** What follows was seen in both
runs.

**RealVelo never sets a wheel size at all**: not once in 281 seconds and 147
terrain updates, nor in the second run's 137 seconds and 58. So one riding app
sends the wheel size at every ride start and another never sends it; the app
cannot assume either.

**It sends a reset while connecting.** By the FTMS rules a reset returns a
machine to its defaults, which would include the wheel size the gears ride on,
and it arrives a second and a half after the riding app appears — which for a
rider who starts Virtual Gears first lands while gears are already set up. That
looked like a silent way to break every gear, so it was measured rather than
argued about. See the next section: it does not.

**It asks for control twice**, either side of the reset. That is correct of it,
because a reset drops the claim. A trainer that refused the second request would
lock the riding app out for the whole ride; `FTMSControlOwnership` grants a
repeat request from the app that already holds the claim, so it does not.

The rider stopped and restarted their ride during the capture and no stop, pause
or second start reached the trainer. A riding app's own ride controls are not
reliably visible from down here, so nothing may depend on seeing them.

## When the trainer does not answer a command

Every trainer command waits for two things: Bluetooth's confirmation that the
write arrived, and the trainer's own reply. Giving up is expensive: the app
hangs up on the trainer, cancels everything queued behind it, and reconnects,
which leaves the rider without resistance changes for several seconds.

**What a RealVelo ride showed.** On 24 December 2026, version 1.0.1 build 25
on an iPhone 17 Pro in **Shift in Zwift** dropped a Wahoo KICKR four times in
five minutes. Each time:

- the command was a hill update (FTMS `0x11`);
- neither the write confirmation nor the reply had arrived after five seconds;
- riding data had arrived less than a second earlier, so the link was alive; and
- Virtual Gears, not the trainer, ended the connection. Trainer control took
  4.7 to 9.3 seconds to come back.

Other hill updates in the same minutes completed after 4.1 to 4.9 seconds. All
four dropouts fell in the six minutes when an Apple Watch was reconnecting to
the phone 9 to 15 times a minute. That is a correlation, **not a proven cause**:
two earlier bursts of Watch reconnects caused no dropout.

RealVelo's own disconnect in that ride was closed from the computer's side, 19
minutes before the first trainer dropout. Its cause is unknown.

**What the app does now.** After five seconds it keeps waiting, up to ten in
total. Until the write is confirmed, it waits as long as riding data is less
than two seconds old. Once the write is confirmed, the reply should follow at
once, so it waits only until that confirmation is two seconds old, even if
riding data keeps arriving. Otherwise it hangs up as before. FTMS terrain replies identify only
the command type, but waiting is still safe: nothing else is sent meanwhile, so
a late reply can only belong to the waiting command. Whether the four abandoned
writes would have finished is unknown. The longer wait has automated tests for
its rule, but **no command has yet been slow enough to use it on a real ride**.

**Slow shifts.** RealVelo repeats the current gear about once a second. In that
ride 2,154 of 2,325 confirmed gear writes (93%) changed nothing, yet each made
hills and real shifts wait. The app now answers a repeat without writing it
again when the trainer is known to hold that gear, and combines hill and gear
updates that pile up behind a slow write. A gear requested during a dropout,
previously lost, is applied when the trainer returns. It is tried once: if that
fails, the last confirmed gear is put back, even while the riding app keeps
repeating the failed one.

**The follow-up ride.** On 29 December 2026, version 1.0.2 build 27 on the same
iPhone ran RealVelo and the KICKR in **Shift in Zwift** for just over four
minutes. The rider called it very smooth. The log shows no slow command, no
timeout and no dropout while riding. All 37 confirmed gear writes were real
changes, none repeats. The ride was short: the earlier dropouts began about 18
minutes after RealVelo last connected, so this confirms the shifting changes
but does not prove the dropouts are gone. A gear requested during a dropout was
not exercised.

The rider then disconnected the trainer with shifting still on, so the normal
wheel size could not be restored. The app keeps its record in that case and
restores the size when that trainer next connects.

Each timeout logs one `Timeout detail` line with: write confirmed, reply
received, commands queued behind, time since the last riding data and last
control reply, and the reconnect action. It is followed by the trainer's
signal strength, and the log also records every hang-up and its reason, each
reconnect attempt, and how long it took to get trainer control back.

Collect a ride's log with the iPhone unlocked and connected by USB (over Wi-Fi
fails). Run it yourself; it asks for your Mac password:

```
sudo /usr/bin/log collect --device --last 2h \
  --output ~/Desktop/virtualgears.logarchive
log show ~/Desktop/virtualgears.logarchive \
  --predicate 'subsystem == "com.sbroenne.VirtualGears"' > virtualgears.txt
```

The first command copies the phone's **whole system log** for that period, not
only Virtual Gears' messages; `log collect` ignores a filter for an attached
device. Share only the filtered text file, and delete the archive afterwards.

Keep ride logs out of the repository. A command that outlasts five seconds logs
`is slow but the trainer is still sending data`, then either `was answered
after` or a timeout. Read the `Timeout detail` lines this way:

| Log shows | Points to |
|---|---|
| write not confirmed, riding data also stopped | the Bluetooth link stalled |
| write not confirmed, riding data still flowing | the write was stuck or delayed on a live link |
| write confirmed, no reply, riding data still flowing | the trainer skipped or delayed its reply |
| `Ignored unmatched FTMS indication` around the timeout | replies and commands are being paired wrongly |

## Does a riding app's reset wipe the wheel size?

Measured on a real KICKR V5 on 2026-08-14, because the answer decides whether
Virtual Gears may keep passing resets through to the trainer while it is
shifting. From the [KICKR reset test](https://github.com/sbroenne/VirtualGears/blob/58f665ee0cd5d72af5ce0f4cc3094f9a363db804/docs/kickr-reset-test.log):

```
./Tools/KickrProbe/run.sh reset-test
```

It sets 4000 mm, a size no trainer defaults to, sends the same reset RealVelo
sends, and then works out what the trainer is really riding on. The trainer
accepted the reset and handed control straight back. Afterwards the speed fell
by a third the moment the wheel size was set to a known 2070 mm, so the trainer
was still on a large, non-default size.

**A reset does not touch the wheel size**, so passing one through does not break
the gears. The estimate the probe printed was 3230 mm against the 4000 mm set,
and that gap is the method rather than the trainer: a hand spin is slowing down
throughout, which biases the figure low. It is not precise enough to quote as a
measurement, but it is far too large to be a default, which is all this asked.

## Does the trainer keep the wheel size across a power cut?

Yes. The trainer cannot be asked what wheel size it is using, so this takes two
runs with the plug pulled in between:

```
./Tools/KickrProbe/run.sh set 3105     # leave a size nothing defaults to
# unplug the trainer, wait ten seconds, plug it back in
./Tools/KickrProbe/run.sh read         # work out what it is using now
```

Measured on 2026-08-14 in the [power-cut test](https://github.com/sbroenne/VirtualGears/blob/58f665ee0cd5d72af5ce0f4cc3094f9a363db804/docs/kickr-power-cut-read.log): roughly 2967 mm
against the 3105 mm left behind, within a few percent and nowhere near the
2096 mm default. **The odd wheel size survived the power cut.** So putting the
wheel size back after a crash genuinely matters — nothing else will do it, and a
trainer left on a gear's wheel size reports the wrong speed and distance to
every app that connects to it afterwards.

An earlier run of this measurement was made with a probe that could not wait:
`run()` executes inside `settleTask`, and subscribing to the speed channel
part-way through fired the callback that cancels it. A cancelled task's sleeps
return immediately, so every timed wait collapsed. The figures above are from
after that was fixed. Treat any hardware evidence recorded before it with
suspicion.

## What MyWhoosh reads

Measured on 2026-08-14, twice: once with `Tools/AppTap` on the Mac and MyWhoosh
on an iPad, and once with the shipping app on the phone driving the real KICKR.
Both showed **0 W and 0 rpm** in MyWhoosh. FulGaz and RealVelo both work, so
this is specific to MyWhoosh.

See the [MyWhoosh capture](https://github.com/sbroenne/VirtualGears/blob/58f665ee0cd5d72af5ce0f4cc3094f9a363db804/docs/mywhoosh-app-tap-run.log). What MyWhoosh did:

- subscribed to all three channels — bike data, control point and status
- sent `0x00 request control` at 0.4 s
- sent one `0x11 indoor bike simulation parameters` (terrain)
- never set a wheel size, and never sent start or resume
- stayed connected for the whole 1608-second run and accepted **1608** indoor
  bike data notifications without complaint

So MyWhoosh treats the app as a controllable trainer and steers it, but does not
take speed, cadence or power from FTMS Indoor Bike Data.

A later AppTap comparison added Cycling Power Service (0x1818) while continuing
to publish the same FTMS data. MyWhoosh subscribed to Cycling Power Measurement
and then displayed the tap's power and cadence. Virtual Gears now derives that
measurement from the relayed FTMS packet, so it does not need another
subscription to the KICKR.

That proves which Bluetooth service MyWhoosh reads, not complete compatibility.
The CPS-enabled iPhone build was then ridden end to end with MyWhoosh on Windows
on 2026-08-16. It connected and displayed live power and cadence, so MyWhoosh is
now physically validated on that path.

## What name a riding app shows for Virtual Gears

A rider reported that MyWhoosh listed the app as "iPhone sbroenne 17 D345"
rather than "Virtual Gears". A name can reach a riding app by two routes, so
`Tools/NameScan` reads both and tells them apart:

```
./Tools/NameScan/run.sh
```

Start a ride on the phone while it runs. Measured on 2026-08-05:

```
Found a fitness machine at -55 dBm.
  In the advertisement: local name "Virtual Gears"; services 1826
  CBPeripheral.name reads: iPhone sbroenne 17
```

So the advertisement is correct and this is not an app bug. The second name is
the GAP Device Name (0x2A00), which iOS fixes to the name of the phone; an app
cannot publish its own 0x1800 service to override it. A riding app that reads
that instead of the advertised local name will always show the phone.

There is no code fix. The ride screen now names both possibilities while
waiting to be found, and `docs/first-ride.md` explains it. A rider who
minds can rename the phone in Settings.

Note that macOS keeps 0x1800 to itself, so the tool cannot read 0x2A00
directly; `CBPeripheral.name` showing the phone's name is the evidence that
the device name is what reaches a central.

## Why the three Bluetooth services still look alike

The trainer, fan and shifter each have their own central service, and at a
glance they repeat each other. Most of that repetition has now been removed:
the decisions they share live in `ConnectionPolicy.swift` and are covered by
tests, and the Mac tools share `Sources/ToolSupport`.

What is left was measured and deliberately kept. Only about eighty lines are
still identical in all three, so sharing them would save under a hundred lines
once the machinery to share them is written. The cost is higher than that
sounds: those functions write to `state`, `selectedID`, `selectedName` and
`connectionIsStalled`, which are `private(set)` precisely so the screens can
read them and nothing else can change them. Sharing through a protocol opens
all twelve of those for writing anywhere in the app. Sharing through a helper
object keeps them closed, but restructures the reconnect path that caused
real ride disconnects, and no test can prove that path correct — only a ride
can.

Some things that look duplicated are not, and should not be merged:

- `resetConnection` genuinely differs; each device has its own
  characteristics and queues.
- Scanning differs. A HEADWIND does not advertise its control service, so it
  cannot be filtered by UUID, and the fan hands itself back before scanning.
- The fan reconnects through `resumeSavedConnection` rather than
  `retrieveAndConnect`. The two are equivalent today, but making them the
  same call would be a behaviour change wearing a refactor's clothes.

## Why the gear ladder is walked rather than sorted

The first version of `Drivetrain.build` paired every chainring with every cog,
sorted the pile by ratio, pruned the cross-chained pairs and dropped exact
duplicates. That is not how a drivetrain works, and the difference was
measurable across the groupsets the app ships.

Running both algorithms over all **72 builds** of the shipped groupsets — real
chainring and cassette pairings only, no invented combinations:

| Over 72 real groupset builds | Sorted pile | Synchro walk |
|---|---|---|
| Builds with a shift too small to feel | 12 | **0** |
| Builds with a hole above 25% | 5 | **0** |
| Smallest step anywhere | 0.4% | **5.9%** |
| Largest step anywhere | 37% | 25% |
| Easiest and hardest gear kept | always | always |

Both defects disappear rather than being patched. A walked drivetrain cannot
invent a hole, because it only ever moves one cog at a time, and cannot produce
a step under the perception floor, because the ring transition refuses one.

The walk is the same idea as Shimano Synchronized Shift and SRAM AXS Sequential:
rings ascending, cogs descending, one cog per press, and at the end of a ring's
window a jump to the ring above landing on whichever cog gives a step closest to
the cassette step just taken. Research backing the constants: Di2 shift points
are a programmable table rather than a formula, a front shift is always paired
with a one-to-two cog compensating rear shift, and steps below roughly 5% cannot
be felt.

An earlier measurement across the old 616-combination catalogue produced far
uglier numbers, but its worst cases came from 8-speed and triple drivetrains that
have since been removed. Quoting them would have overstated the problem, so the
table above uses real parts only.

### Gear counts

The walk produces **cassette speeds + 3 to + 6** gears, with 60 of the 72 builds
landing on exactly +3 or +4. For 11-speed that is 14 to 16, which matches real
Di2. Wider ring gaps genuinely produce more distinct gears, so `RideabilityTests`
pins that band rather than forcing every build into 14 to 16.

### The parked gear

The bike never shifts, so what the rider feels is the parked ratio multiplied by
the circumference the app sets. The app previously assumed the parked ratio
equalled its own starting gear. `WheelCircumferenceScaler.effectiveCircumference`
already computed `W / referenceRatio x selectedRatio`, so the fix was to pass the
parked ratio in place of the reference. When the two are equal the behaviour is
byte-identical to before, which is why this never showed up as a regression.

The workable parked-ratio window is
`hardestRatio / scaleRange.upperBound ... easiestRatio / scaleRange.lowerBound`.
For the virtual ladder that is 2.011 to 2.50; for the default 105 drivetrain it
is 1.665 to 4.167.

Changing the bike's chainrings, cassette or sprocket forgets the parked gear, so
the start screen asks for it again. The app used to move the saved position to
its new recommendation by itself, which made it ready to ride on a chain
position nobody had confirmed.
