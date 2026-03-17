import 'dart:convert';
import 'package:http/http.dart' as http;

/// Simple DTO for a Google Books volume.
class GoogleBook {

  // Basic display
  final String title;
  final List<String> authors;
  final String? publishedDate;
  final String? description;
  final int? pageCount;
  final List<String> categories;
  final String? thumbnailUrl;
  final String? isbn13;
  final String? isbn10;
  final String? publisher;
  final String? printType;

  // Extra info we might use later
  final double? averageRating;
  final int? ratingsCount;
  final String? language;
  final String? previewLink;
  final String? infoLink;
  final String? canonicalVolumeLink;
  final String? textSnippet; // from searchInfo.textSnippet

  GoogleBook({
    required this.title,
    this.authors = const [],
    this.publishedDate,
    this.description,
    this.pageCount,
    this.categories = const [],
    this.thumbnailUrl,
    this.isbn13,
    this.isbn10,
    this.publisher,
    this.printType,
    this.averageRating,
    this.ratingsCount,
    this.language,
    this.previewLink,
    this.infoLink,
    this.canonicalVolumeLink,
    this.textSnippet,
  });

  factory GoogleBook.fromJson(Map<String, dynamic> json) {
    final volumeInfo = json['volumeInfo'] as Map<String, dynamic>? ?? {};
    final imageLinks = volumeInfo['imageLinks'] as Map<String, dynamic>?;

    // authors
    final authorsList =
        (volumeInfo['authors'] as List?)?.cast<String>() ?? const <String>[];

    // categories
    final categoriesList =
        (volumeInfo['categories'] as List?)?.cast<String>() ?? const <String>[];

    // pageCount (can be int or num)
    final pagesRaw = volumeInfo['pageCount'];
    final int? pageCount =
    pagesRaw is int ? pagesRaw : (pagesRaw is num ? pagesRaw.toInt() : null);

    // ISBNs
    String? isbn13;
    String? isbn10;
    final identifiersRaw = volumeInfo['industryIdentifiers'];
    if (identifiersRaw is List) {
      for (final dynamic item in identifiersRaw) {
        if (item is Map) {
          final type = item['type']?.toString();
          final value = item['identifier']?.toString();
          if (type == 'ISBN_13') {
            isbn13 = value;
          } else if (type == 'ISBN_10') {
            isbn10 = value;
          }
        }
      }
    }

    // Thumbnail
    String? thumb;
    if (imageLinks != null) {
      thumb = imageLinks['thumbnail'] as String? ??
          imageLinks['smallThumbnail'] as String?;
      if (thumb != null && thumb.startsWith('http:')) {
        // make it https to avoid mixed-content warnings
        thumb = thumb.replaceFirst('http:', 'https:');
      }
    }



    // rating / ratingCount
    final avgRatingRaw = volumeInfo['averageRating'];
    final double? averageRating = avgRatingRaw is num ? avgRatingRaw.toDouble() : null;

    final ratingsCountRaw = volumeInfo['ratingsCount'];
    final int? ratingsCount = ratingsCountRaw is int
        ? ratingsCountRaw
        : (ratingsCountRaw is num ? ratingsCountRaw.toInt() : null);

    // searchInfo.textSnippet
    String? textSnippet;
    final searchInfo = json['searchInfo'];
    if (searchInfo is Map<String, dynamic>) {
      textSnippet = searchInfo['textSnippet'] as String?;
    }

    return GoogleBook(
      title: volumeInfo['title'] as String? ?? '',
      authors: authorsList,
      publishedDate: volumeInfo['publishedDate'] as String?,
      description: volumeInfo['description'] as String?,
      pageCount: pageCount,
      categories: categoriesList,
      thumbnailUrl: thumb,
      isbn13: isbn13,
      isbn10: isbn10,
      publisher: volumeInfo['publisher'] as String?,
      printType: volumeInfo['printType'] as String?,
      averageRating: averageRating,
      ratingsCount: ratingsCount,
      language: volumeInfo['language'] as String?,
      previewLink: volumeInfo['previewLink'] as String?,
      infoLink: volumeInfo['infoLink'] as String?,
      canonicalVolumeLink: volumeInfo['canonicalVolumeLink'] as String?,
      textSnippet: textSnippet,
    );
  }
}

class GoogleBooksApi {
  static const String _baseUrl = 'https://www.googleapis.com/books/v1/volumes';


  static const String _apiKey = 'AIzaSyDaKF3id-7MwZhnYgt_H_n3u9hQCP5SJJM';

  /// Search by free text (title / author / ISBN).
  Future<List<GoogleBook>> searchBooks(
      String query, {
        int maxResults = 20,
      }) async {
    if (query.trim().isEmpty) return [];

    final params = <String, String>{
      'q': query,
      'maxResults': '$maxResults',
      'key': _apiKey,
    };

    final uri = Uri.parse(_baseUrl).replace(queryParameters: params);

    print(" GoogleBooks Request: $uri");

    final resp = await http.get(uri);

    print(" Response Code: ${resp.statusCode}");

    if (resp.statusCode != 200) {
      print(" Body: ${resp.body}");
      throw Exception('Google Books request failed: ${resp.statusCode}');
    }

    final Map<String, dynamic> data =
    json.decode(resp.body) as Map<String, dynamic>;

    final List items = (data['items'] as List?) ?? [];
    print(" items.length = ${items.length}");

    final books = items
        .map((item) => GoogleBook.fromJson(item as Map<String, dynamic>))
        .toList();

    print(" mapped books.length = ${books.length}");
    return books;
  }

  Future<GoogleBook?> findBestMatch({
    required String title,
    String? author,
  }) async {
    // Quote the title so Google treats it as exact phrase
    final buffer = StringBuffer('intitle:"$title"');
    if (author != null && author.trim().isNotEmpty) {
      buffer.write('+inauthor:"${author.trim()}"');
    }

    final query = buffer.toString();
    final results = await searchBooks(query, maxResults: 5);
    if (results.isEmpty) return null;

    // Normalise titles for comparison
    String normalize(String s) =>
        s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();

    final target = normalize(title);

    // 1) Look for exact (normalised) title match
    for (final gb in results) {
      if (normalize(gb.title) == target) {
        return gb;
      }
    }

    // 2) Fallback: just return the first result
    return results.first;
  }
}


