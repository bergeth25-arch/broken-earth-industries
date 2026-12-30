# Working with the mod sources

The source snapshots are ready to read. They are not complete ModBuddy solutions or installable mods. Their manifests describe the exact included files and omitted inputs.

1. Pick one mod in `mods/`. Read its README and release notes, including the linked DLC and mod dependencies.
2. For UnrealScript work, use a properly installed XCOM 2 War of the Chosen SDK and a configured WOTC mod project. Keep the internal package name shown in the mod’s README. Place its `Src/<package>/Classes/*.uc`, `Config/` and `Localization/` in the corresponding project directories.
3. Obtain the playable mod and required content through the original Steam Workshop links. Match the package names referenced by the code and INIs. Binary maps, art, donor assets, compiled scripts and shader caches are not in this repository; source alone cannot reconstruct them.
4. Compile only the selected mod using your configured SDK build workflow. A successful compile does not cook missing art, certify gameplay, or prove save compatibility. Test a development copy with the listed dependencies and a separate save.

Warden Forge is a cosmetic configuration mod without UnrealScript. Its source here documents the customization bindings; the referenced binary armor packages are still needed from Steam.

## Verify and package source without a game

Python 3’s standard library is enough for these checks:

```text
python tools/verify_sources.py
python tools/package_sources.py --out PATH_TO_NEW_DOWNLOAD_FOLDER
```

The verifier checks every manifest, unexpected files, class counts and hashes. The packager verifies first, creates one ZIP per available mod plus an all-sources ZIP, reads each archive back, and writes `SHA256SUMS.txt`. Neither tool compiles code, launches an application, installs a mod or uploads anything.

## Snapshot limits

The source manifests preserve bytes and provenance. They do not claim a new combat, campaign, graphics or player-acceptance test. The gallery’s original testing notes remain in each `RELEASE-NOTES.md`. The December 30 Bellwarden update records its new compile and coordinated Workshop publication separately.
