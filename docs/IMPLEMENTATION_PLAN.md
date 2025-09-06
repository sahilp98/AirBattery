# AirBattery Implementation Plan

Date: 2025-08-23
Owner: Augment Agent

## 1. Networking and Tooling
- Confirm PATH-first tool resolution (done) and log which binary is used (done)
- Sanitize idevice_id output (done)
- For ideviceinfo failures (exit != 0), log stderr and exit code (todo)
- Add Preference: “Prefer Homebrew tools only” (todo)

## 2. Wi‑Fi Sync UX
- Detect state: Network UDID present + ideviceinfo failure → show a hint row (todo)
  - Row opens a Help sheet with exact steps (toggle Wi‑Fi sync, pair/validate, usbmuxd restart)
- Provide an in-app “copy Terminal commands” button (optional)

## 3. Apple Watch Battery
- Keep ideviceinfo watch scan (done) but it’s often not present
- Implement Shortcut-based push (opt‑in) (todo)
  - Add small HTTP listener: default bind 127.0.0.1, token required
  - Preference to enable and to allow LAN bind
  - Endpoint: POST /ingest/watch with JSON {name, percent}
  - On receive: upsert Device(id: "watch-<identifier>", kind: .watch, source: .lan)
  - Provide a prebuilt Shortcut file (.shortcuts link) and a test button

## 4. Widget
- Use CircularBatteryView/CircularBatteryGrid (components done)
- Implement widget target to render up to 4 devices (todo)
  - Share data via app group or simple shared file (since no DB)
  - Respect low-battery yellow

## 5. LAN Nearcast (Optional)
- Use MultipeerKit (already in project.yml) to share device lists (todo)
  - Scope minimal: broadcast Device list periodically
  - Opt‑in via Preferences

## 6. Code Quality & Structure
- Add stderr logging in IOSDeviceService.run() returns (todo)
- Add small state machine around fetchBattery to surface errors (todo)
- Unit-test parsing of battery outputs (todo)

## 7. Delivery Steps
- Implement items (2) hint row, (1) stderr logs, (3) Shortcut listener
- Manual verification: iPad over Wi‑Fi, iPhone after pairing fix, Shortcut watch push
- Wire widget
- Write README instructions and update docs

