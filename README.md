# NovelScore

An iOS EPUB reader that analyzes each chapter's mood on-device and automatically plays matching background music via Spotify (or exports a full-book Spotify playlist).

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
