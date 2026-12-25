# VODeck REAPER 7 Bridge

MIT-licensed Lua ReaScript (`VODeck_Import_And_Sync.lua`) for two-way `.rpp` dialogue round-tripping between **REAPER 7** and a local HTTP bridge (`http://127.0.0.1:17835` by default).

- **Pull (`NO`):** Calls `POST /api/export/reaper` and opens the returned `.rpp` with speaker tracks, `$region` markers, and stacked take lanes.
- **Sync back (`YES`):** Saves your active `.rpp` and calls `POST /api/import/reaper` so your chosen takes and edge trims round-trip back.

Zero external Lua libraries required. It uses your OS `curl` / `curl.exe`.

## Install

### Via ReaPack (Recommended)

1. Open **Extensions -> ReaPack -> Import repositories...**
2. Paste this URL:
   ```text
   https://raw.githubusercontent.com/vodeck-dev/vodeck-reaper/main/index.xml
   ```
3. Run **Extensions -> ReaPack -> Browse packages**, install **VODeck: Import & Sync Dialogue Take Lanes (.rpp)**, and trigger it from the Action List.

### Manual

Copy `VODeck_Import_And_Sync.lua` into your REAPER `Scripts/` folder, then load it via **Actions -> Show Action List -> New Action -> Load ReaScript...**.

## Standalone Local API Contract

The script reads `VODECK_URL` (default `http://127.0.0.1:17835`). You can point it at your own local script or tool server if you implement these two endpoints:

| Action | Request | Expected JSON Response |
| :--- | :--- | :--- |
| Pull `.rpp` | `POST /api/export/reaper` with `{}` | `{ "rpp_path": "/path/to/session.rpp", "regions": 42 }` |
| Sync `.rpp` | `POST /api/import/reaper` with `{ "rpp_path": "/path/to/active.rpp" }` | `{ "updated_lines": 12 }` (or `"updated"`) |

## Pairing with VODeck Desktop (Commercial Disclosure)

This ReaScript and ReaPack repository are free and MIT-licensed. They connect to **VODeck**, our paid Windows desktop workstation for game voice-over production (matching long actor recordings to scripts, flagging misreads and clipping offline, leveling clips, and exporting non-destructive REAPER `.rpp` take-lane sessions).

- **Free Trial:** Up to 15 lines at 48 kHz plus the Tavern Demo.
- **Paid Licenses:** $69 Indie, $199 1-Seat Studio, or $499 5-Seat Studio (one-time purchase).
- **Learn more:** [https://vodeck.dev/](https://vodeck.dev/?utm_source=reapack&utm_medium=readme&utm_campaign=exp_sidecars)

## License

MIT. See [LICENSE](LICENSE).
