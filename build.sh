#!/usr/bin/env bash
# Builds the plugin for each supported Jellyfin line and regenerates manifest.json
# (the Jellyfin plugin repository file).
#
#   ./build.sh                                   rebuilds the x.x.x.0 zips
#   RELEASE_NUMBER=1 CHANGELOG="Fix ..." ./build.sh  builds 12.0.0.1 and 10.11.0.1
#
# Releases are made by the "Publish release" workflow (.github/workflows/release.yml), which runs this script.
# manifest.json keeps every earlier version; this run's versions are added (or replaced) at the top.
#
# Plugin versions follow the Jellyfin line they target (10.11.0.x, 12.0.0.x). Jellyfin only
# offers a build whose targetAbi is <= the server version and picks the highest version, so a
# 12.x server gets the 12.0.0.x build and a 10.11 server never sees it. For a bug-fix release,
# bump the last number (RELEASE_NUMBER, e.g. 1 -> 12.0.0.1).
set -euo pipefail
cd "$(dirname "$0")"

# label | jellyfin package to compile against | plugin version | targetAbi (minimum server version)
# The v12 build compiles against 12.0.0 so it loads on every 12.x server.
N="${RELEASE_NUMBER:-0}"
if [[ ! "$N" =~ ^[0-9]+$ ]]; then echo "RELEASE_NUMBER must be a number, got: $N" >&2; exit 1; fi
BUILDS=(
  "12|12.0.0|12.0.0.$N|12.0.0.0"
  "10.11|10.11.0|10.11.0.$N|10.11.0.0"
)
CHANGELOG="${CHANGELOG:-Initial release}"
NAME="Missing Primary Images"
GUID="8f3c2a71-5d4e-4b9a-9c61-2e7f0a4d6b15"
# Where Jellyfin downloads the zips from. Override for testing.
BASE_URL="${BASE_URL:-https://raw.githubusercontent.com/kylerobi/Jellyfin-MissingImageFetcher/main/dist}"

TS="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
mkdir -p dist
NEW_VERSIONS=()

for b in "${BUILDS[@]}"; do
  IFS='|' read -r LABEL JF VER ABI <<<"$b"
  ZIP="MissingPrimaryImages_${VER}_jellyfin-${LABEL}.zip"
  STAGE="$(mktemp -d)"
  rm -rf src/bin src/obj
  dotnet build src -c Release -p:JellyfinVersion="$JF" -p:PluginVersion="$VER" -o "$STAGE/out" >/dev/null
  mkdir "$STAGE/pkg"
  cp "$STAGE/out/Jellyfin.Plugin.MissingPrimaryImages.dll" "$STAGE/pkg/"
  cat > "$STAGE/pkg/meta.json" <<JSON
{
  "category": "Metadata",
  "changelog": $(python3 -I -c 'import json,sys; print(json.dumps(sys.argv[1]))' "$CHANGELOG"),
  "description": "Scans your libraries for items without a Primary image and automatically fetches one.",
  "guid": "$GUID",
  "name": "$NAME",
  "overview": "Automatically fetch missing Primary images",
  "owner": "jellyfin-plugin-missing-primary-images",
  "targetAbi": "$ABI",
  "timestamp": "$TS",
  "version": "$VER",
  "status": "Active",
  "autoUpdate": true,
  "assemblies": ["Jellyfin.Plugin.MissingPrimaryImages.dll"]
}
JSON
  # Files must sit at the root of the zip: Jellyfin extracts it straight into the plugin folder.
  rm -f "dist/$ZIP"
  (cd "$STAGE/pkg" && TZ=UTC touch -d "2000-01-01" ./* && zip -qX "$OLDPWD/dist/$ZIP" ./*)
  MD5="$(md5sum "dist/$ZIP" | cut -d' ' -f1)"
  rm -rf "$STAGE"
  NEW_VERSIONS+=("$VER|$ABI|$BASE_URL/$ZIP|$MD5")
  echo "Built dist/$ZIP  (Jellyfin >= $ABI, md5 $MD5)"
done
rm -rf src/bin src/obj

# Add this run's versions to manifest.json (newest first), keeping every other version already listed.
python3 -I - "$GUID" "$NAME" "$CHANGELOG" "$TS" "${NEW_VERSIONS[@]}" <<'PY'
import json, os, sys
guid, name, changelog, ts, *builds = sys.argv[1:]
plugin = {
    "guid": guid,
    "name": name,
    "description": "Scans your libraries for items that have no Primary image (poster, cover, thumbnail) and asks your enabled image providers to fetch one. Never replaces existing images or metadata.",
    "overview": "Automatically fetch missing Primary images",
    "owner": "jellyfin-plugin-missing-primary-images",
    "category": "Metadata",
    "versions": [],
}
if os.path.exists("manifest.json"):
    old = next((p for p in json.load(open("manifest.json")) if p.get("guid") == guid), None)
    if old:
        plugin["versions"] = old.get("versions", [])
new = []
for b in builds:
    ver, abi, url, md5 = b.split("|")
    new.append({"version": ver, "changelog": changelog, "targetAbi": abi, "sourceUrl": url, "checksum": md5, "timestamp": ts})
versions = new + [v for v in plugin["versions"] if v["version"] not in {n["version"] for n in new}]
versions.sort(key=lambda v: tuple(int(x) for x in v["version"].split(".")), reverse=True)
plugin["versions"] = versions
with open("manifest.json", "w") as f:
    json.dump([plugin], f, indent=2)
    f.write("\n")
PY
echo "manifest.json written"
