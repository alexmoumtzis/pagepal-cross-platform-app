import 'dart:convert';

import 'model/library_model.dart';

enum ReadingStatus { toread, reading, read, notfinished }

class Book {
  // Stable unique identifier
  final String id;

  final String? isbn10;
  final String? isbn13;

  String title;
  String author;
  String? description;
  int? pageCount;
  String? year;
  String? coverUrl;
  List<String>? categories;
  String? publisher;
  final double? averageRating;
  final int? ratingsCount;
  String? language;

  BookShelf shelfType;

  ReadingStatus? status;

  int? pagesRead;
  double? percentageRead;
  int? timeToReadMinutes;
  int? timeRead;
  int? startPages;
  int? endPages;

  // ---------------------------------------------------------------------------
  // Private constructor (identity must already exist)
  // ---------------------------------------------------------------------------
  Book._({
    required this.id,
    required this.title,
    required this.author,
    required this.shelfType,
    this.description,
    this.pageCount,
    this.year,
    this.isbn10,
    this.isbn13,
    this.coverUrl,
    this.categories,
    this.publisher,
    this.averageRating,
    this.ratingsCount,
    this.language,
    this.status,
    this.pagesRead,
    this.percentageRead,
    this.timeToReadMinutes,
    this.timeRead,
    this.startPages,
    this.endPages,
  });

  // ---------------------------------------------------------------------------
  // Factory: CREATE a brand-new book (generates ID)
  // ---------------------------------------------------------------------------
  factory Book.create({
    required String title,
    required String author,
    required BookShelf shelfType,

    String? description,
    int? pageCount,
    String? year,
    String? isbn10,
    String? isbn13,
    String? coverUrl,
    List<String>? categories,
    String? publisher,
    double? averageRating,
    int? ratingsCount,
    String? language,
  }) {
    return Book._(
      id: _generateId(),
      title: title,
      author: author,
      shelfType: shelfType,
      description: description,
      pageCount: pageCount,
      year: year,
      isbn10: isbn10,
      isbn13: isbn13,
      coverUrl: coverUrl,
      categories: categories,
      publisher: publisher,
      averageRating: averageRating,
      ratingsCount: ratingsCount,
      language: language,
    );
  }

  // ---------------------------------------------------------------------------
  // Factory: RECREATE an existing book (from DB / JSON / memory)
  // ---------------------------------------------------------------------------
  factory Book.existing({
    required String id,
    required String title,
    required String author,
    required BookShelf shelfType,

    String? description,
    int? pageCount,
    String? year,
    String? isbn10,
    String? isbn13,
    String? coverUrl,
    List<String>? categories,
    String? publisher,
    double? averageRating,
    int? ratingsCount,
    String? language,
    ReadingStatus? status,
    int? pagesRead,
    double? percentageRead,
    int? timeToReadMinutes,
    int? timeRead,
    int? startPages,
    int? endPages,
  }) {
    return Book._(
      id: id,
      title: title,
      author: author,
      shelfType: shelfType,
      description: description,
      pageCount: pageCount,
      year: year,
      isbn10: isbn10,
      isbn13: isbn13,
      coverUrl: coverUrl,
      categories: categories,
      publisher: publisher,
      averageRating: averageRating,
      ratingsCount: ratingsCount,
      language: language,
      status: status,
      pagesRead: pagesRead,
      percentageRead: percentageRead,
      timeToReadMinutes: timeToReadMinutes,
      timeRead: timeRead,
      startPages: startPages,
      endPages: endPages,
    );
  }

  // ---------------------------------------------------------------------------
  // ID generator
  // ---------------------------------------------------------------------------
  static String _generateId() {
    return DateTime.now().microsecondsSinceEpoch.toString();
  }


  // ---------------- CSV ----------------

  static const csvHeader = <String>[
    "id",
    "title",
    "author",
    "shelfType",
    "status",
    "isbn10",
    "isbn13",
    "year",
    "pageCount",
    "language",
    "publisher",
    "coverUrl",
    "description",
    "categories", // JSON list
    "averageRating",
    "ratingsCount",
    "pagesRead",
    "percentageRead",
    "timeToReadMinutes",
    "timeRead",
    "startPages",
    "endPages",
  ];

  List<dynamic> toCsvRow() {
    return [
      id,
      title,
      author,
      shelfType.name,
      status?.name ?? "",
      isbn10 ?? "",
      isbn13 ?? "",
      year ?? "",
      pageCount?.toString() ?? "",
      language ?? "",
      publisher ?? "",
      coverUrl ?? "",
      description ?? "",
      jsonEncode(categories ?? const <String>[]),
      averageRating?.toString() ?? "",
      ratingsCount?.toString() ?? "",
      pagesRead?.toString() ?? "",
      percentageRead?.toString() ?? "",
      timeToReadMinutes?.toString() ?? "",
      timeRead?.toString() ?? "",
      startPages?.toString() ?? "",
      endPages?.toString() ?? "",
    ];
  }

  static Book fromCsvRow(Map<String, String> m) {
    BookShelf parseShelf(String s) {
      return BookShelf.values.firstWhere(
            (e) => e.name == s,
        orElse: () => BookShelf.library,
      );
    }

    ReadingStatus? parseStatus(String s) {
      if (s.trim().isEmpty) return null;
      return ReadingStatus.values.firstWhere(
            (e) => e.name == s,
        orElse: () => ReadingStatus.toread,
      );
    }

    int? pInt(String? v) => (v == null || v.trim().isEmpty) ? null : int.tryParse(v.trim());
    double? pDouble(String? v) => (v == null || v.trim().isEmpty) ? null : double.tryParse(v.trim());

    List<String>? parseCategories(String s) {
      if (s.trim().isEmpty) return null;
      try {
        final decoded = jsonDecode(s);
        if (decoded is List) {
          return decoded.map((e) => e.toString()).toList();
        }
      } catch (_) {}
      // fallback if someone manually wrote "a,b,c"
      return s.split(",").map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    }

    final id = (m["id"] ?? "").trim().isNotEmpty ? m["id"]!.trim() : _generateId();

    return Book.existing(
      id: id,
      title: (m["title"] ?? "").trim(),
      author: (m["author"] ?? "").trim(),
      shelfType: parseShelf((m["shelfType"] ?? "").trim()),
      status: parseStatus((m["status"] ?? "").trim()),
      isbn10: (m["isbn10"] ?? "").trim().isEmpty ? null : m["isbn10"]!.trim(),
      isbn13: (m["isbn13"] ?? "").trim().isEmpty ? null : m["isbn13"]!.trim(),
      year: (m["year"] ?? "").trim().isEmpty ? null : m["year"]!.trim(),
      pageCount: pInt(m["pageCount"]),
      language: (m["language"] ?? "").trim().isEmpty ? null : m["language"]!.trim(),
      publisher: (m["publisher"] ?? "").trim().isEmpty ? null : m["publisher"]!.trim(),
      coverUrl: (m["coverUrl"] ?? "").trim().isEmpty ? null : m["coverUrl"]!.trim(),
      description: (m["description"] ?? "").trim().isEmpty ? null : m["description"]!.trim(),
      categories: parseCategories(m["categories"] ?? ""),
      averageRating: pDouble(m["averageRating"]),
      ratingsCount: pInt(m["ratingsCount"]),
      pagesRead: pInt(m["pagesRead"]),
      percentageRead: pDouble(m["percentageRead"]),
      timeToReadMinutes: pInt(m["timeToReadMinutes"]),
      timeRead: pInt(m["timeRead"]),
      startPages: pInt(m["startPages"]),
      endPages: pInt(m["endPages"]),
    );
  }
}





