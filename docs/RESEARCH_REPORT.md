# AirBattery Research Report (Wi‑Fi Discovery, Apple Watch, UI)

Date: 2025-08-23
Author: Augment Agent

## Context
The app displays battery levels for Apple devices. We recently updated:
- Menu UI: compact list with icon, name, percent, and battery glyph; low battery in yellow
- Widget (planned): round meters (CircularBatteryView)
- Discovery: able to query iOS/iPadOS batteries via libimobiledevice tools. We added Wi‑Fi mode and PATH-preferred binaries.

User goals and constraints:
- Round meters only in widget; menu should match system-like list
- Show low-battery indicator only (no last updated time)
- Add Apple Watch battery
- LAN sharing should be opt‑in
- Bundle libimobiledevice binaries but prefer updated (Homebrew) versions

## Current Implementation Snapshot
- Device model (Device.swift): supports kinds iPhone/iPad/Watch/etc., low-battery threshold at 20%, battery glyph mapping added.
- DeviceAggregator: simple in-memory @Published list
- IOSDeviceService:
  - Enumerates UDIDs via idevice_id; now includes -n (network) and -l
  - Queries battery via ideviceinfo; tries -n first then USB fallbacks
  - Sanitizes idevice_id output lines like "<UDID> (USB)/(Network)"
  - PATH/Homebrew-first tool resolution, then bundled fallback
  - Watch battery: attempts to scan ideviceinfo dump for watch keys; adds probe logs
- UI
  - MenuPopoverView: list layout with DeviceRowView
  - CircularBatteryView/CircularBatteryGrid created (for widget use later)

## Observed Behavior in Logs (User System)
- Homebrew binaries in use: /opt/homebrew/bin/idevice_id and ideviceinfo
- iPad: discovered on Network and battery queried successfully → appears in app
- iPhone: discovered on Network, but ideviceinfo -n returns: "ERROR: Device <UDID> not found!" or "Mux error (-8)"
- Finder sometimes doesn’t show iPhone after unplugging USB → indicates Wi‑Fi sync pairing instability for that device
- Watch probe finds no relevant keys in ideviceinfo on this setup → no watch battery via lockdownd

## Root Cause Analysis
- iPhone over Wi‑Fi: libimobiledevice relies on Apple’s lockdownd (usbmuxd TCP) Wi‑Fi pairing. If Finder’s “Show this iPhone on Wi‑Fi” pairing isn’t active/healthy, ideviceinfo -n fails with mux errors. iPad pairing is OK; iPhone pairing is not (yet).
- Apple Watch battery: Not consistently exposed by lockdownd/ideviceinfo on all OS versions; many devices omit watch keys. This requires a different path (e.g., iOS companion or Shortcut), or rely on paired iPhone side if available.

## Competitive/Reference App (lihaoyun6/AirBattery)
- Uses libimobiledevice (build 73b6fd1) for iOS/iPadOS over USB/Wi‑Fi
- Uses MultipeerKit for LAN sharing (“Nearcast”) between Macs
- Uses BLE/Nearbility to discover peripherals’ presence (not for iOS battery)
- Requires initial USB trust and Wi‑Fi sync, same as our approach

## Recommendations
1) Stabilize iPhone Wi‑Fi sync pairing
   - UI hint when a Network UDID exists but battery read fails, including steps: re-toggle Finder Wi‑Fi sync, pair/validate on USB, unlock device, ensure same SSID, restart usbmuxd (killall), etc.
   - In logs, include stderr and exit codes from ideviceinfo when non-zero

2) Apple Watch battery
   - Primary: Shortcut-based LAN push (opt‑in) from Apple Watch → Mac local HTTP endpoint with auth token
   - Secondary: iOS companion app + WatchConnectivity (larger scope)
   - Keep ideviceinfo watch scan in place for future builds that expose keys

3) LAN Nearcast (optional, opt‑in)
   - Use existing MultipeerKit package in project.yml to sync device lists across Macs

4) Widget
   - Implement widget using CircularBatteryView; show up to 4 devices, with yellow low-battery indicator

5) Quality
   - Add Preferences toggle: “Prefer Homebrew tools only” (explicit)
   - Add detailed error logging + menu hint rows for common states

## Risks & Mitigations
- Wi‑Fi sync is OS-controlled; can be flaky → provide clear help and detection
- Shortcut-based Watch battery requires user setup → provide guided setup and test button
- LAN listener must be opt‑in and secure → random token, loopback by default, optional LAN bind

## Done vs Pending
- Done: Menu list UI, round meter view components, PATH/Homebrew-first libimobiledevice, -n support, sanitized UDIDs, watch probe, iPad confirmed over Wi‑Fi
- Pending: iPhone Wi‑Fi stabilization, menu hinting, widget wiring, Watch battery path (Shortcut or app), optional Nearcast

