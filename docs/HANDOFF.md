# Handoff for Next Agent

Date: 2025-08-23
Owner: Augment Agent

## TL;DR
- Menu UI is updated to compact list. Widget round meters components are created (not yet wired to widget target).
- Wi‑Fi discovery via libimobiledevice is implemented and using Homebrew binaries by default; iPad confirmed working over Wi‑Fi. iPhone still failing with ideviceinfo -n (Mux error) due to OS pairing state.
- Apple Watch battery via ideviceinfo is not exposed on this setup; needs Shortcut or iOS companion solution.

## What’s Implemented
- UI
  - MenuPopoverView list with DeviceRowView (low battery yellow)
  - CircularBatteryView and CircularBatteryGrid components for round meters
- Device Model
  - Device.batterySymbolName, low-battery logic
- IOSDeviceService
  - PATH/Homebrew-first tool lookup with which() and Homebrew paths
  - idevice_id: USB + -n Network, sanitize UDIDs
  - ideviceinfo: tries -n then USB; logs Combined battery output
  - Watch scan + probe (no hits on user’s setup)

## What’s Not Done
- Widget not wired (only components ready)
- No UI hint when Network UDID visible but ideviceinfo fails
- No stderr/exit code logging surfaced in UI
- No Apple Watch battery path beyond ideviceinfo
- No LAN Nearcast sync (MultipeerKit) yet

## Active Issues
- iPhone Wi‑Fi sync: idevice_id -n -l shows device, but ideviceinfo -n cannot connect (Mux error). Likely Wi‑Fi sync pairing state. iPad works fine.
- Apple Watch: ideviceinfo dump has no watch keys.

## Suggested Next Steps
1) Add failure hint row:
   - Detect Network UDID + failure → show “Enable Wi‑Fi Sync” guidance row with steps and a Help sheet
   - Add stderr/exit code logging to aid diagnosis
2) Implement Shortcut-based Watch battery endpoint (opt‑in):
   - Small HTTP listener bound to 127.0.0.1 with token; Preference gate
   - Provide Shortcut for Watch to POST percent
3) Wire the widget target to render from shared data (App Group)
4) Optional: Implement MultipeerKit Nearcast for LAN sync

## Files Added
- docs/RESEARCH_REPORT.md — detailed research summary
- docs/PRD.md — product requirements
- docs/IMPLEMENTATION_PLAN.md — step-by-step plan
- docs/HANDOFF.md — this handoff

## How to Verify
- With iPad: unplug cable, confirm it appears in app (Network path)
- With iPhone: after resolving Finder Wi‑Fi sync pairing, run:
  - ideviceinfo -n -u <iPhoneUDID> -k DeviceName
  - ideviceinfo -n -u <iPhoneUDID> -q com.apple.mobile.battery -s
  - App should display iPhone on next poll

## Notes
- Keep LAN features opt‑in per user preference
- Keep low-battery threshold 20% with yellow indicator
- Prefer Homebrew tools; bundled remain as fallback

