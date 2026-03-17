import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:pagepal/widgets/reading_progress.dart';
import 'package:pagepal/widgets/reading_status_dialog.dart';
import '../book.dart';
import '../model/library_model.dart';
import '../theme/pagepal_colors.dart';
import 'edit_book.dart';

String shelfLabel(BookShelf t) => switch (t) {
  BookShelf.wishlist => 'Wishlist',
  BookShelf.library => 'Library',
  BookShelf.borrowed => 'Borrowed',
};

Widget shelfIcon(BookShelf t, {double size = 24, Color? color}) => switch (t) {
  BookShelf.wishlist => Icon(Icons.bookmark_border, size: size, color: color),
  BookShelf.library => SvgPicture.asset(
    'assets/icons/library.svg',
    width: size,
    height: size,
    colorFilter: color != null ? ColorFilter.mode(color, BlendMode.srcIn) : null,
  ),
  BookShelf.borrowed => Icon(Icons.account_balance_outlined, size: size, color: color),
};

Color shelfColor(BookShelf t) => switch (t) {
  BookShelf.wishlist => PagePalColors.shelfWishlist,
  BookShelf.library => PagePalColors.shelfLibrary,
  BookShelf.borrowed => PagePalColors.shelfBorrowed,
};

class BookDetailsDialog extends StatefulWidget {
  final Book book;

  final VoidCallback? onEdit;
  final VoidCallback? onStartReading;
  final VoidCallback? onMarkAsRead;

  const BookDetailsDialog({
    super.key,
    required this.book,
    this.onEdit,
    this.onStartReading,
    this.onMarkAsRead,
  });

  @override
  State<BookDetailsDialog> createState() => _BookDetailsDialogState();
}

class _BookDetailsDialogState extends State<BookDetailsDialog> {
  final GlobalKey _shelfBtnKey = GlobalKey();
  final GlobalKey _moreBtnKey = GlobalKey();

  late final ValueNotifier<ReadingStatus?> _statusVN;
  late final ValueNotifier<Book> _bookVN;

  @override
  void initState() {
    super.initState();
    _bookVN = ValueNotifier<Book>(widget.book);
    _statusVN = ValueNotifier<ReadingStatus?>(widget.book.status);
  }

  @override
  void didUpdateWidget(covariant BookDetailsDialog oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.book != widget.book) {
      _bookVN.value = widget.book;
      _statusVN.value = widget.book.status;
    }
  }

  @override
  void dispose() {
    _bookVN.dispose();
    _statusVN.dispose();
    super.dispose();
  }

  // ---- stable-ish key to find the latest instance in the model ----
  String _bookKey(Book b) {
    final isbn13 = (b.isbn13 ?? "").trim();
    final isbn10 = (b.isbn10 ?? "").trim();
    if (isbn13.isNotEmpty) return "isbn13:$isbn13";
    if (isbn10.isNotEmpty) return "isbn10:$isbn10";
    final t = b.title.trim().toLowerCase();
    final a = b.author.trim().toLowerCase();
    return "ta:$t|$a";
  }

  Book _latestBookFromModel(Book current) {
    final model = LibraryModel();
    final all = model.allBooks.value;
    final key = _bookKey(current);

    return all.firstWhere(
          (b) => _bookKey(b) == key,
      orElse: () => current,
    );
  }

  void _refreshLocalBook() {
    final latest = _latestBookFromModel(_bookVN.value);
    _bookVN.value = latest;
    _statusVN.value = latest.status;
  }

  ProgressType _inferProgressType(Book b) {
    if (b.timeToReadMinutes != null) return ProgressType.time;
    if (b.startPages != null || b.endPages != null) return ProgressType.pages;
    if (b.percentageRead != null && b.pagesRead == null) return ProgressType.percentage;
    return ProgressType.pages;
  }

  Future<void> _showMoveMenu(BuildContext context, Book book) async {
    final current = book.shelfType;
    final targets = BookShelf.values.where((s) => s != current).toList();

    final btnCtx = _shelfBtnKey.currentContext;
    if (btnCtx == null) return;

    final RenderBox btnBox = btnCtx.findRenderObject() as RenderBox;
    final RenderBox overlay = Overlay.of(context).context.findRenderObject() as RenderBox;

    final Offset btnTopLeft = btnBox.localToGlobal(Offset.zero, ancestor: overlay);
    final Size btnSize = btnBox.size;

    const double menuWidthGuess = 220;
    const double verticalGap = 6;

    final double top = btnTopLeft.dy + btnSize.height + verticalGap;

    final double left = (btnTopLeft.dx + btnSize.width - menuWidthGuess).clamp(
      8.0,
      overlay.size.width - menuWidthGuess - 8.0,
    );

    final RelativeRect position = RelativeRect.fromLTRB(
      left,
      top,
      overlay.size.width - left - menuWidthGuess,
      overlay.size.height - top,
    );

    final selected = await showMenu<String>(
      context: context,
      position: position,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      menuPadding: EdgeInsets.zero,
      color: const Color(0xFF1E1E1E),
      surfaceTintColor: Colors.transparent,
      shadowColor: Colors.transparent,
      elevation: 0,
      items: [
        for (int i = 0; i < targets.length; i++) ...[
          PopupMenuItem<String>(
            height: 42,
            value: targets[i].name,
            child: Row(
              children: [
                shelfIcon(targets[i], size: 18, color: Colors.white),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    "Move to ${shelfLabel(targets[i])}",
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const Icon(Icons.chevron_right, color: Colors.white70, size: 18),
              ],
            ),
          ),
          if (i != targets.length - 1) const PopupMenuDivider(height: 1),
        ],
      ],
    );

    if (selected == null) return;

    final to = BookShelf.values.firstWhere((e) => e.name == selected);
    LibraryModel().moveBook(book, to);

    if (!mounted) return;
    _refreshLocalBook();
    setState(() {});
  }

  Future<void> _showMoreMenu(BuildContext context, Book book) async {
    final btnCtx = _moreBtnKey.currentContext;
    if (btnCtx == null) return;

    final RenderBox btnBox = btnCtx.findRenderObject() as RenderBox;
    final RenderBox overlay = Overlay.of(context).context.findRenderObject() as RenderBox;

    final Offset btnTopLeft = btnBox.localToGlobal(Offset.zero, ancestor: overlay);
    final Size btnSize = btnBox.size;

    const double menuWidth = 260;
    const double verticalGap = 8;

    final double top = btnTopLeft.dy + btnSize.height + verticalGap;
    final double left = (btnTopLeft.dx + btnSize.width - menuWidth).clamp(
      8.0,
      overlay.size.width - menuWidth - 8.0,
    );

    final position = RelativeRect.fromLTRB(
      left,
      top,
      overlay.size.width - left - menuWidth,
      overlay.size.height - top,
    );

    final current = book.shelfType;
    final targets = BookShelf.values.where((s) => s != current).toList();

    final selected = await showMenu<String>(
      context: context,
      position: position,
      color: const Color(0xFF2A2A2A),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      menuPadding: EdgeInsets.zero,
      elevation: 0,
      items: [
        for (int i = 0; i < targets.length; i++) ...[
          PopupMenuItem<String>(
            height: 44,
            value: 'move:${targets[i].name}',
            child: Row(
              children: [
                shelfIcon(targets[i], size: 18, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Move to ${shelfLabel(targets[i])}',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (i != targets.length - 1) const PopupMenuDivider(height: 1),
        ],
        if (targets.isNotEmpty) const PopupMenuDivider(height: 1),

        PopupMenuItem<String>(
          height: 44,
          value: 'edit',
          child: Row(
            children: [
              const Icon(Icons.edit, color: Colors.white, size: 18),
              const SizedBox(width: 12),
              Text(
                'Edit',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        const PopupMenuDivider(height: 1),

        PopupMenuItem<String>(
          height: 44,
          value: 'delete',
          child: Row(
            children: [
              Icon(Icons.delete, color: Colors.red.withValues(alpha: 0.9), size: 18),
              const SizedBox(width: 12),
              Text(
                'Delete',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.red.withValues(alpha: 0.9),
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ],
    );

    if (!mounted || selected == null) return;

    if (selected.startsWith('move:')) {
      final name = selected.substring('move:'.length);
      final to = BookShelf.values.firstWhere((e) => e.name == name);
      LibraryModel().moveBook(book, to);
      _refreshLocalBook();
      setState(() {});
      return;
    }

    if (selected == 'edit') {
      final changed = await showDialog<bool>(
        context: context,
        useRootNavigator: true,
        builder: (_) => BookEditDialog(book: book),
      );
      if (!mounted) return;
      if (changed == true) {
        _refreshLocalBook();
        setState(() {});
      }
      return;
    }

    if (selected == 'delete') {
      LibraryModel().deleteBook(book);
      if (!mounted) return;
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ValueListenableBuilder<Book>(
      valueListenable: _bookVN,
      builder: (context, book, _) {
        final BookShelf shelfType = book.shelfType;

        final title = book.title.trim().isNotEmpty ? book.title.trim() : "Untitled";
        final author = book.author.trim().isNotEmpty ? book.author.trim() : "Unknown author";

        final year = (book.year != null && book.year!.trim().isNotEmpty) ? book.year!.trim() : null;
        final pages = book.pageCount;
        final rating = book.averageRating;
        final ratingCount = book.ratingsCount;

        final publisher = (book.publisher != null && book.publisher!.trim().isNotEmpty)
            ? book.publisher!.trim()
            : null;

        final description = (book.description != null && book.description!.trim().isNotEmpty)
            ? book.description!.trim()
            : null;

        final tags = (book.categories ?? const <String>[])
            .where((t) => t.trim().isNotEmpty)
            .map((t) => t.trim())
            .toList();

        final language = (book.language != null && book.language!.trim().isNotEmpty)
            ? book.language!.trim()
            : null;

        final isbn10 = (book.isbn10 != null && book.isbn10!.trim().isNotEmpty)
            ? book.isbn10!.trim()
            : null;

        final isbn13 = (book.isbn13 != null && book.isbn13!.trim().isNotEmpty)
            ? book.isbn13!.trim()
            : null;

        final coverUrl = (book.coverUrl != null && book.coverUrl!.trim().isNotEmpty)
            ? book.coverUrl!.trim()
            : null;

        final hasReadingStatus = book.status != null;
        final inferredType = _inferProgressType(book);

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
                    Padding(
                      padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                      child: Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.close, color: Colors.white70),
                            onPressed: () => Navigator.of(context).pop(),
                          ),
                          const Spacer(),
                          IconButton(
                            key: _moreBtnKey,
                            icon: const Icon(Icons.more_horiz, color: Colors.white70),
                            onPressed: () => _showMoreMenu(context, book),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            LayoutBuilder(
                              builder: (context, c) {
                                final bool narrow = c.maxWidth < 380;

                                return Row(
                                  children: [
                                    Expanded(
                                      flex: narrow ? 3 : 1,
                                      child: Material(
                                        color: shelfColor(shelfType),
                                        borderRadius: BorderRadius.circular(999),
                                        child: InkWell(
                                          key: _shelfBtnKey,
                                          onTap: () => _showMoveMenu(context, book),
                                          borderRadius: BorderRadius.circular(999),
                                          child: SizedBox(
                                            height: 44,
                                            child: Padding(
                                              padding: const EdgeInsets.symmetric(horizontal: 12),
                                              child: Row(
                                                mainAxisAlignment: MainAxisAlignment.center,
                                                children: [
                                                  shelfIcon(shelfType, size: 18, color: Colors.white),
                                                  const SizedBox(width: 6),
                                                  Flexible(
                                                    child: Text(
                                                      shelfLabel(shelfType),
                                                      maxLines: 1,
                                                      overflow: TextOverflow.ellipsis,
                                                      style: const TextStyle(
                                                        color: Colors.white,
                                                        fontWeight: FontWeight.w800,
                                                      ),
                                                    ),
                                                  ),
                                                  const SizedBox(width: 4),
                                                  const Icon(Icons.expand_more, size: 18, color: Colors.white),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    SizedBox(width: narrow ? 8 : 12),
                                    Expanded(
                                      flex: 2,
                                      child: SizedBox(
                                        height: 44,
                                        child: ElevatedButton.icon(
                                          onPressed: () async {
                                            final changed = await showDialog<bool>(
                                              context: context,
                                              useRootNavigator: true,
                                              builder: (_) => BookEditDialog(book: book),
                                            );

                                            if (!mounted) return;
                                            if (changed == true) {
                                              _refreshLocalBook();
                                              setState(() {});
                                            }
                                          },
                                          icon: const Icon(Icons.edit),
                                          label: const Text(
                                            "Edit",
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: PagePalColors.accent,
                                            foregroundColor: Colors.black,
                                            shape: const StadiumBorder(),
                                            padding: const EdgeInsets.symmetric(horizontal: 14),
                                            textStyle: TextStyle(
                                              fontWeight: FontWeight.w800,
                                              fontSize: narrow ? 14 : 15,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                            const SizedBox(height: 24),
                            _BigCover(coverUrl: coverUrl),
                            const SizedBox(height: 18),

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
                            Text(
                              author,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: Colors.white.withValues(alpha: 0.8),
                              ),
                            ),

                            if (publisher != null) ...[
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
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                if (year != null) _MetaStat(label: "Year", value: year),
                                if (year != null && pages != null) const SizedBox(width: 32),
                                if (pages != null) _MetaStat(label: "Pages", value: pages.toString()),
                                if ((year != null || pages != null) && rating != null) const SizedBox(width: 32),
                                if (rating != null) _MetaStat(label: "Rating", value: rating.toStringAsFixed(1)),
                              ],
                            ),

                            if (rating != null && ratingCount != null) ...[
                              const SizedBox(height: 4),
                              Text(
                                "$ratingCount ratings",
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: Colors.white.withValues(alpha: 0.6),
                                ),
                              ),
                            ],

                            const SizedBox(height: 14),

                            if (!hasReadingStatus) ...[
                              LayoutBuilder(
                                builder: (context, c) {
                                  final bool narrow = c.maxWidth < 380;

                                  final startBtn = SizedBox(
                                    height: 44,
                                    width: double.infinity,
                                    child: ElevatedButton.icon(
                                      onPressed: () async {
                                        final changed = await showDialog<bool>(
                                          context: context,
                                          useRootNavigator: true,
                                          builder: (_) => ReadingStatusDialog(
                                            book: book,
                                            initialStatus: ReadingStatus.reading,
                                          ),
                                        );

                                        if (!mounted) return;
                                        if (changed == true) {
                                          _refreshLocalBook();
                                          setState(() {});
                                        }
                                      },
                                      icon: const Icon(Icons.menu_book_outlined),
                                      label: const Text(
                                        "Start reading",
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: PagePalColors.accent,
                                        foregroundColor: Colors.black,
                                        shape: const StadiumBorder(),
                                        padding: const EdgeInsets.symmetric(horizontal: 14),
                                        textStyle: const TextStyle(fontWeight: FontWeight.w800),
                                      ),
                                    ),
                                  );

                                  final readBtn = SizedBox(
                                    height: 44,
                                    width: double.infinity,
                                    child: OutlinedButton.icon(
                                      onPressed: () async {
                                        final changed = await showDialog<bool>(
                                          context: context,
                                          useRootNavigator: true,
                                          builder: (_) => ReadingStatusDialog(
                                            book: book,
                                            initialStatus: ReadingStatus.read,
                                          ),
                                        );

                                        if (!mounted) return;
                                        if (changed == true) {
                                          _refreshLocalBook();
                                          setState(() {});
                                        }
                                      },
                                      icon: const Icon(Icons.check_circle, color: PagePalColors.accent, size: 20),
                                      label: const Text(
                                        "Mark as read",
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                          color: PagePalColors.accent,
                                        ),
                                      ),
                                      style: OutlinedButton.styleFrom(
                                        shape: const StadiumBorder(),
                                        side: BorderSide(
                                          color: PagePalColors.accent.withValues(alpha: 0.6),
                                          width: 1.2,
                                        ),
                                        backgroundColor: const Color(0xFF042735),
                                        foregroundColor: PagePalColors.accent,
                                        padding: const EdgeInsets.symmetric(horizontal: 14),
                                      ),
                                    ),
                                  );

                                  if (narrow) {
                                    return Column(
                                      children: [
                                        startBtn,
                                        const SizedBox(height: 10),
                                        readBtn,
                                      ],
                                    );
                                  }

                                  return Row(
                                    children: [
                                      Expanded(child: startBtn),
                                      const SizedBox(width: 12),
                                      Expanded(child: readBtn),
                                    ],
                                  );
                                },
                              ),
                            ] else ...[
                              // ✅ OPTION A: pass _bookVN so progress recomputes when _bookVN updates
                              _ReadingStatusesPanel(
                                bookListenable: _bookVN,
                                type: inferredType,
                                statusListenable: _statusVN,
                                onProgress: () async {
                                  final changed = await showDialog<bool>(
                                    context: context,
                                    useRootNavigator: true,
                                    builder: (_) => ReadingProgressDialog(
                                      book: book,
                                      type: inferredType,
                                      initialPages: inferredType == ProgressType.pages ? (book.pagesRead ?? 0) : null,
                                      initialPercentage: inferredType == ProgressType.percentage ? (book.percentageRead ?? 0) : null,
                                      initialMinutesRead: inferredType == ProgressType.time ? (book.timeRead ?? 0) : null,
                                    ),
                                  );

                                  if (!mounted) return;
                                  if (changed == true) {
                                    _refreshLocalBook();
                                    setState(() {});
                                  }
                                },
                              ),
                            ],

                            const SizedBox(height: 18),
                            const SizedBox(height: 12),

                            if (description != null) _DescriptionCard(text: description),

                            if (tags.isNotEmpty)
                              _InfoCard(
                                icon: Icons.category_outlined,
                                title: "Categories",
                                text: tags.take(10).join(", "),
                              ),

                            if (language != null)
                              _InfoCard(
                                icon: Icons.language,
                                title: "Language",
                                text: language,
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

                            const SizedBox(height: 6),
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
      },
    );
  }
}

// ----------------- Reading statuses panel (OPTION A FIXED) -----------------

class _ReadingStatusesPanel extends StatelessWidget {
  final ValueListenable<Book> bookListenable; // ✅ changed
  final ProgressType type;
  final VoidCallback onProgress;
  final ValueListenable<ReadingStatus?> statusListenable;

  const _ReadingStatusesPanel({
    required this.bookListenable,
    required this.type,
    required this.onProgress,
    required this.statusListenable,
  });

  Color _chipColor() => type == ProgressType.time ? const Color(0xFFFFA84A) : PagePalColors.accent;
  Color _progressTextColor() => type == ProgressType.time ? Colors.white : Colors.black;

  Color _barColorForStatus(ReadingStatus? s) {
    if (s == ReadingStatus.read) return Colors.green;
    return _chipColor();
  }

  String _statusLabel(ReadingStatus? s) {
    if (s == null) return "Reading";
    switch (s) {
      case ReadingStatus.reading:
        return "Reading";
      case ReadingStatus.read:
        return "Read";
      case ReadingStatus.notfinished:
        return "Abandoned";
      case ReadingStatus.toread:
        return "To Read";
    }
  }

  int _clampInt(int v, int lo, int hi) {
    if (v < lo) return lo;
    if (v > hi) return hi;
    return v;
  }

  double _clamp01(double v) {
    if (v < 0) return 0;
    if (v > 1) return 1;
    return v;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final loc = MaterialLocalizations.of(context);

    return ValueListenableBuilder<Book>(
      valueListenable: bookListenable,
      builder: (context, book, _) {
        // ✅ all progress computations are now based on the latest book
        final int totalPages = book.pageCount ?? 0;
        final int startPages = book.startPages ?? 0;
        final int endPages = book.endPages ?? (totalPages > 0 ? totalPages : 0);

        final int start = totalPages > 0 ? _clampInt(startPages, 0, totalPages) : startPages;
        final int end = totalPages > 0 ? _clampInt(endPages, start, totalPages) : endPages;
        final int windowSpan = (end - start) > 0 ? (end - start) : 0;

        final int pagesReadRaw = book.pagesRead ?? 0;
        final int pagesRead = totalPages > 0 ? _clampInt(pagesReadRaw, 0, totalPages) : pagesReadRaw;

        final double pctReadStored = (book.percentageRead ?? 0).clamp(0.0, 100.0);

        final int timeTotal = book.timeToReadMinutes ?? 0;
        final int timeRead = book.timeRead ?? 0;

        String line1;
        String line2;
        double barPct;

        if (type == ProgressType.pages) {
          if (windowSpan <= 0) {
            final left = (totalPages - pagesRead).clamp(0, totalPages);
            line1 = '$pagesRead of $totalPages pages';
            line2 = '$left pages left';
            barPct = (totalPages > 0) ? _clamp01(pagesRead / totalPages) : 0.0;
          } else {
            final int readFromStart = (pagesRead - start).clamp(0, windowSpan);
            final int leftInWindow = (windowSpan - readFromStart).clamp(0, windowSpan);
            line1 = '$readFromStart of $windowSpan pages';
            line2 = '$leftInWindow pages left';
            barPct = _clamp01(readFromStart / windowSpan);
          }
        } else if (type == ProgressType.percentage) {
          final leftPct = (100.0 - pctReadStored).clamp(0.0, 100.0);
          line1 = '${pctReadStored.toStringAsFixed(0)}% read';
          line2 = '${leftPct.toStringAsFixed(0)}% left';
          barPct = _clamp01(pctReadStored / 100.0);
        } else {
          String fmtMm(int m) {
            final h = m ~/ 60;
            final mm = m % 60;
            if (h <= 0) return '${mm}m';
            return '${h}h ${mm}m';
          }

          final safeTotal = timeTotal > 0 ? timeTotal : 0;
          final safeRead = safeTotal > 0 ? _clampInt(timeRead, 0, safeTotal) : 0;
          final left = (safeTotal - safeRead).clamp(0, safeTotal);

          line1 = '${fmtMm(safeRead)} of ${fmtMm(safeTotal)}';
          line2 = '${fmtMm(left)} left';
          barPct = (safeTotal > 0) ? _clamp01(safeRead / safeTotal) : 0.0;
        }

        final dateLabel = loc.formatMediumDate(DateTime.now());

        return ValueListenableBuilder<ReadingStatus?>(
          valueListenable: statusListenable,
          builder: (context, status, _) {
            final statusName = _statusLabel(status);
            final bool isRead = status == ReadingStatus.read;

            return Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(18),
              ),
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.waves, size: 18, color: PagePalColors.accent),
                      const SizedBox(width: 8),
                      Text(
                        "Reading status",
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: PagePalColors.accent,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const Spacer(),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.20),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          line1,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: Colors.white.withValues(alpha: 0.9),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          line2,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: Colors.white.withValues(alpha: 0.55),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          statusName,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: Colors.white.withValues(alpha: 0.45),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(999),
                                child: LinearProgressIndicator(
                                  value: barPct,
                                  minHeight: 6,
                                  backgroundColor: Colors.white.withValues(alpha: 0.10),
                                  valueColor: AlwaysStoppedAnimation<Color>(_barColorForStatus(status)),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              '${(barPct * 100).round()}%',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: Colors.white.withValues(alpha: 0.55),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                dateLabel,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: Colors.white.withValues(alpha: 0.9),
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const Spacer(),
                            if (!isRead)
                              _SmallPillButton(
                                label: "Progress",
                                color: _chipColor(),
                                textColor: _progressTextColor(),
                                onTap: onProgress,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _SmallPillButton extends StatelessWidget {
  final String label;
  final Color color;
  final Color textColor;
  final VoidCallback onTap;

  const _SmallPillButton({
    required this.label,
    required this.color,
    required this.textColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: textColor,
            fontWeight: FontWeight.w900,
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}

// ----------------- Helper widgets (unchanged) ---------------------

class _BigCover extends StatefulWidget {
  final String? coverUrl;
  const _BigCover({required this.coverUrl});

  @override
  State<_BigCover> createState() => _BigCoverState();
}

class _BigCoverState extends State<_BigCover> {
  bool _loaded = false;
  bool _failed = false;

  @override
  void didUpdateWidget(covariant _BigCover oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.coverUrl != widget.coverUrl) {
      _loaded = false;
      _failed = false;
    }
  }

  bool _isHttpUrl(String s) {
    final t = s.trim().toLowerCase();
    return t.startsWith('http://') || t.startsWith('https://');
  }

  @override
  Widget build(BuildContext context) {
    const double w = 140;
    const double h = 210;

    Widget frame({required Widget child}) => Container(
      width: w,
      height: h,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
      ),
      alignment: Alignment.center,
      child: child,
    );

    Widget icon() => const Icon(Icons.book_outlined, color: Colors.white70, size: 40);

    Widget spinner() => const SizedBox(
      width: 22,
      height: 22,
      child: CircularProgressIndicator(strokeWidth: 2),
    );

    final raw = (widget.coverUrl ?? '').trim();
    if (raw.isEmpty) return frame(child: icon());

    if (_isHttpUrl(raw)) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: SizedBox(
          width: w,
          height: h,
          child: Stack(
            fit: StackFit.expand,
            children: [
              frame(child: _failed ? icon() : (_loaded ? const SizedBox.shrink() : spinner())),
              if (!_failed)
                Image.network(
                  raw,
                  fit: BoxFit.cover,
                  frameBuilder: (context, child, frameIndex, wasSync) {
                    if (wasSync || frameIndex != null) {
                      if (!_loaded) {
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (mounted) setState(() => _loaded = true);
                        });
                      }
                      return AnimatedOpacity(
                        opacity: 1,
                        duration: const Duration(milliseconds: 180),
                        curve: Curves.easeOut,
                        child: child,
                      );
                    }
                    return const SizedBox.shrink();
                  },
                  errorBuilder: (_, __, ___) {
                    if (!_failed) {
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted) setState(() => _failed = true);
                      });
                    }
                    return const SizedBox.shrink();
                  },
                ),
            ],
          ),
        ),
      );
    }

    if (kIsWeb) return frame(child: icon());

    final f = File(raw);
    if (!f.existsSync()) return frame(child: icon());

    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        width: w,
        height: h,
        child: Image.file(
          f,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => frame(child: icon()),
        ),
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
        Text(label, style: theme.textTheme.bodySmall?.copyWith(color: Colors.white.withValues(alpha: 0.7))),
        const SizedBox(height: 2),
        Text(
          value,
          style: theme.textTheme.bodyMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}

class _InfoCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String text;

  const _InfoCard({required this.icon, required this.title, required this.text});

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
