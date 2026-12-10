# Levels

Level files for the two level-based games, one folder per game id:

- `hexa-fit/hexa-fit-01.json` ... `hexa-fit-15.json` (15 levels)
- `hexa-sort/hexa-sort-01.json` ... `hexa-sort-10.json` (10 levels)

Hexa Lines and Hexa Merge have no levels.

## Format

Every file holds `id` (the file name without `.json`), `gameId` (the folder name), `order`
(position in the game), `schemaVersion` and a `section` with the game-specific data.
Coordinates are axial (`q`, `r`). `FitLevelBuilder` and `SortLevelBuilder` in the
`hexa_variants` package reject malformed levels; the level readers of `hexa_adapters` turn each
file into a level with them.

There is no manifest: `AssetLevelSource` (in `hexa_adapters`) lists the files of a game's folder
through `IAssetReader`, so a new level is just a new file in the right folder. Layer 4 implements
`IAssetReader` with Flutter's asset bundle (`BundleAssetReader`), and each folder is declared in
the `assets:` section of `pubspec.yaml` (`assets/levels/hexa-fit/` and `assets/levels/hexa-sort/`),
because asset folders are not recursive. A game with levels needs its own folder line there; a new
file in a folder that is already listed needs nothing else.

The levels can also come from the API: `CachedRemoteLevelSource` saves them on the device, and
`CompositeLevelSource` joins them with these files.

## Source of truth

The app owns these files. The API seeds its database from the same files, and its level design
notes (what each level introduces, how difficulty grows) are in the API repository.

To bring the API in line with the app, run in the API repository:

```
npm run levels:sync -- <path to this repository>/assets/levels
```

The command copies the app's files into the API's `levels/` folder, refreshes the API manifest
and **deletes every `.json` in the API's level subfolders that the app does not have**.
