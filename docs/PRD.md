# AirBattery PRD (Menu, Widget, Network Discovery, Watch)

Owner: Augment Agent
Date: 2025-08-23
Status: Draft

## Problem
Users want a reliable, simple way to view batteries of all Apple devices from the Mac menu and a widget. Current USB works; Wi‑Fi works for some (iPad) but not all (iPhone). Apple Watch battery is not surfaced via ideviceinfo on this setup.

## Goals
- G1: Menu UI matches system-like list (icon, name, percent, glyph; low battery with yellow)
- G2: Widget shows round meters
- G3: Discover and display iPhone/iPad over Wi‑Fi when Wi‑Fi sync is enabled
- G4: Offer Apple Watch battery
- G5: Provide clear guidance when Wi‑Fi sync state blocks discovery
- G6: Keep LAN sharing optional and secure

## Non-Goals
- Full-featured cross-platform sync
- Background daemons beyond necessary listeners

## Users / Use cases
- Single Mac, personal devices (iPhone, iPad, Apple Watch)
- Multiple Macs on LAN (optional Nearcast)

## Requirements
- R1 Menu list: compact row layout; percent and glyph; low battery in yellow (<=20%)
- R2 Widget: round meters (up to 4); yellow for low
- R3 Discovery:
  - Prefer PATH/Homebrew libimobiledevice; fallback to bundled
  - Use idevice_id -n -l; ideviceinfo -n … with USB fallbacks
  - Sanitize UDIDs and handle stderr/exit codes
- R4 Wi‑Fi sync guidance:
  - Detect Network UDID + failed ideviceinfo and render a hint row with steps
  - Link to a help sheet
- R5 Apple Watch battery:
  - Shortcut-based LAN push (opt‑in): local HTTP endpoint with token, post {name, percent}
  - Source saved as ‘manual’/‘lan’ in memory (no DB)
- R6 Preferences:
  - Toggle: Prefer Homebrew tools only (no bundled fallback)
  - Toggle: Enable LAN listener (off by default) with random token and port
- R7 Privacy/Security:
  - LAN listener off by default and bound to 127.0.0.1 by default; explicit toggle to bind LAN

## Acceptance Criteria
- AC1 iPad/iPhone appear over Wi‑Fi after initial USB pair and Finder Wi‑Fi sync is enabled
- AC2 If Network UDID is visible but ideviceinfo fails, show hint row with steps
- AC3 Widget renders round meters correctly for at least 3 devices
- AC4 Watch battery can be posted via Shortcut and appears in the menu list
- AC5 Preferences enforce “Homebrew only” and “Enable LAN listener” behavior

## Success Metrics
- Time-to-first-device over Wi‑Fi < 30s after unplug
- Fewer support interactions (through in-app hint)

## Risks
- OS-level Wi‑Fi sync instability; mitigate with hint and retries
- Shortcut friction; mitigate with guided setup

