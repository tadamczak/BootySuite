# Changelog

## 1.0.0-dev.36 — 2026-12-12

- Use the shared BootyLib About panel with Suite's existing update check.

## 1.0.0-dev.35 — 2026-12-11

- Use the full available width for the update notice's copyable release link.

## 1.0.0-dev.34 — 2026-12-11

- Put shared appearance and Suite preferences under BootySuite → General, with dashboard visibility under BootySuite → Layout.

## 1.0.0-dev.33 — 2026-12-10

- Declare verified profiling call signatures for safe BootyProfiler timing and heap attribution; gameplay behavior is unchanged.

## 1.0.0-dev.32 — 2026-12-09

- Respect view cleanup refusal when closing or minimizing the dashboard through buttons, minimap, keybindings and host APIs.
- Restore externally hidden views after refused cleanup and report errors without duplicating frames or subscriptions.

## 1.0.0-dev.31 — 2026-12-09

- Complete Core preference ownership and host/presentation boundaries without changing layout or commands.
- Delegate Resume to the shared product lifecycle; retain docking, profiles and diagnostic entry points.

## 1.0.0-dev.30 — 2026-12-09

- Separate product composition, Core lifecycle/settings, host navigation and feature screens while retaining commands, profiles and diagnostics.
- Reuse host instances and restore the active view when tab switching or docking cleanup is refused.

## 1.0.0-dev.29 — 2026-12-06

- Keep the About window artwork available when opening it in Suite.

## 1.0.0-dev.28 — 2026-12-06

- Apply About window artwork through BootyLib.

## 1.0.0-dev.27 — 2026-12-06

- Register the Suite version with BootyLib for version reporting.

## 1.0.0-dev.26 — 2026-12-05

- Remove Heading color from shared Settings. Suite profiles keep the skin choice.

## 1.0.0-dev.25 — 2026-12-05

- Save the interface skin and optional heading color in Suite profiles.

## 1.0.0-dev.24 — 2026-12-05

- Update shared UI integration. Requires BootyLib 0.2.0-dev.2 or later.

## 1.0.0-dev.23 — 2026-10-29

- A page keybinding closes Suite when that page is already open; a different page binding switches to it. A minimized dashboard is restored.

## 1.0.0-dev.22 — 2026-10-27

- Remove horizontal scrolling from Plugins; fit full text and single-row actions using tight measured columns and a page-specific minimum window width.

## 1.0.0-dev.21 — 2026-10-27

- Show the About heading and use a compact measured Plugins table with full text, fixed action columns and horizontal scrolling in narrow windows.

## 1.0.0-dev.20 — 2026-10-26

- Match settings group icons to menu tabs, toggle Settings from its cog and offer independent addon profiles alongside combined Suite profiles.

## 1.0.0-dev.19 — 2026-10-26

- Replace tall plugin cards with compact version/status columns and independent menu checkboxes; explain /bs commands.

## 1.0.0-dev.18 — 2026-10-26

- Separate Menu and Quick Menu choices; hide unavailable addons, use distinct tab icons and show compact versioned plugin rows. Bare /bs lists commands; add open, about and versions.

## 1.0.0-dev.17 — 2026-10-22

- Expose explicit on-demand timing targets for Booty Diagnostics without idle scanning or memory measurements.

## 1.0.0-dev.16 — 2026-10-21

- Restore the saved dashboard position and size throughout login and UI reload.

## 1.0.0-dev.15 — 2026-10-17

- Remove the icon beside the product name on About.

## 1.0.0-dev.14 — 2026-10-17

- Show “Up to date!” after version discovery finds no newer version among online peers.

## 1.0.0-dev.13 — 2026-10-09

- Use current Booty names and commands throughout the dashboard.

## 1.0.0-dev.12 — 2026-10-08

- Add Open and a saved Add to menu choice to each feature addon in Plugins.
- Open omitted addons in reusable separate windows; restore their tabs immediately when added to the menu.
- Keep active work, common settings and the same addon controllers when changing presentation.

## 1.0.0-dev.11 — 2026-10-08

- Version discovery reports unanswered queries without claiming the latest release or recording a successful check.

## 1.0.0-dev.10 — 2026-10-07

- Resume waits for failed presentation cleanup to finish before restarting the selected product.
- Keep withdrawn editor integrations absent. The prerelease number follows earlier builds without reusing their identities.

## 1.0.0-dev.4 — 2026-10-05

- Include BootyActionBars and other installed Booty products in the shared Quick Menu.
- Load the optional BootyActionBars product before integrating its page and settings.

## 1.0.0-dev.3 — 2026-10-05

- Open Settings and its nested dialogs above the Suite dashboard.
- Keep update notifications in an owned, reusable window with a selectable release URL.

## 1.0.0-dev.2 — 2026-10-05

- Align Plugins labels to the left and describe each addon when hovering its name.
- Use the corrected shared Settings, navigation icons and header spacing.

## 1.0.0-dev.1 — 2026-10-05

- Replace the monolithic dashboard with the optional Booty Suite shell.
- Integrate independently installed Guild, Raider and Profiler products, shared Settings and Plugins.
- Keep loading changes after reload separate from safely stopping a product.
- Preserve named settings profiles and integrate future registered products without rebuilding existing views.
