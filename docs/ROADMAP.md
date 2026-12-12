# NovelScore Product Positioning & Roadmap

## Positioning

NovelScore is a native, offline-first iOS EPUB reader that pairs every chapter with mood-matched background music—without requiring user accounts, cloud servers, or streaming subscriptions.

### Target Audience
NovelScore is built for readers of **DRM-free EPUBs**, including:
- **Calibre**, **Standard Ebooks**, and **Project Gutenberg** libraries
- **Indie fantasy, sci-fi, and fiction** (DRM-free ebook bundles and direct author releases)
- **Web-novel, light-novel, and fanfiction** readers importing `.epub` files on iPhone and iPad

### Core Architecture Principles
- **100% On-Device Privacy:** EPUB parsing, library persistence, bookmarks, and chapter mood scoring (`FoundationModels` + `NaturalLanguage`) run strictly on-device. Book text never leaves the user's iPhone.
- **Zero-Friction First Minute:** A 30-track CC0 1.0 / CC-BY 4.0 soundtrack library is bundled in the app so playback works immediately offline with zero sign-in.
- **$0/Month Infrastructure:** No backend servers, no external LLM API keys, and no user tracking.

---

## Roadmap

### v1.0 — App Store Launch
- [x] EPUB 2/3 parser & Material Design 3 reader (Curl, Fade, Scroll; Paper, Sepia, Charcoal, true-OLED Midnight)
- [x] On-device mood analysis (`FoundationModels` + `NaturalLanguage` fallback)
- [x] Configurable Reading Music Vibes (`Dynamic`, `Chill & Lo-Fi`, `Calm Ambient`, `Cinematic Score`)
- [x] 30-track multi-composer built-in library (HoliznaCC0, Scott Buckley, Kevin MacLeod) with 1.5s crossfades & Lock Screen controls
- [x] Next-chapter soundtrack prefetching with in-flight coalescing & Low Power / thermal guards
- [x] GitHub Pages site (`Privacy Policy`, `Support`) & App Store Connect checklist
- [ ] Apple Developer enrollment, full-res `6.9"` App Store screenshots, TestFlight, and App Store review submission

### v1.1 — Streaming & Sound Packs
- [ ] **Apple Music (`MusicKit`) Integration:** Native one-tap iOS authorization for Apple Music subscribers
- [ ] **Downloadable Themed Sound Packs:** Optional free genre packs (*Rain & Ambience*, *Cozy Study Lo-Fi*, *Dark Mystery*, *Epic Fantasy*) via Apple On-Demand Resources or Cloudflare R2 so the base app stays compact

### v1.2 — Reader & Ecosystem Polish
- [ ] **iPad Layout Polish:** Multi-column reading layout and split-view chapter/soundtrack sidebar
- [ ] **Reading Timer & Sleep Fade-Out:** Gentle volume fade-out for bedtime reading
- [ ] **Custom Ambient Mixing:** Optional subtle rain/fireplace texture layer alongside music
