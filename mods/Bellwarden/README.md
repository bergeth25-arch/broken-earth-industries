# The Bellwarden — source

[Browse all mod sources](../README.md) · [Download this source snapshot](https://github.com/bergeth25-arch/broken-earth-industries/releases/download/source-2026-12-30/bellwarden-source.zip) · [Playable mod on Steam](https://steamcommunity.com/sharedfiles/filedetails/?id=3861849114)

9 UnrealScript classes + configuration. Source snapshot published 2026-12-30.

This download contains editable mod code and configuration. Binary content, compiled scripts and third-party dependency assets are distributed through Steam. This ZIP is for reading and development; it is not an installable mod.

The internal package name is `Bellwarden`. The source folder keeps that name because configuration and class references depend on it.

- `Src/Bellwarden/Classes/` — UnrealScript classes.
- `Config/` — the standalone mod configuration.
- `Localization/` — the mod’s localization text.
- `source-manifest.json` — hashes, source provenance and verification limits.

## December 30 code update

Includes the latest Last Toll template registration, broader opt-in mission support and field-commander targeting logic, plus protection from a friendly priest’s Holy Warrior death link. The standalone settings keep the public 96 HP balance, the stock ADVENT escort and two-priest/one-shieldbearer reinforcement choir. Personal Requiem Mass priest replacements are not bundled or required. The optional Last Toll SITREP is excluded from normal strategy rolls; use a compatible selector to opt in. Its registration does not guarantee a particular selector will display it.

The coordinated Steam upload is tracked in the release notes. The update receives compiler and package checks; no new full campaign or combat playthrough is claimed.

## Requirements, credits and testing

[Release notes](RELEASE-NOTES.md) preserve the gallery’s dependency links, credits and beta limitations at publication. See the [live gallery](https://bergeth25-arch.github.io/broken-earth-industries/#bellwarden) and [Steam listing](https://steamcommunity.com/sharedfiles/filedetails/?id=3861849114) for later changes.

For development setup and missing binary inputs, read [BUILDING.md](../../BUILDING.md). Rights and attribution are described in [SOURCE-NOTICE.md](../../SOURCE-NOTICE.md); existing notices remain applicable. Publishing this code does not relicense third-party work.
