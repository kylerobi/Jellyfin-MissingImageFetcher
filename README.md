# Missing Image Fetcher — Jellyfin plugin

Previously called Missing Primary Images. Updating keeps your settings and the retry history, and removes the version with the old name.

Scans your libraries for items that have **no Primary image** (poster / cover / thumbnail)
and asks Jellyfin's own image providers (TMDb, TVDb, MusicBrainz/AudioDB, embedded artwork,
screen grabber, …) to fetch one. It never replaces images or metadata you already have.

<p align="center">
  <img src="docs/screenshots/settings.png" width="720" alt="The plugin's settings page: item types to check, whether to fill in missing metadata, skip locked items, dry run, retry days, items per run and the pause between items">
</p>

<p align="center"><sub>Screenshots are from a stock Jellyfin 12.4 web client with no custom CSS.</sub></p>

## Install (recommended: from the plugin repository)

1. Dashboard → **Plugins** → **Repositories** (on older versions: Plugins → Repositories tab) → **+**
2. Name: `KyleRobi`
   Repository URL:
   ```
   https://raw.githubusercontent.com/kylerobi/jellyfin-plugin-repo/main/manifest.json
   ```
3. Go to **Catalog**, find **Missing Image Fetcher** (under Metadata) and install it.
4. Restart Jellyfin.

Jellyfin picks the right build automatically:

| Build | Jellyfin |
|---|---|
| `MissingPrimaryImages_12.0.0.N_jellyfin-12.zip` (plugin version 12.0.0.N) | every 12.x release (12.0 and newer) |
| `MissingPrimaryImages_10.11.0.N_jellyfin-10.11.zip` (plugin version 10.11.0.N) | 10.11.x |

Updates published to the repository show up in the dashboard like any other plugin. On Jellyfin 10.11, updating from version 10.11.0.0 has to be done once by hand: install **Missing Image Fetcher** from the catalog, because Jellyfin 10.11 doesn't update a plugin by itself when its name has changed.

This one repository lists all of my Jellyfin plugins, so you only add it once. If you already added this plugin's own repository (`https://raw.githubusercontent.com/kylerobi/jellyfin-plugin-missing-primary-images/main/manifest.json`), it still works, but remove it after adding the shared one so the plugin isn't listed twice.

### Manual install

Create a folder `MissingPrimaryImages` inside your Jellyfin `plugins` folder, unzip the matching zip
from `dist/` into it (`..._jellyfin-12.zip` for any 12.x server, `..._jellyfin-10.11.zip` for 10.11), and restart Jellyfin.

- Docker: `<your /config volume>/plugins/`
- Linux package: `/var/lib/jellyfin/plugins/`
- Windows: `%LOCALAPPDATA%\jellyfin\plugins\` (or `C:\ProgramData\Jellyfin\Server\plugins\`)

Then Dashboard → Plugins → **Missing Image Fetcher** to adjust settings.

**Tabs and Menus:** Missing Image Fetcher is meant to run together with [Tabs and Menus](https://github.com/kylerobi/jellyfin-plugin-tabs-and-menus). If that plugin is missing, the settings page offers to install it; if you still have Custom Tabs, it offers to replace it and keeps your tabs and settings. Missing Image Fetcher works without it too.

## Use

Dashboard → Scheduled Tasks → Library → **Fetch Missing Images**.
It runs daily at 4 AM by default; press ▶ to run it now. Results go to the server log, e.g.

```
Checked 4210 items: 37 have no Primary image, 37 will be processed this run
Got Primary image for Breaking Bad S02E05 "Breakage"
No Primary image found for Movie "Home Video 2004"
Missing Image Fetcher finished: 31 fixed, 6 still missing, 0 errors, 0 deferred to a later run
```

Tip: turn on **Dry run** first to see what it would touch.

## Settings

- **Item types**: movies, series, seasons, episodes, collections, music albums/artists, music videos
  are on by default; books and people are off.
- **Also fill in missing metadata**: items with no TMDb/TVDb ID can't get artwork, so this also runs a
  "search for missing metadata" refresh (existing values are kept).
- **Retry after N days**: items where no image could be found anywhere aren't re-queried every night
  (default 7). The history is kept in `<data>/missing-primary-images/attempts.json` (item IDs + dates only).
- **Max items per run** (default 500) and **pause between items** (default 250 ms) keep the
  load on metadata providers reasonable.
- **Skip locked items** (default on).

Images come only from the providers enabled on each library (Library → Manage → Image fetchers),
so if a provider is disabled there, this plugin won't use it either.

## Compatibility

- **Required:** Jellyfin 12 (any 12.x) or Jellyfin 10.11. No other plugin is needed.
- **Optional plugins:** none. It uses the image providers you already enabled on each library (TMDb, TheTVDB, MusicBrainz, AudioDB and others, whichever are installed), so install those plugins and enable them under the library's image fetchers if you want them used.
- **Tested with:** Jellyfin 12.4 in Docker (the plugin loads and its settings page works). The 10.11 build is the same code built for .NET 9; installing it, updating from the old name and running the task were tested on Jellyfin 10.11.0.

## Security

- The plugin adds no web addresses of its own and shows nothing to people who aren't signed in.
- It never replaces an image or metadata you already have, and skips locked items by default. Use **Dry run** first to see what it would touch.
- Your library's item names and ids are sent to the image providers you enabled, the same as when Jellyfin fetches images itself; the plugin does not contact anything else.
- It keeps a small history file with item ids and dates only (`attempts.json`) so it doesn't ask again every night.

## Build / release

Requires the .NET 10 SDK (it also builds the .NET 9 target) and `zip`.

```bash
./build.sh
```

This builds both zips into `dist/` and adds them to `manifest.json` with their checksums.
`RELEASE_NUMBER=1 CHANGELOG="..." ./build.sh` builds 12.0.0.1 and 10.11.0.1 instead.

Releases are published from GitHub: **Actions → Publish release → Run workflow** on `main`, with the release
number (1 for 12.0.0.1 / 10.11.0.1) and a one-line changelog. The workflow runs `build.sh`, commits the zips
and `manifest.json` to `main`, checks the downloads, and creates the `v12.0.0.N` tag and release.

## License

[GPL-3.0](LICENSE)
