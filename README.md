<h1 align="center">OpenMove (Don't Panic Edition)</h1>

<p align="center">
  <b>Apps, games and a local AI for the reMarkable Paper Pro Move.</b><br>
  A launcher and 150+ offline apps that run next to the stock OS. No cloud, no account, no closed-source crap.
</p>

<p align="center">
  <a href="https://github.com/InstantlyMoist/OpenMove/releases/latest"><img alt="Latest release" src="https://img.shields.io/github/v/release/InstantlyMoist/OpenMove?label=release&color=black"></a>
  <a href="https://github.com/InstantlyMoist/OpenMove/actions/workflows/build.yml"><img alt="Build" src="https://github.com/InstantlyMoist/OpenMove/actions/workflows/build.yml/badge.svg"></a>
  <a href="LICENSE"><img alt="MIT licence" src="https://img.shields.io/badge/licence-MIT-black"></a>
  <img alt="reMarkable Paper Pro Move" src="https://img.shields.io/badge/device-Paper%20Pro%20Move-black">
  <img alt="reMarkable OS 3.29" src="https://img.shields.io/badge/reMarkable%20OS-3.29-black">
</p>

<p align="center">
  <a href="https://github.com/InstantlyMoist/OpenMove/releases/latest">Download</a> ·
  <a href="docs/install.md">Install guide</a> ·
  <a href="docs/apps.md">All apps</a> ·
  <a href="docs/configuration.md">Settings</a> ·
  <a href="docs/ai.md">Offline AI</a> ·
  <a href="docs/writing-apps.md">Write an app</a>
</p>

<p align="center">
  <a href="https://ko-fi.com/I2R22C8BSQ"><img src="https://ko-fi.com/img/githubbutton_sm.svg" alt="Support OpenMove on Ko-fi"></a>
</p>

<p align="center">
  <img src="docs/images/hero.png" alt="OpenMove on a reMarkable Paper Pro Move e-ink tablet: the offline AI chat writing code, the home screen with weather and news, the games tab, and chess against Stockfish" width="100%">
</p>

OpenMove (Don't Panic Edition) is an open-source launcher for the reMarkable Paper Pro Move. It adds a home screen, about
100 games, a web browser, a local AI model (llama.cpp), the Stockfish chess engine, Doom and offline
tools to the e-ink tablet, next to the stock software rather than instead of it.

The Paper Pro Move is nice hardware that mostly gets used as a notebook. I wanted more out of it,
so this adds a home screen with the weather, news and your day, plus games, tools, reference
books, a local AI model and a chess engine. Everything runs on the tablet. There's no account and
no tracking; it only goes online for things like weather and news. Your notebooks are one tap away.

A device you paid for should do what you want. Fork it, break it, make it better.

## Don't Panic Edition changes

This fork adds the following on top of upstream OpenMove:

<p><img src="docs/images/custom/sleepscreen.png" width="32%" /></p>

*Don't Panic, the motto emblazoned in friendly, reassuring letters on the cover of the Hitchhiker's Guide to the Galaxy, is not merely advice; it is a lifestyle. An unwritten rule in the unscrupulous bylaws of the universe, 'Don't Panic' serves as an essential reminder to all beings that, no matter how dire the situation, keeping one's towel firmly in grasp and one's wit as sharp as a Betelgeusian's mind blade will undoubtedly see them through even the blackest of holes."* (from the novel *The Hitchhiker's Guide to the Galaxy* by Douglas Adams)

- **Security Lock (Passcode)** — wake/boot PIN lock (`LockPage.qml`), salted SHA-256 PIN hash storage, SSH recovery.

<p>
  <img src="docs/images/custom/lockscreen.png" width="32%" />
  <img src="docs/images/custom/homescreen.png" width="32%" />
</p>

- **Library (EPUB Reader)** — stock-library EPUB reader (`EpubReader.qml`) with covers, page counts, hide, swipe/dictionary, per-book settings/position; PDFs handed to KOReader.

<p>
  <img src="docs/images/custom/library.png" width="32%" />
  <img src="docs/images/custom/book-cover.png" width="32%" />
</p>

- **NYC Subway** — uptown/downtown arrival countdown clock plus subway map (`Subway.qml`, `SubwayMap.qml`).

<p>
  <img src="docs/images/custom/subway-countdown.png" width="32%" />
  <img src="docs/images/custom/subway-map.png" width="32%" />
</p>

- **BBS** — Telnet BBS directory + terminal (`BBS.qml`, `BbsTerm.js`) via `bbs-session` daemon.

<p>
  <img src="docs/images/custom/bbs.png" width="32%" />
  <img src="docs/images/custom/bbs-connect.png" width="32%" />
  <img src="docs/images/custom/bbs-connected.png" width="32%" />
</p>

- **Gopher** — Gopher client (`Gopher.qml`) via `gopher-fetch` daemon/file protocol.

<p><img src="docs/images/custom/gopher.png" width="32%" /></p>

- **ISS Tracker** — landscape real time tracker of the International Space Station with city/reference data (`ISS.qml`).

<p><img src="docs/images/custom/iss.png?v=2" width="45%" /></p>

- **Calendar** — Daily Calendar synched to Google Calendar (requires secret url).
- **Radio Frequencies** — offline Survival-tab reference pages (Emergency nationwide, NYC Repeaters, Marine VHF, Airband).

<p>
  <img src="docs/images/custom/radio-frequencies.png" width="32%" />
  <img src="docs/images/custom/radio-frequencies-2.png" width="32%" />
</p>

See [`docs/custom-features.md`](docs/custom-features.md) for full details.

<table>
<tr>
<td width="42%"><img src="docs/images/demo.gif" alt="OpenMove on a reMarkable Paper Pro Move: the app list, games, chess, sudoku, the sleep screen, settings and the spirit level"></td>
<td>

What's in it:

- A home screen with the clock, weather, news, your day and your recent notebooks
- About 100 games and puzzles, including chess against Stockfish, sudoku you write with the pen, solitaire and Doom
- A Hint button in 84 games, and a warning when a game has no moves left
- A web browser made for e-ink, with hotel and train Wi-Fi login and an optional full Chromium mode
- Ten home screen themes, from a 1995 desktop and a green terminal to manga, cats and Bauhaus
- A local AI (llama.cpp + Qwen) for chat, news summaries and stories, fully offline
- Tools: notes, calendar, timers, calculator, converter, a spirit level, a ruler, a night-sky map
- Offline reference: survival and first aid, countries, the periodic table, books
- A newspaper PDF in your reMarkable library every hour
- Sleep that actually works, cover sleep and wake, quick settings, and settings for everything
- A phone page over Wi‑Fi to add feeds, shopping items, books and sleep screen pictures
- Updates from the tablet itself

</td>
</tr>
</table>

## Quick start

You need developer mode (SSH). On the Paper Pro family, **turning on developer mode
factory-resets the tablet**, so sync your notebooks first. Step by step: [docs/install.md](docs/install.md).

Download `openmove-<version>-aarch64.tar.gz` from [Releases](https://github.com/InstantlyMoist/OpenMove/releases/latest),
then with the tablet on USB (macOS or Linux):

```sh
tar xzf openmove-*-aarch64.tar.gz && cd openmove-*-aarch64
scripts/deploy.sh --default        # install, and make OpenMove the startup screen
scripts/fetch-models.sh            # optional: offline AI models (~1.4 GB; add --best for Gemma 4 E2B, +3.3 GB)
scripts/fetch-freedoom.sh          # optional: Doom data
```

On **Windows**: nothing extra to install, just Command Prompt. Step by step: [docs/install-windows.md](docs/install-windows.md).

Hold three fingers on the screen in the reMarkable interface to get to OpenMove. Swipe down from
the top-right corner and tap Notebooks to get back.

| Device | Status |
|---|---|
| reMarkable Paper Pro Move | Works, tested daily on OS 3.29.1 |
| reMarkable Paper Pro | Untested, needs changes for the bigger screen |
| reMarkable 1 / 2, Paper Pure | Not supported |

---

## A local AI on the reMarkable, fully offline

<table>
<tr>
<td width="44%"><img src="docs/images/ai-chat.gif" alt="A language model writing a poem on a reMarkable Paper Pro Move, offline, with llama.cpp"></td>
<td>

OpenMove runs [llama.cpp](https://github.com/ggml-org/llama.cpp) with Qwen 2.5 (and optionally Gemma 4 E2B) on the tablet's
own two ARM cores. No internet, no API key, nothing leaves the device. The recording on the left
is the tablet answering in real time.

- Chat: ask anything with the on-screen keyboard. Conversations are saved.
- News summaries: one tap gives a 2–3 sentence summary of an article, in the article's language.
- Ask Wiki: fetches a Wikipedia article and explains it like you're 10.
- Story Time and Adventure: a bedtime story and a text adventure, written as you play.

There are two models: Fast (0.5B, about 11 tokens/s) and Smart (1.5B, about 3 tokens/s). They're
small, so they get things wrong. Answer length, style and language are in Settings. Benchmarks and
what didn't work are in [docs/ai.md](docs/ai.md).

</td>
</tr>
</table>

<p align="center"><img src="docs/images/ai.png" alt="Offline AI apps on the reMarkable: chat, AI news summaries, Ask Wiki and Story Time" width="100%"></p>

## Chess against Stockfish

Chess runs Stockfish 17.1 on the tablet. At full strength it searches about 18 plies in 3 seconds
and will destroy you. There are easier levels lol. You can play white, black or a random side,
and the board shows legal moves.

## A web browser for e-ink

<p align="center"><img src="docs/images/browser.png" alt="Web browser on a reMarkable Paper Pro Move: Wikipedia in the text view, DuckDuckGo search results, a hotel Wi-Fi login form, and a full page rendered by Chromium" width="100%"></p>

The stock software has no browser. OpenMove has one with two engines:

- Text (default): pages become headings, paragraphs, lists, tables, links and forms, shown one
  screen at a time with Prev/Next or a swipe instead of scrolling. Reader mode drops menus, sidebars
  and cookie banners. A Wikipedia article is ready in about 0.4 s. Search goes to DuckDuckGo or
  Wikipedia; bookmarks, history and text size are kept.
- Full page (optional): headless Chromium runs on the tablet and the browser shows its rendering,
  so JavaScript, logins, menus and web apps work. You tap, scroll and type on it like a normal page,
  and a Desktop site switch is there for sites that hide things from phones (Discord's QR login).
  It's a separate 210 MB download from Browser › Settings, it only runs while you use it, and its
  memory is capped so it can't take the launcher down. Pages take 2–5 s; heavy sites take longer.

The text engine also opens the small web: gopher:// and gemini:// addresses become the same clean,
paged text, with working links and search boxes, and ASCII art kept. Gemini certificates are trusted
on first use and checked on every later visit.

Hotel, train and café Wi-Fi that wants you to log in first works too, which the stock software
can't do. The launcher notices the login page, shows "Wi-Fi needs login" on the home screen, and
opens it as a working form.

## Home screen

<p align="center"><img src="docs/images/home.png" alt="Two OpenMove home screen layouts on the reMarkable: headlines with Today, and the weekly weather forecast" width="100%"></p>

Clock, weather with a daylight bar, battery and moon phase up top, then nine favourite apps and
two panels:

- Top: headlines from your news feeds, a 7-day forecast, newly released AI models, or nothing.
- Bottom: Today (next holiday, shopping list, habits, quote of the day), 112 Nearby (emergency
  alerts, Netherlands only), or nothing.

Almost everything on it can be changed: which apps are on the tiles, a compact clock, which
status items show, and what the sleep screen shows. On first start it asks for your city, which
sets the weather, time zone, night sky and air quality.

### Themes

<p align="center"><img src="docs/images/themes-1.png" alt="OpenMove home screen themes on the reMarkable Paper Pro Move: a 1995 desktop, an early-2000s desktop, a 1990s handheld organiser, a manga theme and a cat theme" width="100%"></p>
<p align="center"><img src="docs/images/themes-2.png" alt="More OpenMove themes: a green terminal, one-bit black and white, Bauhaus poster, a paper notebook and flat colour tiles" width="100%"></p>

Ten themes besides the standard look change the home screen and the Apps page: Desktop 95,
Millennium, Pocket, Sakura, Whiskers, Terminal, One-Bit, Bauhaus, Field Notes and Tiles. Pick one in
Themes (in the Apps list, or Settings › Home screen) and it applies at once. Every theme keeps the
clock, weather, battery, headlines, your nine favourite apps and the Wi-Fi login notice, and every
other app looks the same as before.

A theme is a folder with two QML files and a preview picture, so you can make your own:
see [docs/themes.md](docs/themes.md).

**Fonts** changes the launcher's text font and its label and button font. Ten free fonts come with it
(Literata, Lora, Source Serif 4, Libre Baskerville, Playfair Display, Inter, Atkinson Hyperlegible, IBM Plex
Sans, Lexend, JetBrains Mono), and you can add your own `.ttf` or `.otf` on the phone page or over USB. See
[docs/configuration.md](docs/configuration.md#fonts).

**Languages**: OpenMove comes in English, Nederlands, Deutsch, Français and Español (Settings › Language). Each
language is one JSON file, so adding another is a matter of translating a file: see [docs/languages.md](docs/languages.md).

## Games and puzzles for e-ink

<table>
<tr>
<td width="40%"><img src="docs/images/games.gif" alt="Games on a reMarkable Paper Pro Move: backgammon, mahjong, traffic jam, roulette, water sort, nonograms, mill, reversi and cryptograms"></td>
<td>

About 100 games and puzzles made for e-ink: no animations, big tap targets, and each one
remembers where you left off.

- Board: chess, draughts, checkers, backgammon, Go 9×9, mill, mancala, reversi, hex, walls, four in a row and more, each with a computer opponent.
- Cards: 12 solitaires (Klondike, Spider, FreeCell, Yukon, Canfield, TriPeaks...), hearts, gin rummy, crazy eights.
- Casino and dice: blackjack, hold'em, video poker, roulette, craps, keno, liar's dice against bluffing bots, yacht, farkle. They share one chip balance.
- Puzzles: sudoku, killer sudoku, kakuro, nonograms, hitori, star battle, futoshiki, light up, traffic jam (40 levels, each checked by a solver), water sort, a maze you draw with the pen...
- Words: five-letter guessing, word hive, word ladder, cryptograms, jumble, hangman, trivia.
- Doom, on e-ink, with the [Freedoom](https://freedoom.github.io) data or your own WAD.

</td>
</tr>
</table>

<p align="center"><img src="docs/images/games.png" alt="More reMarkable games: solitaire, Doom, traffic jam, a maze drawn with the pen, hitori, roulette, word ladder and a text adventure" width="100%"></p>

### Hints, stuck detection and the pen

<p align="center"><img src="docs/images/hints.png" alt="Game hints on the reMarkable: a sudoku deduction, the next solitaire move, blackjack basic strategy and a safe square in minesweeper" width="100%"></p>

84 games have a Hint button. It rings one good move on the board and says why in a line: "Only 2
fits here: 1-9 minus its row, column and box" in sudoku, the next move that turns up a card in
solitaire, basic strategy in blackjack, the engine's move in chess. Puzzle hints are deductions
from the clues, not peeks at the answer; revealing a square is the last resort. You can switch the
button off.

Solitaires and puzzles also tell you when the game can't go anywhere any more ("No moves left"),
using a short look-ahead that never raises a false alarm. And you can write digits, letters and
marks straight into 15 puzzle grids with the pen; ink shows as fast as in the notebooks.

## In case the internet ends: offline reference

<p align="center"><img src="docs/images/know.png" alt="Offline survival guide, first aid, knots and a game rules sheet on the reMarkable" width="100%"></p>

Every game has a ? button with the full rules, so if WW3 ever comes you'll at least know how to
play all of them. There's also offline reference:

- Survival: survival guide (water, fire, shelter, food, signalling), first aid, wild edibles and
  their deadly look-alikes, field navigation, 12 knots with diagrams, Morse code (it can flash the front light).
- Reference: 195 countries, the solar system, a 314-event history timeline, 60 dinosaurs, 100 inventions,
  the periodic table, a math cheat sheet, a sky map for your location.
- Books: download from Project Gutenberg once, then read offline.

> The survival and first-aid guides are general reference, written with AI help and not checked
> by experts. Learn real first aid.

## Tools

<p align="center"><img src="docs/images/tools.png" alt="reMarkable tools: spirit level from the accelerometer, weather, night sky map and markets" width="100%"></p>

Notes with the pen, calculator, converter, timers, pomodoro, world clock, calendar with public
holidays, shopping list, habits, journal, flashcards, graphing, currency, markets...

The Sensors app uses hardware the stock software ignores: the accelerometer as a spirit level and
angle finder, an on-screen ruler you can calibrate, a room thermometer, battery health and the
pen's battery.

## Settings and sleep

Settings covers the home screen, power, region and units (12/24h, metric/imperial, week start),
hidden apps and start page, game options, keyboard layout, news sources, the AI and app data.
Swipe down from the top-right corner on any page for quick settings: light, Wi-Fi, auto-sleep,
sleep now.

The tablet sleeps when you press power, close the folio cover, or leave it alone for 15 minutes
(you can change that). Opening the cover wakes it. See [docs/configuration.md](docs/configuration.md).

Full list: [docs/apps.md](docs/apps.md).

## Updating, OS updates, uninstalling

- Update: Settings → Data & about → Check for updates, on the tablet. Or download a newer release
  and run `scripts/deploy.sh` again. Your settings and data stay.
- reMarkable OS updates: OpenMove copies its services into the new system while the tablet shuts
  down, so it should come back by itself. If it doesn't, run `scripts/repair.sh` from the
  release folder.
- Uninstall: `sh /home/root/rmshell/uninstall.sh` on the tablet.

## News and RSS feeds

Headlines on the home screen, a News app with a reader, and every hour a 4-page newspaper PDF
(The Daily Move) in your reMarkable library to scribble on. Pick sources in Settings › News from
the presets (world, UK, US, Canada, Australia, tech, science, sport, Dutch, German, French) or
add your own RSS feeds. See [docs/news.md](docs/news.md).

Settings › Phone page (off by default, PIN protected) lets you add feeds, shopping items, notes,
books and sleep screen pictures from a phone on the same Wi-Fi. See [docs/configuration.md](docs/configuration.md#phone-page).

## How it works

It's a Qt Quick app (C++ and QML) that draws through reMarkable's own e-paper backend, so it
refreshes like the stock UI. It runs as a systemd service that takes the screen over from the
reMarkable app and hands it back. Each app is one QML file; see [writing an app](docs/writing-apps.md)
and [building](docs/building.md).

## Status

Hobby project. It works on my tablet (Paper Pro Move, OS 3.29.1) and I use it every day, but:

- A lot of the games were built quickly and some will have bugs. Issues and PRs welcome.
- Other reMarkable models won't work without changes (screen size, input devices).
- You're messing with your tablet. It's all reversible, but it's on you.

## FAQ

### Does it work on the reMarkable Paper Pro, Paper Pure or reMarkable 2?
Not yet. It's built and tested on the Paper Pro Move. The Paper Pro is the same platform with a
bigger screen, so a port is mostly layout work; PRs welcome.

### Can it browse the web? Does it run Chrome?
Yes. The built-in Browser shows pages as clean text and handles forms, and an optional download adds
headless Chromium for sites that need JavaScript. Expect a few seconds per page in full mode; it's
a 2-core e-ink tablet. Some sites block automated browsers.

### Can it log in to hotel or train Wi-Fi?
Yes. It detects Wi-Fi that needs a login page and opens that page in the Browser. Simple form portals
work in the text view; portals that need JavaScript work in the full page mode.

### Does it work with reManager, Vellum, Toltec or xovi?
It doesn't need any of them. OpenMove installs with its own script over SSH and runs as its own
systemd service. A Vellum package is possible; open an issue if you want one.

### Does it replace the reMarkable software?
No. Your notebooks, sync and the stock interface stay as they are. OpenMove takes the screen when
you open it and hands it back when you leave.

### Will it brick my tablet?
It only adds files and services, and the uninstall script removes them. Developer mode itself is
the risky part: it factory-resets the tablet, so sync first.

### Does the AI need internet or an API key?
No. The models run on the tablet's own CPU. Internet is only used for weather, news and other
live data.

### Does it drain the battery?
It shouldn't. When it sleeps the tablet really suspends, the front light goes off, and it wakes
when you open the cover. Auto-sleep is on by default.

### Can I write my own apps?
Yes. An app is one QML file, and the guide has the building blocks: [docs/writing-apps.md](docs/writing-apps.md).

## Support

OpenMove is free and stays free. If you like it and want to chip in, a coffee is always nice.

<a href="https://ko-fi.com/I2R22C8BSQ"><img src="https://ko-fi.com/img/githubbutton_sm.svg" alt="Support OpenMove on Ko-fi"></a>

A star, a bug report or a new language helps too.

## Credits

Built on Qt, llama.cpp, Qwen, Stockfish, Chromium, doomgeneric, Freedoom, DejaVu and a lot of free
public APIs. See [docs/CREDITS.md](docs/CREDITS.md). OpenMove's own code is MIT.

Not affiliated with reMarkable. reMarkable and Paper Pro are their trademarks.
