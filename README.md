<p align="center">
  <img src="NovelScoreApp/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png" width="96" height="96" alt="NovelScore App Icon" />
</p>

<h1 align="center">NovelScore</h1>

<p align="center">
  An iOS EPUB reader that analyzes each chapter's mood on-device and automatically plays matching background music via Spotify (or exports a full-book Spotify playlist).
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
      <img src="docs/screenshots/library.png" width="100%" alt="Library" />
    </td>
    <td width="25%" align="center" valign="top">
      <img src="docs/screenshots/reader-paper.png" width="100%" alt="Reader (Paper)" />
    </td>
    <td width="25%" align="center" valign="top">
      <img src="docs/screenshots/reader-midnight.png" width="100%" alt="Reader (OLED Midnight)" />
    </td>
    <td width="25%" align="center" valign="top">
      <img src="docs/screenshots/settings.png" width="100%" alt="Settings & Reading Vibe" />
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
- **Demo Mode**: Includes a built-in 3-chapter sample EPUB and offline demo soundtrack so you can test the full flow immediately.

## Spotify Setup
1. Create an app in the [Spotify Developer Dashboard](https://developer.spotify.com/dashboard) (requires Spotify Premium).
2. Add Redirect URI: `novelscore://spotify-callback`.
3. Copy your **Client ID** into **NovelScore -> Settings -> Spotify Client ID** and tap **Connect Spotify**.
