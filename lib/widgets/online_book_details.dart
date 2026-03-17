import 'package:flutter/material.dart';
import '../book.dart';
import '../theme/pagepal_colors.dart';
import '../web_api/google_books_api.dart';
import '../model/library_model.dart';
import '../web_api/open_library_api.dart';

class OnlineBookDetailsDialog extends StatelessWidget {
  final OpenLibraryBook olBook;
  final GoogleBook? googleBook;

  const OnlineBookDetailsDialog({
    super.key,
    required this.olBook,
    this.googleBook,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // ---------- RESOLVE FIELDS (Google extras, OL core) ----------

    final String title =
    (googleBook?.title != null && googleBook!.title.trim().isNotEmpty) ? googleBook!.title : olBook.title;

    final String author = (() {
      if (olBook.author != null && olBook.author!.trim().isNotEmpty) {
        return olBook.author!.trim();
      }
      return 'Unknown author';
    })();

    final String? yearString = olBook.firstPublishYear?.toString();

    final int? pages = googleBook?.pageCount ?? olBook.pageCount;

    final String? isbn13 =
    (googleBook?.isbn13 != null && googleBook!.isbn13!.trim().isNotEmpty) ? googleBook!.isbn13!.trim() : null;

    final String? isbn10 =
    (googleBook?.isbn10 != null && googleBook!.isbn10!.trim().isNotEmpty) ? googleBook!.isbn10!.trim() : null;

    final String? isbnFallback = (olBook.isbn != null && olBook.isbn!.isNotEmpty) ? olBook.isbn : null;

    final String? publisher = (() {
      if (googleBook?.publisher != null && googleBook!.publisher!.trim().isNotEmpty) {
        return googleBook!.publisher!;
      }
      if (olBook.publishers.isNotEmpty) {
        return olBook.publishers.first;
      }
      return null;
    })();

    final String? description = googleBook?.description?.trim().isNotEmpty == true
        ? googleBook!.description
        : (olBook.description?.trim().isNotEmpty == true ? olBook.description : null);

    final List<String> tags = (() {
      if (googleBook != null && googleBook!.categories.isNotEmpty) {
        return googleBook!.categories;
      }
      if (olBook.subjects.isNotEmpty) {
        return olBook.subjects;
      }
      return const <String>[];
    })();

    final double? rating = googleBook?.averageRating;
    final int? ratingCount = googleBook?.ratingsCount;

    final String? languageCode = (googleBook?.language != null && googleBook!.language!.isNotEmpty) ? googleBook!.language : null;
    final String? languageLabel = languageCode?.toUpperCase();

    final String? coverUrl = olBook.coverUrl ?? googleBook?.thumbnailUrl;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 32, vertical: 32),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Container(
          color: const Color(0xFF181818),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: 520,
              minWidth: 320,
              minHeight: 380,
              maxHeight: 640,
            ),
            child: Column(
              children: [
                // HEADER (close + title) -----------------------------------
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.white70),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                      Expanded(
                        child: Center(
                          child: Text(
                            "Book details",
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 48),
                    ],
                  ),
                ),
                const SizedBox(height: 8),

                // BODY (scrollable, including "+ Add" at the very top) -----
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // + ADD BAR (scrolls with content)
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: () async {
                              final shelf = await showDialog<BookShelf>(
                                context: context,
                                barrierDismissible: true,
                                builder: (ctx) => const _ChooseShelfDialog(),
                              );

                              if (shelf == null) return;

                              final book = Book.create(
                                title: title,
                                author: author,
                                shelfType: shelf,

                                // external identifiers (optional)
                                isbn10: (isbn10 ?? isbnFallback)?.trim().isNotEmpty == true ? (isbn10 ?? isbnFallback)!.trim() : null,
                                isbn13: isbn13,

                                // metadata
                                description: description,
                                year: yearString,
                                coverUrl: coverUrl,
                                language: languageLabel,
                                publisher: publisher,
                                categories: tags,
                                pageCount: pages,
                                averageRating: rating,
                                ratingsCount: ratingCount,
                              );


                              // Add directly to singleton model
                              final library = LibraryModel();
                              library.addBook(book, shelf);

                              Navigator.of(context).pop(); // just close dialog
                            },
                            icon: const Icon(Icons.add),
                            label: const Text("Add"),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: PagePalColors.accent,
                              foregroundColor: Colors.black,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: const StadiumBorder(),
                            ),
                          ),
                        ),

                        const SizedBox(height: 24),

                        _BigCover(coverUrl: coverUrl),
                        const SizedBox(height: 20),

                        // Title
                        Text(
                          title,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),

                        const SizedBox(height: 6),

                        // Author
                        Text(
                          author,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: Colors.white.withValues(alpha: 0.8),
                          ),
                        ),

                        // Publisher ABOVE stats
                        if (publisher != null && publisher.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            publisher,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: Colors.white.withValues(alpha: 0.6),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],

                        const SizedBox(height: 12),

                        // Year / Pages / Rating
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (yearString != null) _MetaStat(label: "Year", value: yearString),
                            if (yearString != null && pages != null) const SizedBox(width: 32),
                            if (pages != null) _MetaStat(label: "Pages", value: pages.toString()),
                            if ((yearString != null || pages != null) && rating != null) const SizedBox(width: 32),
                            if (rating != null) _MetaStat(label: "Rating", value: rating.toStringAsFixed(1)),
                          ],
                        ),
                        if (rating != null && ratingCount != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            "Google Books • $ratingCount ratings",
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: Colors.white.withValues(alpha: 0.6),
                            ),
                          ),
                        ],

                        const SizedBox(height: 20),

                        // Removed publisher row here (publisher moved up)

                        const SizedBox(height: 16),

                        if (description != null && description!.trim().isNotEmpty) _DescriptionCard(text: description!.trim()),

                        if (tags.isNotEmpty)
                          _InfoCard(
                            icon: Icons.category_outlined,
                            title: "Categories",
                            text: tags.take(10).join(", "),
                          ),

                        if (languageLabel != null)
                          _InfoCard(
                            icon: Icons.language,
                            title: "Languages",
                            text: languageLabel,
                          ),
                        if (isbn10 != null)
                          _InfoCard(
                            icon: Icons.qr_code_2,
                            title: "ISBN 10",
                            text: isbn10,
                          ),
                        if (isbn13 != null)
                          _InfoCard(
                            icon: Icons.qr_code,
                            title: "ISBN 13",
                            text: isbn13,
                          ),
                        if (isbn10 == null && isbn13 == null && isbnFallback != null)
                          _InfoCard(
                            icon: Icons.qr_code,
                            title: "ISBN",
                            text: isbnFallback,
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ----------------- Helper widgets ---------------------

class _BigCover extends StatelessWidget {
  final String? coverUrl;
  const _BigCover({required this.coverUrl});

  @override
  Widget build(BuildContext context) {
    const double w = 140;
    const double h = 210;

    Widget placeholder = Container(
      width: w,
      height: h,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Icon(
        Icons.book_outlined,
        color: Colors.white70,
        size: 40,
      ),
    );

    if (coverUrl == null || coverUrl!.isEmpty) {
      return placeholder;
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Image.network(
        coverUrl!,
        width: w,
        height: h,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) {
          return placeholder;
        },
      ),
    );
  }
}

class _MetaStat extends StatelessWidget {
  final String label;
  final String value;
  const _MetaStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: Colors.white.withValues(alpha: 0.7),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              "$label:",
              style: theme.textTheme.bodyMedium?.copyWith(
                color: Colors.white.withValues(alpha: 0.7),
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: Colors.white.withValues(alpha: 0.85),
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String text;

  const _InfoCard({
    required this.icon,
    required this.title,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(18),
      ),
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: PagePalColors.accent),
              const SizedBox(width: 6),
              Text(
                title,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: PagePalColors.accent,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            text,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: Colors.white.withValues(alpha: 0.9),
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }
}

class _DescriptionCard extends StatelessWidget {
  final String text;
  const _DescriptionCard({required this.text});

  @override
  Widget build(BuildContext context) {
    return _InfoCard(
      icon: Icons.description_outlined,
      title: "Description",
      text: text,
    );
  }
}

// Small dialog to choose where to add the book
class _ChooseShelfDialog extends StatelessWidget {
  const _ChooseShelfDialog();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SimpleDialog(
      backgroundColor: const Color(0xFF202020),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(
        "Add to...",
        style: theme.textTheme.titleMedium?.copyWith(color: Colors.white),
      ),
      children: [
        SimpleDialogOption(
          onPressed: () => Navigator.of(context).pop(BookShelf.library),
          child: Row(
            children: [
              const Icon(Icons.book, color: Colors.white70),
              const SizedBox(width: 8),
              Text("Library", style: theme.textTheme.bodyMedium?.copyWith(color: Colors.white)),
            ],
          ),
        ),
        SimpleDialogOption(
          onPressed: () => Navigator.of(context).pop(BookShelf.wishlist),
          child: Row(
            children: [
              const Icon(Icons.bookmark, color: Colors.white70),
              const SizedBox(width: 8),
              Text("Wishlist", style: theme.textTheme.bodyMedium?.copyWith(color: Colors.white)),
            ],
          ),
        ),
        SimpleDialogOption(
          onPressed: () => Navigator.of(context).pop(BookShelf.borrowed),
          child: Row(
            children: [
              const Icon(Icons.account_balance, color: Colors.white70),
              const SizedBox(width: 8),
              Text("Borrowed", style: theme.textTheme.bodyMedium?.copyWith(color: Colors.white)),
            ],
          ),
        ),
      ],
    );
  }
}
