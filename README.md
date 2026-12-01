# Snake Master

Classic arcade Snake game built with Flutter.

## Features

- 18×24 grid playfield with progressive speed scaling (`max(75, 175 - score * 2)` ms)
- Score and Best Score tracking
- Swipe gestures, on-screen D-pad controls, and keyboard navigation (`Arrow` keys / `WASD`, `Space` to start/pause)
- Pause, resume, new game, and rewarded-revive support (Yandex Mobile Ads on mobile)
- Matched opaque 512×512 store icon (`assets/icon/app_icon.png`) and 1024×1024 adaptive icon layers (`assets/icon/app_icon_background.png`, `assets/icon/app_icon_foreground.png`) configured for Android / Huawei AppGallery Connect and web/PWA (`web/icons/`, `web/manifest.json`)
