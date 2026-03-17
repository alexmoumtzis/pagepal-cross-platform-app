import 'dart:convert';
import 'package:http/http.dart' as http;

class OpenLibraryBook {
  // Basic display data
  final String title;
  final String? subtitle;
  final String? author;
  final int? firstPublishYear;
  final String? coverUrl;

  // Extra metadata that we already plan to show
  final int? pageCount;           // number_of_pages_median
  final String? isbn;             // first ISBN we find
  final List<String> publishers;
  //final List<String> languages;   // ISO codes like "eng"
  final List<String> subjects;

  // “Richer” fields taken from search docs when available
  final String? description;      // from first_sentence
  final String? publishDate;      // from publish_date[]
  final String? format;           // from format[]

  OpenLibraryBook({
    required this.title,
    this.subtitle,
    this.author,
    this.firstPublishYear,
    this.coverUrl,
    this.pageCount,
    this.isbn,
    this.publishers = const [],
    //this.languages = const [],
    this.subjects = const [],
    this.description,
    this.publishDate,
    this.format,
  });

  factory OpenLibraryBook.fromJson(Map<String, dynamic> json) {
    // Lists from Open Library often come back as dynamic[]
    final authors    = (json['author_name'] as List?)?.cast<String>();
    //final isbns      = (json['isbn'] as List?)?.cast<String>();
    final publishers = (json['publisher'] as List?)?.cast<String>() ?? const [];
    final subjects   = (json['subject'] as List?)?.cast<String>() ?? const [];

    // page count
    final pagesRaw = json['number_of_pages_median'];
    final int? pageCount =
    (pagesRaw is int) ? pagesRaw : (pagesRaw is num ? pagesRaw.toInt() : null);

    // cover
    final coverId = json['cover_i'];
    String? coverUrl;
    if (coverId != null) {
      coverUrl = 'https://covers.openlibrary.org/b/id/$coverId-M.jpg';
    }

    // description
    String? description;
    final firstSentenceRaw = json['first_sentence'];
    if (firstSentenceRaw is String) {
      description = firstSentenceRaw;
    } else if (firstSentenceRaw is List && firstSentenceRaw.isNotEmpty) {
      description = firstSentenceRaw.first.toString();
    }

    // publish date
    String? publishDate;
    final publishDates = (json['publish_date'] as List?)?.cast<String>();
    if (publishDates != null && publishDates.isNotEmpty) {
      publishDate = publishDates.first;
    }

    // format
    String? format;
    final formats = (json['format'] as List?)?.cast<String>();
    if (formats != null && formats.isNotEmpty) {
      format = formats.first;
    }

    //ISBN fallback from `ia` if `isbn` field is missing
    final rawIsbnList = (json['isbn'] as List?)?.cast<String>();
    String? isbn;
    if (rawIsbnList != null && rawIsbnList.isNotEmpty) {
      isbn = rawIsbnList.first;
    } else {
      // 2) fallback: look into `ia` for entries that start with "isbn_"
      final iaList = (json['ia'] as List?)?.cast<String>() ?? const [];
      for (final id in iaList) {
        if (id.startsWith('isbn_') && id.length > 5) {
          isbn = id.substring(5); // strip "isbn_"
          break;
        }
      }
    }

    return OpenLibraryBook(
      title: json['title'] as String? ?? '',
      subtitle: json['subtitle'] as String?,
      author: (authors != null && authors.isNotEmpty) ? authors.first : null,
      firstPublishYear: json['first_publish_year'] as int?,
      coverUrl: coverUrl,
      pageCount: pageCount,
      isbn: isbn,
      publishers: publishers,
      subjects: subjects,
      description: description,
      publishDate: publishDate,
      format: format,
    );
  }
}

class OpenLibraryApi {
  static const String _host = 'openlibrary.org';

  /// Searches books by a free-text query (title, author, ISBN, etc.).
  ///
  /// GET https://openlibrary.org/search.json?q=<query>&limit=20
  Future<List<OpenLibraryBook>> searchBooks(
      String query, {
        int limit = 50,
      }) async {
    if (query.trim().isEmpty) return [];

    final uri = Uri.https(
      _host,
      '/search.json',
      {
        'q': query,
        'limit': '$limit',
      },
    );

    final response = await http.get(uri);

    if (response.statusCode != 200) {
      throw Exception('Open Library request failed: ${response.statusCode}');
    }

    final Map<String, dynamic> jsonBody =
    json.decode(response.body) as Map<String, dynamic>;

    final List docs = (jsonBody['docs'] as List?) ?? [];

    return docs
        .map((doc) => OpenLibraryBook.fromJson(doc as Map<String, dynamic>))
        .toList();
  }
}
