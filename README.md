# OffAir

**Mute your meeting mic while you dictate on macOS.**

You’re in a Slack huddle and want to dictate a reply somewhere else. Start dictation as usual. OffAir looks for the meeting’s microphone button, mutes it, and restores it when dictation stops. If you were already muted, you stay muted.

> **Wait for the meeting’s muted icon and OffAir 🟢 before speaking.** OffAir reacts after recording starts. The first words can get through. For sensitive conversations, mute manually first.

## Install once

OffAir is a small Swift process in the menu bar. It runs locally and starts at login. You can close Terminal after installation. No administrator password, Python runtime, account with OffAir, or virtual microphone is required.

Use a recent Mac with Apple's Command Line Tools. If Git or Swift is missing, run `xcode-select --install` and let the installation finish first.

```sh
git clone https://github.com/MohitSV/OffAir.git
cd OffAir
./offair install
```

1. Allow **offair** in **System Settings → Privacy & Security → Accessibility**. OffAir needs this permission to read and press meeting controls. If needed, use the add button and press **⌘⇧G** to select `~/Library/Application Support/OffAir/offair`.
2. Look for **OffAir** in your menu bar. If the permission warning persists, run `./offair restart`.
3. Try a solo call. Start dictation silently, check the meeting's mic icon, then stop. Repeat from an already-muted state. Check the audio with a second device before relying on a new setup.

Quit other copies of this utility before installation. Two processes can race to toggle the same microphone.

## Compatibility

| Software | Status |
| --- | --- |
| Wispr Flow | Default dictation source. Works independently of how you start it. |
| Slack desktop huddles | Mute and restore verified in a live huddle using the public installer. |
| Microsoft Teams desktop | Mute and restore observed in three consecutive prototype trials. |
| Google Meet in Chrome | Mute and restore verified in a live browser call. Keep the Meet tab selected in its own window. |

**Google Meet setup** — Join at [meet.google.com](https://meet.google.com) in Chrome. Allow microphone access and check that Meet can use your mic before starting dictation. If Meet reports a microphone problem, resolve it first. OffAir needs Chrome to be using the microphone to detect the call.

Use one call at a time with English meeting controls. Hidden buttons, multiple input processes, a browser sharing audio between tabs, or an app update can prevent detection. A speaker mute warning tells you about playback. Check the meeting's **microphone** icon to know whether others can hear you.

## What the indicator means

| Menu bar | Meaning |
| --- | --- |
| OffAir | Watching for dictation. No mute confirmed. |
| OffAir … | Waiting for mute confirmation or checking whether dictation has stopped. |
| OffAir 🟢 | The meeting control reported muted. This is a point-in-time check. |
| OffAir ⚠️ or ⛔ | Check permissions or mute manually. Click the indicator for details. |

OffAir checks Core Audio’s active input processes every 150 ms. It looks for the meeting’s leave and microphone controls using macOS Accessibility. After at least 600 ms without dictation input it attempts to reverse only a mute it initiated, using the same controls. Keep an eye on the call if you change devices, change calls, manually toggle mute, or quit during dictation.

In three early Teams trials, the mute indicator changed roughly 70–210 ms after dictation was detected and returned about 730–760 ms after capture stopped. These are observations on one Mac. OffAir cannot verify what remote participants hear.

## Try another dictation tool

Run `./offair check` while dictating to see active input process IDs and bundle identifiers. Use the identifier of the dictation process or its parent bundle. To add a source, replace the example below with its real ID.

```sh
OFFAIR_EXTRA_IDS=com.example.dictator ./offair install
```

Separate multiple IDs with commas. Wispr remains enabled. Repeat the setting on updates. An app that keeps the microphone open between recordings can leave your meeting muted. Only add dedicated dictation tools.

## Manage the helper

| Command from the clone | Action |
| --- | --- |
| `./offair status` | Check the per-user login job. |
| `./offair restart` | Restart the installed helper, including after quitting from the menu. |
| `git pull --ff-only && ./offair install` | Update when idle. macOS may ask for Accessibility again after a rebuild. |
| `./offair uninstall` | Stop and remove the installed executable and login job. Remove the Accessibility entry separately in System Settings. |

The installer copies the binary to `~/Library/Application Support/OffAir/offair` and registers `~/Library/LaunchAgents/io.github.mohitsv.offair.plist`. It runs independently of the clone. Keep the clone for updates and removal.

## Privacy and development

OffAir reads process metadata and inspects meeting windows through Accessibility. It does not capture audio samples, intercept keystrokes, store transcripts or send telemetry. The diagnostic command prints local process identifiers. Review that output before sharing it.

Run `./offair run` to try a foreground build without installing. For development, use Python 3.12 in a virtual environment. The tests use only the standard library and Apple's toolchain.

```sh
python src/main.py
bash tests/install.sh
python src/main.py --ui
```

The installer test uses a temporary home and a simulated login service. The optional UI suite needs Accessibility and opens local mock meeting windows. See the [release checklist](ROADMAP.md) for remaining work.
