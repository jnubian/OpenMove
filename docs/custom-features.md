# Custom Features (OpenMove fork)

This fork adds several user-facing apps and utilities to OpenMove (`rmshell`). They are designed for the reMarkable tablet UI (QML) and follow the existing app/navigation patterns.

## Home Screen

<p><img src="images/custom/homescreen.png" width="49%" /></p>

*Don't Panic, the motto emblazoned in friendly, reassuring letters on the cover of the Hitchhiker's Guide to the Galaxy, is not merely advice; it is a lifestyle. An unwritten rule in the unscrupulous bylaws of the universe, 'Don't Panic' serves as an essential reminder to all beings that, no matter how dire the situation, keeping one's towel firmly in grasp and one's wit as sharp as a Betelgeusian's mind blade will undoubtedly see them through even the blackest of holes."* (from the novel *The Hitchhiker's Guide to the Galaxy* by Douglas Adams)

## Security Lock (Passcode)

**Files:** `rmshell/qml/LockPage.qml`

A PIN lock screen for wake/boot protection.

- **Setup:** first use (no PIN stored) prompts you to enter and confirm a PIN.
- **Unlock:** enter the PIN to continue.
- **Storage:** the PIN is not stored in plain text; only a salted SHA-256 hash is saved to `data/lockpin.json` via `sys.writeData`.
- **Enable/disable:** controlled by `power.lockOnWake` (when enabled, the lock is shown on wake/boot).
- **Recovery (owner, via SSH):** remove `data/lockpin.json` or set `power.lockOnWake=false` to regain access if the PIN is forgotten.

<p><img src="images/custom/lockscreen.png" width="49%" /></p>

## Sleep Screen

<p><img src="images/custom/sleepscreen.png" width="49%" /></p>

## Library (EPUB Reader)

**Files:** `rmshell/qml/EpubReader.qml`, `rmshell/epub-fetch.sh`, `rmshell/units/epub-fetch.service`

Read EPUBs from the stock reMarkable library without leaving OpenMove.

- **Library view:** lists EPUB documents from the device library, with cover, title, page count, and duplicate collapsing.
- **Open/read:** extracts and renders EPUB text for reading on-device.
- **Hide items:** library rows can be hidden (persisted across restarts in `epub_hidden`).
- **Reading controls:** tap to show/hide controls; swipe to turn pages; word lookup/dictionary support.
- **Per-book state:** remembers reading settings/position per book (font/size/margins/spacing/bold/alignment/page).
- **PDFs:** PDFs are handed off to KOReader (no built-in PDF renderer in the launcher).

<p>
  <img src="images/custom/library.png" width="49%" />
  <img src="images/custom/book-cover.png" width="49%" />
</p>

## NYC Subway

**Files:** `rmshell/qml/Subway.qml`, `rmshell/qml/SubwayMap.qml`

Uptown/downtown arrival countdown clock plus subway map.

- **Live countdowns:** shows uptown/downtown platform countdowns (minutes / “NOW”).
- **Data source:** MTA-derived feed via `https://nyc-subway-status.com/api/stops/roosevelt-island`.
- **Refresh:** manual Refresh button plus automatic periodic refresh (60s timer).
- **Status:** shows LIVE/CACHED/OFFLINE/LOADING and last fetch time.
- **Line styling:** route colors (e.g. F/R) for quick scanning.
- **Map:** includes a subway map view (`SubwayMap.qml`).

<p>
  <img src="images/custom/subway-countdown.png" width="49%" />
  <img src="images/custom/subway-map.png" width="49%" />
</p>

## BBS (Telnet)

**Files:** `rmshell/qml/BBS.qml`, `rmshell/qml/BbsTerm.js`, `rmshell/bbs-session.sh`, `rmshell/units/bbs-session.service`

A Telnet BBS browser/terminal for the reMarkable.

- **Directory:** loads the Telnet BBS Guide brief list (cached locally for offline reuse).
- **Connect:** opens a BBS through the `bbs-session` daemon (`busybox telnet`); QML does not spawn processes directly.
- **Terminal view:** renders terminal output, supports typing and special keys (Enter, Backspace, Esc, Ctrl+C, Tab, arrows).
- **Layout:** works in portrait/landscape; keyboard is scaled for the screen and can be adjusted.
- **Session handling:** output is polled from the daemon and replayed/resized when orientation changes.

<p>
  <img src="images/custom/bbs.png" width="49%" />
  <img src="images/custom/bbs-connect.png" width="49%" />
</p>
<p>
  <img src="images/custom/bbs-connected.png" width="49%" />
</p>

## Gopher

**Files:** `rmshell/qml/Gopher.qml`, `rmshell/gopher-fetch.sh`

A Gopher (port 70) client.

- **Browsing:** navigate gopher menus and open text items.
- **Daemon-backed fetch:** requests are written to `data/gopher-request.json`; results are returned as chunked text (`data/gopher-r<N>.json`) plus a manifest (`data/gopher-result.json`).
- **Navigation:** back/history, menu paging, text paging.
- **Input:** supports typed address/query flows for selectors/search prompts.

<p><img src="images/custom/gopher.png" width="49%" /></p>

## ISS Tracker

**Files:** `rmshell/qml/ISS.qml`, `rmshell/qml/CityData.js`

Landscape real time tracker of the International Space Station with city/reference data.

- **Live position:** shows the International Space Station location on a map view.
- **Map controls:** landscape-friendly map with zoom/city focus.
- **Context:** displays orbital/path information and relevant ISS details (including ham radio frequencies/UTC/time-related info as implemented).
- **Data:** uses local city/reference data (`CityData.js`) for map/city navigation.

<p><img src="images/custom/iss.png" width="49%" /></p>

## Calendar

**Files:** `rmshell/qml/CalendarPage.qml`

Daily Calendar synched to Google Calendar (requires secret url).

- **Upcoming events:** shows the next 8 deduped upcoming events.
- **Day view:** tap a day to see only that day’s events.
- **Past events:** past events remain browsable.

## Radio Frequencies

**Files:** `rmshell/qml/RadioFrequencies.qml`, `rmshell/qml/RadioData.js`, `rmshell/qml/RadioList.qml`, `rmshell/qml/NyEmergencyFrequencies.qml`, `rmshell/qml/NyRepeaters.qml`, `rmshell/qml/MarineVHF.qml`, `rmshell/qml/Airband.qml`

Offline radio frequency reference pages (separate from the streaming Radio app).

- **Location in UI:** Radio Frequencies entry in the **Survival** tab (streaming Radio remains under Everyday).
- **Pages included:**
  - **Emergency Frequencies** (nationwide: NOAA/NWS, FEMA/SHARES, disaster/Red Cross, USCG, civil air distress, COSPAS-SARSAT, GMRS/FRS/MURS/CB)
  - **NYC Repeaters** (common UHF/VHF ham repeaters + NOAA weather)
  - **Marine VHF** (channels 16/9/13/22A etc.)
  - **Airband** (JFK/LGA/EWR/TEB/NYC area)
- **Offline:** data is static/local in `RadioData.js` and rendered via shared `RadioList.qml`.

<p>
  <img src="images/custom/radio-frequencies.png" width="49%" />
  <img src="images/custom/radio-frequencies-2.png" width="49%" />
</p>

## Notes

- These apps follow the OpenMove pattern: QML UI in `rmshell/qml/` with small daemons/shell helpers for work QML cannot do directly (processes, parsing/extraction, network helpers where needed).
- Some features depend on device services/scripts (`bbs-session`, `epub-fetch`, `gopher-fetch`) being installed/enabled on the tablet.
