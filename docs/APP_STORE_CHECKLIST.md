# NovelScore — App Store Release Checklist

This checklist covers everything needed to submit **NovelScore** to the iOS App Store as a **Free** app (**$99/year** Apple Developer Program, **$0/month** ongoing infrastructure).

---

## 1. Enable GitHub Pages (Free Privacy Policy & Support URLs)

1. Push the `docs/` folder to `main` on `beitoshi/novelscore`.
2. On GitHub, open **Repository → Settings → Pages**.
3. Under **Build and deployment**:
   - **Source:** `Deploy from a branch`
   - **Branch:** `main` / `/docs`
   - Click **Save**.
4. Wait ~1–2 minutes and verify all three URLs load cleanly:
   - Landing page: `https://beitoshi.github.io/novelscore/`
   - Privacy Policy URL *(required in App Store Connect)*: `https://beitoshi.github.io/novelscore/privacy.html`
   - Support URL *(required in App Store Connect)*: `https://beitoshi.github.io/novelscore/support.html`

---

## 2. Apple Developer Account & Bundle ID Check

1. Enroll in the [Apple Developer Program](https://developer.apple.com/programs/) (**$99 USD/year**, Individual account is fine).
2. In **App Store Connect → Apps → + New App**, check if `com.novelscore.app` is available.
   - If another developer has already claimed `com.novelscore.app` globally, register a unique reverse-DNS Bundle ID in **Certificates, Identifiers & Profiles → Identifiers** (for example: `io.github.beitoshi.novelscore` or `com.beitoshi.novelscore`), and update `PRODUCT_BUNDLE_IDENTIFIER` in `NovelScore.xcodeproj/project.pbxproj` + `CFBundleURLName` in `NovelScoreApp/Resources/Info.plist`.

---

## 3. Pre-Submission Code Polish (Completed)

1. **[x] Tuck Spotify Client ID setup behind an "Advanced Integrations" disclosure** (`SettingsView.swift`):
   - Reading Music Vibe and the 30-track Built-In Library now lead Settings cleanly, with optional Spotify setup collapsed under `Advanced Integrations → Spotify (Optional)`.
2. **[x] Set `ITSAppUsesNonExemptEncryption = false`** (`Info.plist`):
   - Skips the manual Export Compliance questionnaire on TestFlight and App Store uploads.
3. **[x] Add explicit iPhone & iPad `UISupportedInterfaceOrientations`** (`Info.plist`):
   - Clears Xcode's iPad multitasking orientation validation warning.
4. **[x] Bundle & License Hygiene** (`Info.plist` & `MusicCreditsView.swift`):
   - `UIFileSharingEnabled` is `<false/>`, `UIBackgroundModes` includes `audio`, and **Settings → Music Credits & Licenses** lists all 30 tracks with clickable links to HoliznaCC0 (`CC0 1.0`), Scott Buckley (`CC-BY 4.0`), and Kevin MacLeod (`CC-BY 4.0`).

---

## 4. App Store Connect Metadata (Copy & Paste)

- **App Name:** `NovelScore` *(or `NovelScore: EPUB Music Reader` if `NovelScore` is taken)*
- **Subtitle** *(max 30 chars)*: `EPUB Reader & Mood Soundtracks`
- **Primary Category:** `Books`
- **Secondary Category:** `Entertainment` *(optional)*
- **Pricing:** `Free` (`$0.00`)
- **Age Rating:** `4+` (No objectionable content; users import their own local files)
- **Privacy Policy URL:** `https://beitoshi.github.io/novelscore/privacy.html`
- **Support URL:** `https://beitoshi.github.io/novelscore/support.html`
- **Marketing URL** *(optional)*: `https://beitoshi.github.io/novelscore/`

### App Privacy Questionnaire
- **Data Collection:** Select **"No, we do not collect data from this app"** -> displays **"Data Not Collected"** on your App Store listing.

### Promotional Text *(max 170 chars, editable without app update)*
> Read your DRM-free EPUBs with automatic, chapter-aware background music analyzed 100% on-device — featuring 30 built-in lo-fi, ambient, and cinematic tracks.

### Description
> NovelScore turns every chapter into an immersive reading experience by pairing your DRM-free EPUBs with matching background music — automatically and privately on your iPhone.
>
> • ON-DEVICE MOOD ANALYSIS
> NovelScore reads the tone, setting, and pacing of each chapter locally on your device using Apple Intelligence and on-device NLP. Your books and reading history never leave your iPhone.
>
> • 30 BUILT-IN ROYALTY-FREE TRACKS (ZERO SIGN-IN)
> Start reading immediately with 30 curated tracks spanning Chill & Lo-Fi, Calm Ambient, and Cinematic Score — complete with smooth 1.5-second crossfades, background playback, and Lock Screen controls.
>
> • CHOOSE YOUR READING VIBE
> Prefer steady lo-fi beats while you read, or dramatic orchestral scores that rise with the plot? Switch between Dynamic, Chill & Lo-Fi, Calm Ambient, and Cinematic Score globally or per book.
>
> • FOCUSED KINDLE-STYLE READER
> Enjoy Apple Books–style Page Curl, Sequential Fade, or Scroll reading modes, four themes (Paper, Sepia, Charcoal, and true-OLED Midnight), customizable typography, a chapter drawer with mood badges, and a minimizable music pill that stays out of your way.

### Keywords *(max 100 chars, no spaces after commas)*
`epub,ebook,reader,books,music,soundtrack,lofi,ambient,reading,mood,novel,offline`

---

## 5. App Review Notes (Copy & Paste into App Store Connect)

> Thank you for reviewing NovelScore!
>
> 1. **No Account Required:** NovelScore works immediately out of the box with zero sign-in.
> 2. **Quick Test Steps:**
>    - On the Library screen, tap the **sparkles icon** in the top-right toolbar (or **Sample Book**) to load the included 3-chapter DRM-free sample EPUB (*The Lantern Keeper's Ledger*).
>    - NovelScore will automatically analyze Chapter 1 on-device and begin playing a matching track from the 30-track Built-In Library.
>    - Tap the center of the page to reveal the reader controls, tap the **music pill** to inspect the detected mood or switch tracks, or open **Settings** (top-left pill) to switch **Reading Music Vibes**.
> 3. **Audio Licensing & Attribution:** All 30 bundled tracks are licensed under CC0 1.0 (HoliznaCC0) or CC-BY 4.0 (Scott Buckley, Kevin MacLeod). Full per-track credits and clickable creator/license links are visible inside the app under **Settings → Music Credits & Licenses** and in the Chapter Soundtrack sheet.

---

## 6. App Store Screenshots & Archive Upload

1. **Required Screenshot Sizes:**
   - Capture full-resolution screenshots directly from the **iPhone 18 Pro Max** simulator (`1320×2868` / `6.9"` display — do **not** downscale to `600px` for App Store Connect!).
   - Optionally capture **iPad Pro 13-inch (M5)** screenshots if `TARGETED_DEVICE_FAMILY` remains `"1,2"` (iPhone + iPad).
2. **Archive & Distribute in Xcode:**
   - Select **Any iOS Device (arm64)** as the run destination.
   - Run **Product → Archive**.
   - In the Organizer window, click **Distribute App → App Store Connect → Upload**.
   - Run a quick **TestFlight** sanity check on your iPhone 18 Pro Max, then submit for App Review.
