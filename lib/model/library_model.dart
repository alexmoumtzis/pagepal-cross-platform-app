import 'package:flutter/foundation.dart';
import '../book.dart';

enum BookShelf { library, wishlist, borrowed }

class LibraryModel {
  LibraryModel._internal();
  static final LibraryModel _instance = LibraryModel._internal();
  factory LibraryModel() => _instance;

  final ValueNotifier<List<Book>> allBooks = ValueNotifier<List<Book>>([]);
  final ValueNotifier<List<Book>> libraryBooks = ValueNotifier<List<Book>>([]);
  final ValueNotifier<List<Book>> wishlistBooks = ValueNotifier<List<Book>>([]);
  final ValueNotifier<List<Book>> borrowedBooks = ValueNotifier<List<Book>>([]);

  // -------------------- Helpers --------------------

  int _indexById(List<Book> list, String id) => list.indexWhere((b) => b.id == id);

  void _notifyAll() {
    allBooks.value = [...allBooks.value];
    libraryBooks.value = [...libraryBooks.value];
    wishlistBooks.value = [...wishlistBooks.value];
    borrowedBooks.value = [...borrowedBooks.value];
  }

  ValueNotifier<List<Book>> _shelfVN(BookShelf shelf) {
    switch (shelf) {
      case BookShelf.library:
        return libraryBooks;
      case BookShelf.wishlist:
        return wishlistBooks;
      case BookShelf.borrowed:
        return borrowedBooks;
    }
  }

  // Ensures the book exists in exactly ONE shelf list matching book.shelfType
  void _syncShelvesFor(Book book) {
    final id = book.id;

    libraryBooks.value = libraryBooks.value.where((b) => b.id != id).toList();
    wishlistBooks.value = wishlistBooks.value.where((b) => b.id != id).toList();
    borrowedBooks.value = borrowedBooks.value.where((b) => b.id != id).toList();

    final vn = _shelfVN(book.shelfType);
    vn.value = [...vn.value, book];
  }

  // -------------------- Public API --------------------

  /// Adds book to the model. If a book with same id already exists, we replace it.
  void addBook(Book book, BookShelf shelf) {
    // normalize shelf
    book.shelfType = shelf;

    // Upsert into allBooks by id
    final allIdx = _indexById(allBooks.value, book.id);
    if (allIdx >= 0) {
      final updated = [...allBooks.value];
      updated[allIdx] = book;
      allBooks.value = updated;
    } else {
      allBooks.value = [...allBooks.value, book];
    }

    // Ensure it's only in one shelf list
    _syncShelvesFor(book);

    // Make sure listeners update
    _notifyAll();
  }

  void moveBook(Book book, BookShelf to) {
    if (book.shelfType == to) return;

    final id = book.id;

    // Update the canonical instance in allBooks (if present)
    final allIdx = _indexById(allBooks.value, id);
    if (allIdx >= 0) {
      allBooks.value[allIdx].shelfType = to;
    } else {
      // If this book wasn't in allBooks for some reason, still move it
      book.shelfType = to;
      allBooks.value = [...allBooks.value, book];
    }

    final canonical = getById(id);
    if (canonical != null) {
      canonical.shelfType = to;
      _syncShelvesFor(canonical);
    } else {
      // fallback
      book.shelfType = to;
      _syncShelvesFor(book);
    }

    _notifyAll();
  }

  void updateBook(
      Book book, {
        String? title,
        String? author,
        String? description,
        int? pageCount,
        String? year,
        String? coverUrl,
        List<String>? categories,
        String? publisher,
        String? language,

        BookShelf? shelfType,
        ReadingStatus? status,

        int? pagesRead,
        double? percentageRead,
        int? timeToReadMinutes,
        int? timeRead,
        int? startPages,
        int? endPages,
      }) {
    final id = book.id;
    final target = getById(id) ?? book;

    // --- Core metadata ---
    if (title != null) target.title = title;
    if (author != null) target.author = author;
    if (description != null) target.description = description;
    if (pageCount != null) target.pageCount = pageCount;
    if (year != null) target.year = year;
    if (coverUrl != null) target.coverUrl = coverUrl;
    if (categories != null) target.categories = categories;
    if (publisher != null) target.publisher = publisher;
    if (language != null) target.language = language;

    // --- Status & progress ---
    if (status != null) target.status = status;
    if (pagesRead != null) target.pagesRead = pagesRead;
    if (percentageRead != null) target.percentageRead = percentageRead;
    if (timeToReadMinutes != null) target.timeToReadMinutes = timeToReadMinutes;
    if (timeRead != null) target.timeRead = timeRead;
    if (startPages != null) target.startPages = startPages;
    if (endPages != null) target.endPages = endPages;

    // --- Shelf change ---
    if (shelfType != null && shelfType != target.shelfType) {
      target.shelfType = shelfType;
    }

    // Ensure target is in allBooks (upsert)
    final allIdx = _indexById(allBooks.value, id);
    if (allIdx >= 0) {
      final updated = [...allBooks.value];
      updated[allIdx] = target;
      allBooks.value = updated;
    } else {
      allBooks.value = [...allBooks.value, target];
    }

    // Keep shelves consistent with target.shelfType
    _syncShelvesFor(target);

    _notifyAll();
  }

  void deleteBook(Book book) {
    final id = book.id;

    allBooks.value = allBooks.value.where((b) => b.id != id).toList();
    libraryBooks.value = libraryBooks.value.where((b) => b.id != id).toList();
    wishlistBooks.value = wishlistBooks.value.where((b) => b.id != id).toList();
    borrowedBooks.value = borrowedBooks.value.where((b) => b.id != id).toList();

    _notifyAll();
  }


  Book? getById(String id) {
    final idx = _indexById(allBooks.value, id);
    if (idx < 0) return null;
    return allBooks.value[idx];
  }


  List<Book> snapshotAll() => List.unmodifiable(allBooks.value);

  void replaceAllBooks(List<Book> books) {
    allBooks.value = [...books];

    libraryBooks.value = books.where((b) => b.shelfType == BookShelf.library).toList();
    wishlistBooks.value = books.where((b) => b.shelfType == BookShelf.wishlist).toList();
    borrowedBooks.value = books.where((b) => b.shelfType == BookShelf.borrowed).toList();

    // notify
    allBooks.value = [...allBooks.value];
    libraryBooks.value = [...libraryBooks.value];
    wishlistBooks.value = [...wishlistBooks.value];
    borrowedBooks.value = [...borrowedBooks.value];
  }


  // -------------------- CSV Import helpers --------------------

// Prefer stable identifiers if you have them; otherwise fall back to title+author.
// This is used ONLY to detect duplicates when adding from CSV.
  String _importKey(Book b) {
    final id = (b.id).trim();
    if (id.isNotEmpty) return "id:$id";

    final title = (b.title ?? "").trim().toLowerCase();
    final author = (b.author ?? "").trim().toLowerCase();
    return "ta:$title|$author";
  }

  /// Adds the incoming books without replacing the current library.
  /// - Uses addBook() so shelves stay consistent.
  /// - Skips duplicates based on _importKey().
  /// Returns: (addedCount, skippedCount)
  ({int added, int skipped}) addBooksFromCsv(
      List<Book> incoming, {
        BookShelf defaultShelf = BookShelf.library,
        bool skipDuplicates = true,
      }) {
    final existingKeys = <String>{};
    for (final b in allBooks.value) {
      existingKeys.add(_importKey(b));
    }

    int added = 0;
    int skipped = 0;

    for (final b in incoming) {
      // Ensure shelf is set (CSV may omit)
      final shelf = b.shelfType; // your Book has shelfType




      final key = _importKey(b);

      if (skipDuplicates && existingKeys.contains(key)) {
        skipped++;
        continue;
      }

      existingKeys.add(key);

      // Upsert by ID in your model (or add if new)
      addBook(b, b.shelfType);
      added++;
    }

    return (added: added, skipped: skipped);
  }

  /// Convenience if you want a "replace" wrapper for symmetry.
  void replaceBooksFromCsv(List<Book> incoming) {
    replaceAllBooks(incoming);
  }



}
