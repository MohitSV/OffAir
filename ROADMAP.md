# Release checklist

## Before wider testing

- [ ] Install from a clean clone on a second Mac. Verify the Accessibility prompt, login after reboot, update, permission renewal, quit, restart and uninstall.
- [ ] Recheck Slack and Teams using the packaged build with a second participant or device. Compare the remote audio with the button timing. Include already-muted joins, repeated short recordings and calls that begin during dictation.
- [ ] Test Meet in Chrome with the tab selected, in the background and in another window. Verify that unrelated tabs and multiple calls never trigger an unsafe unmute.
- [ ] Exercise device switches, app restarts, manual mute changes, revoked permissions, disappearing controls and sleep/wake. Prefer leaving the mic muted when ownership is uncertain.
- [ ] Measure idle CPU and battery use and publish the tested macOS, hardware and client versions.
- [ ] Test a second dictation app and document its capture process, idle behavior and compatibility.
- [ ] Choose a license before making the repo public. Review diagnostic output for personal data and record a short demo in a private meeting.

## Later

- [ ] Automate more failure tests, including stale Accessibility elements and simultaneous inputs.
- [ ] Add a clear warning if the meeting becomes unmuted while dictation continues.
- [ ] Evaluate localized meeting controls, configurable restore delay and more call clients.
- [ ] If developer tools or Accessibility setup block adoption, evaluate a signed and notarized menu bar app and Homebrew distribution. Keep the source installer available.
