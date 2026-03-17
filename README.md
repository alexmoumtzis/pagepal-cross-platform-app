# PagePal

A cross-platform **personal book library manager** built with Flutter. Organize your books across shelves, track reading progress, and discover new titles — all from a single, elegant dark-themed UI.

## Features

- **Shelf Organization** — Categorize books into **Library**, **Wishlist**, and **Borrowed** shelves.
- **Online Search** — Find books via the **Google Books** and **Open Library** APIs and add them to your collection in one tap.
- **Manual Entry** — Add books by hand with full metadata (title, author, ISBN, page count, cover URL, etc.).
- **Reading Tracker** — Log progress by pages read, percentage, or time spent reading.
- **Reading Status** — Mark books as *To Read*, *Reading*, *Read*, or *Not Finished*.
- **Import / Export CSV** — Back up your library or migrate from other apps with CSV import & export.
- **Cross-Platform** — Runs on **Android**, **Web**, and **Desktop** (Windows/macOS/Linux).

## Tech Stack

| Layer | Technology |
|---|---|
| Framework | Flutter 3 / Dart (SDK ^3.9) |
| State Management | `ValueNotifier` / `ValueListenableBuilder` |
| APIs | Google Books API, Open Library Search API |
| Networking | `http` |
| File Handling | `file_picker`, `file_saver`, `path_provider`, `share_plus` |
| Data Format | `csv` for import/export |
| UI | Material 3, custom dark theme, `flutter_svg`, Inter font family |

## Project Structure

```
lib/
├── main.dart                  # App entry point & theme configuration
├── home_screen.dart           # Home dashboard with shelf tiles & import/export
├── book.dart                  # Book model with CSV serialization
├── model/
│   └── library_model.dart     # Singleton library state (add, move, delete, import)
├── theme/
│   └── pagepal_colors.dart    # Centralized color palette
├── web_api/
│   ├── google_books_api.dart  # Google Books API client
│   ├── open_library_api.dart  # Open Library API client
│   └── ...                    # Search notifier & dependency wrappers
└── widgets/
    ├── book_card.dart         # Book card with cover, badges & progress bar
    ├── book_screen.dart       # Full book list per shelf
    ├── search_online.dart     # Online search dialog
    ├── add_manual.dart        # Manual book entry dialog
    ├── reading_progress.dart  # Reading progress tracking dialog
    └── ...                    # Details, edit, empty state, etc.
```

## Getting Started

### Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) (≥ 3.9)
- Android Studio / VS Code / IntelliJ with Flutter plugin

### Run

```bash
# Clone the repository
git clone https://github.com/alexmoumtzis/pagepal-cross-platform-app.git
cd pagepal-cross-platform-app

# Install dependencies
flutter pub get

# Run on your target platform
flutter run               # default connected device
flutter run -d chrome     # web
flutter run -d windows    # desktop
```

## 📄 License

This project is for personal / educational use.
