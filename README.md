<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/banner-dark.png" />
    <source media="(prefers-color-scheme: light)" srcset="docs/banner.png" />
    <img src="docs/banner.png" width="100%" alt="NovelScore — Chapter-aware soundtracks for your EPUBs" />
  </picture>
</p>

<p align="center">
  An iOS EPUB reader that analyzes each chapter's mood on-device and automatically plays matching background music from a built-in 30-track royalty-free library (or optionally via Spotify).
</p>

<p align="center">
  <a href="https://beitoshi.github.io/novelscore/">Website</a> ·
  <a href="https://beitoshi.github.io/novelscore/privacy.html">Privacy Policy</a> ·
  <a href="https://beitoshi.github.io/novelscore/support.html">Support</a>
</p>

## Screenshots

<table>
  <tr>
    <th width="25%" align="center">Library</th>
    <th width="25%" align="center">Reader (Paper)</th>
    <th width="25%" align="center">Reader (Midnight)</th>
    <th width="25%" align="center">Settings</th>
  </tr>
  <tr>
    <td width="25%" align="center" valign="top">
      <img src="docs/screenshots/v2/library.png" width="100%" alt="Library" />
    </td>
    <td width="25%" align="center" valign="top">
      <img src="docs/screenshots/v2/reader-paper.png" width="100%" alt="Reader (Paper)" />
    </td>
    <td width="25%" align="center" valign="top">
      <img src="docs/screenshots/v2/reader-midnight.png" width="100%" alt="Reader (OLED Midnight)" />
    </td>
    <td width="25%" align="center" valign="top">
      <img src="docs/screenshots/v2/settings.png" width="100%" alt="Settings & Reading Vibe" />
    </td>
  </tr>
  <tr>
    <td width="25%" align="center" valign="top"><sub>Bookshelf &amp; EPUB import</sub></td>
    <td width="25%" align="center" valign="top"><sub>Minimized music pill</sub></td>
    <td width="25%" align="center" valign="top"><sub>True OLED black &amp; controls</sub></td>
    <td width="25%" align="center" valign="top"><sub>Reading Music Vibe presets</sub></td>
  </tr>
</table>

## Features
- **EPUB Reader**: Pure-Swift ZIP & EPUB 2/3 parser with **Curl** (Apple Books–style page flip), **Fade** (sequential fade-out/fade-in), and **Scroll** reading modes, Paper/Sepia/Charcoal/true-OLED Midnight themes, chapter drawer with current-chapter highlight, and non-intrusive minimizable bottom music controls.
- **On-Device Mood Analysis**: Uses Apple Intelligence (`FoundationModels` on iOS 26+) with an always-available `NaturalLanguage` + literary pacing fallback.
- **Configurable Reading Music Vibe**: Choose between **Dynamic**, **Chill & Lo-Fi**, **Calm Ambient**, and **Cinematic Score** in Settings or per book.
- **Spotify Integration**: OAuth 2.0 PKCE authentication, automatic chapter soundtrack switching, foreground playback state sync, instrumental/ambient ranking, and full-book playlist export (`POST /v1/me/playlists` + `POST /v1/playlists/{id}/items`).
- **Built-In Soundtrack Library (Zero Sign-In)**: Includes 30 curated, offline-capable tracks by **HoliznaCC0** (CC0 1.0 Lo-Fi), **Scott Buckley** (CC-BY 4.0 Ambient & Cinematic), and **Kevin MacLeod** (CC-BY 4.0) with smooth 1.5s crossfades, background playback, and Lock Screen controls — plus a 3-chapter sample EPUB so you can start reading immediately.

## Music Credits & Licensing
NovelScore's built-in soundtrack tracks are composed by **HoliznaCC0** ([freemusicarchive.org/music/holiznacc0](https://freemusicarchive.org/music/holiznacc0/), [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/)), **Scott Buckley** ([scottbuckley.com.au](https://www.scottbuckley.com.au/library/), [CC-BY 4.0](https://creativecommons.org/licenses/by/4.0/)), and **Kevin MacLeod** ([incompetech.com](https://incompetech.com/), [CC-BY 4.0](https://creativecommons.org/licenses/by/4.0/)). See [LICENSES/MUSIC_ATTRIBUTIONS.md](LICENSES/MUSIC_ATTRIBUTIONS.md) and **Settings -> Music Credits & Licenses** in the app for the full track-by-track attribution list.

## Spotify Setup (Optional)
1. Create an app in the [Spotify Developer Dashboard](https://developer.spotify.com/dashboard) (requires Spotify Premium).
2. Add Redirect URI: `novelscore://spotify-callback`.
3. Copy your **Client ID** into **NovelScore -> Settings -> Spotify Client ID** and tap **Connect Spotify**.
