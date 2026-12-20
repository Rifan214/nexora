# Nexora — Self-Hosted Android & FastAPI Media Downloader

![Release](https://img.shields.io/badge/release-v1.0.0-e11d48?style=flat-square)
![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?style=flat-square&logo=flutter&logoColor=white)
![FastAPI](https://img.shields.io/badge/FastAPI-Python%203.12+-009688?style=flat-square&logo=fastapi&logoColor=white)
![yt-dlp](https://img.shields.io/badge/powered%20by-yt--dlp%20%2B%20FFmpeg-ff0000?style=flat-square)
![Android](https://img.shields.io/badge/platform-Android%2010+-3DDC84?style=flat-square&logo=android&logoColor=white)

**Nexora** is an open-source, self-hosted **video and audio downloader** built with a modern **Flutter Android app** and a **FastAPI + yt-dlp + FFmpeg backend**. Download high-quality videos (up to 4K when available) and MP3 audio from **YouTube, TikTok, Instagram, X/Twitter, Facebook, Reddit, Hanime, Danbooru, and Rule34Video** — with real-time WebSocket progress, batch URL import, Android Share Sheet support, and privacy-first ephemeral cookie sessions.

> Run the lightweight FastAPI backend on your PC or home server and control everything from your Android phone — no ads, no third-party tracking servers, no bloated web wrappers.

---

## Supported Platforms

| Platform | Public Downloads | Session / Cookie Support | Formats |
| :--- | :---: | :---: | :--- |
| **YouTube** | Yes (including Playlists) | Not required | Adaptive video + audio merged via FFmpeg, MP3 audio |
| **Instagram** | Yes | Optional user session (`Instagram-Session-ID`) | Reels & videos (MP4), audio |
| **X / Twitter** | Yes | Optional user session (`X-Session-ID`) | Videos (HLS / MP4, canonical `/video/N` URL normalization), audio |
| **TikTok** | Yes | Optional user session (`TikTok-Session-ID`) | Videos (MP4), audio |
| **Facebook** | Yes | Optional server-side env cookie file | Reels & videos (SD/HD MP4) |
| **Reddit** | Yes | Optional server-side env cookie file | Videos & audio (`v.redd.it`, `redd.it`) |
| **Hanime** | Yes | Not required | Dedicated HLS adapter |
| **Danbooru** | Yes | Not required | Dedicated JSON API adapter (video / media) |
| **Rule34Video** | Yes | Not required | Dedicated progressive MP4 adapter with strict CDN & SSRF validation |

---

## Key Features

- **Quality-First Media Selection** — Inspects metadata and selects playback-friendly H.264/AAC MP4 streams (falling back to adaptive video + best audio merged with FFmpeg).
- **Batch Import with Auto-Fix** — Paste dozens of links at once (even mixed with notes, comments, or duplicate URLs) and let **Auto-Fix** extract clean, valid HTTP/HTTPS URLs automatically.
- **YouTube Playlist Import** — Preview playlist entries, toggle individual items (Select All / Clear / Invert), and send selected videos straight into Batch Import.
- **Android Share Sheet Integration** — Share a link directly from YouTube, Instagram, TikTok, X, Reddit, or a browser into Nexora for instant analysis.
- **Privacy-First Ephemeral Cookie Sessions** — Import `cookies.txt` (Netscape), JSON exports, or manual tokens locally for Instagram, X/Twitter, and TikTok. Sessions expire automatically, raw cookies are never logged, and only an opaque session ID is stored in Android secure storage.
- **Real-Time Progress & Queue Management** — Live download status, transfer speed, ETA, cancel, retry, and automatic temporary-file cleanup over WebSocket.
- **Persistent Local History** — SQLite-backed download history with search, media-type filters (`All / Videos / Audio`), instant platform filter chips, and inline `Newest / Oldest` sorting.
- **Context-Aware Error Taxonomy** — Unified 7-category error reporting that distinguishes missing cookies, expired sessions, unavailable media, rate limits, and upstream server failures — with direct one-tap recovery when authentication is needed.
- **Custom 5-Palette Theme Engine** — Dark & Light modes with 5 accent palettes (**Coral Crimson Red** default, Monochrome, Emerald, Copper, Violet) and built-in **Backend Server** configuration right in Settings (no rebuild needed when your LAN IP changes).
- **Security Hardening** — Strict URL validation, exact hostname matching, redirect-hop verification, DNS/socket-level SSRF protection for custom adapters, and isolated guest vs. authenticated extraction caches.

---

## Architecture

```text
┌─────────────────────────────┐         REST + WebSocket          ┌──────────────────────────────────────┐
│    Nexora Android Client    │ ◄───────────────────────────────► │      Self-Hosted FastAPI Backend     │
│  Flutter • Riverpod • Dio   │   /media/info • /media/download   │  yt-dlp • FFmpeg • Custom Adapters   │
│  SQLite • Share Sheet       │   /ws/jobs/{id} • /files/{id}     │  Session Manager • Cleanup Scheduler │
└─────────────────────────────┘                                   └──────────────────────────────────────┘
```

### Repository Structure

```text
Nexora/
├── backend/    # FastAPI server, platform adapters, quality selector, cleanup worker, pytest suite
├── mobile/     # Flutter Android application, Material 3 UI, Riverpod providers, widget tests
└── README.md
```

---

## Requirements

### Backend Host
- **Python 3.12+**
- **FFmpeg** installed and available on `PATH` (required for adaptive video+audio merging and MP3 conversion)
- Optional: Playwright / Chromium only if needed by deployments enabling the Hanime signature provider

### Android Client
- **Android 10 (API 29) or newer** (for scoped MediaStore saves into `Download/Nexora/`)
- **Flutter SDK** with Dart `>=3.6.0 <4.0.0` (only required if building from source)

---

## Getting Started

### 1. Start the Self-Hosted Backend

```bash
cd backend
python -m venv .venv
```

Activate the virtual environment:
- **Windows (PowerShell):** `.\.venv\Scripts\Activate.ps1`
- **Linux / macOS:** `source .venv/bin/activate`

Install dependencies, configure environment variables, and start the server:

```bash
python -m pip install -e ".[dev]"
cp .env.example .env
uvicorn app.main:app --host 0.0.0.0 --port 8000
```

Verify the server is running by opening `http://<YOUR_LAN_IP>:8000/health` (for example `http://192.168.1.22:8000/health`).

### 2. Install & Connect the Android App

- **Option A — Install prebuilt APK:** Download the latest `app-release.apk` from [GitHub Releases](https://github.com/Rifan214/nexora/releases) and install it on your Android device.
- **Option B — Run from source:**

```bash
cd mobile
flutter pub get
flutter run \
  --dart-define=NEXORA_API_BASE_URL=http://10.0.2.2:8000 \
  --dart-define=NEXORA_WS_BASE_URL=ws://10.0.2.2:8000
```

> Use your computer's LAN IP (instead of `10.0.2.2`) when testing on a physical phone.

### 3. Configure Backend Server in App

Open **Settings → Backend Server** in Nexora, enter your backend machine's **Server Address** (e.g. `192.168.1.22`) and **Port** (`8000`), tap **Test Connection**, and then **Save**. You can switch backend IPs anytime without rebuilding the APK.

---

## Building a Signed Release APK

Android release builds require a signing keystore so future versions can update in place without uninstalling the app.

1. Copy the template config:
   ```bash
   cp mobile/android/key.properties.example mobile/android/key.properties
   ```
2. Generate a keystore (keep it private and **never commit it to Git**):
   ```bash
   keytool -genkey -v -keystore mobile/android/app/nexora-release.jks \
     -alias nexora -keyalg RSA -keysize 2048 -validity 10000
   ```
3. Fill in `storePassword`, `keyPassword`, `keyAlias`, and `storeFile` in `mobile/android/key.properties`.
4. Build the release APK:
   ```bash
   cd mobile
   flutter build apk --release
   ```
The signed APK will be generated at `mobile/build/app/outputs/flutter-apk/app-release.apk`.

*(Both `mobile/android/key.properties` and `*.jks` / `*.keystore` are already ignored by `.gitignore`.)*

---

## Running Tests

### Backend (`pytest`)
```bash
cd backend
pytest
```

### Mobile (`flutter`)
```bash
cd mobile
flutter analyze
flutter test
```

---

## FAQ & Troubleshooting

**Why do Instagram, X, or TikTok sometimes ask to import a session?**  
Certain posts, age-restricted clips, or reels require an authenticated cookie session to extract metadata. Open **Settings → Platform Accounts** (or tap the recovery button directly on the error banner) to import cookies locally. Guest extraction remains the default for public content.

**Why can't my phone reach the FastAPI backend?**  
Make sure both devices are on the same Wi-Fi network, the backend was started with `--host 0.0.0.0`, and your firewall allows inbound TCP traffic on port `8000`. Use **Settings → Backend Server → Test Connection** to verify connectivity.

**Does Nexora store my passwords or upload cookies permanently?**  
No. Nexora never asks for account passwords. Cookie exports are parsed locally, sent only to your own self-hosted backend over an ephemeral TTL session, and never printed in logs or error messages.

**Where are downloaded files saved?**  
Completed files are saved directly to your device's public **`Download/Nexora/`** folder and indexed in the in-app **History** tab.

---

## Responsible Use

Nexora is intended for downloading media that you own, have permission to save, or are legally allowed to access for personal use. Please respect each platform's terms of service and copyright laws in your jurisdiction.
