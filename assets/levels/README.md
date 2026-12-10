# Levels

Level files for the two level-based games, one folder per game id:

- `hexa-fit/hexa-fit-01.json` ... `hexa-fit-15.json` (15 levels)
- `hexa-sort/hexa-sort-01.json` ... `hexa-sort-10.json` (10 levels)

Hexa Lines and Hexa Merge have no levels.

## Format

Every file holds `id` (the file name without `.json`), `gameId` (the folder name), `order`
(position in the game), `schemaVersion` and a `section` with the game-specific data.
Coordinates are axial (`q`, `r`). The level builders `FitLevel` and `SortLevel` in the
`hexa_variants` package reject malformed levels.

There is no manifest: the app lists the files with Flutter's `AssetManifest`, so a new level is
just a new file in the right folder (each folder must be declared in `pubspec.yaml`, because
asset folders are not recursive).

## Source of truth

The app owns these files. The API seeds its database from the same files, and its level design
notes (what each level introduces, how difficulty grows) are in the API repository.

To bring the API in line with the app, run in the API repository:

```
npm run levels:sync -- <path to this repository>/assets/levels
```

The command copies the app's files into the API's `levels/` folder, refreshes the API manifest
and **deletes every `.json` in the API's level subfolders that the app does not have**. That
includes the API's test-only `fixtures/` files, so restore them from git after a sync if the API
tests need them.

The API's `fixtures/` folder is not part of the app and is never copied here.
