import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../book.dart';
import '../model/library_model.dart';
import '../theme/pagepal_colors.dart';
import '../widgets/search_bar.dart';
import 'book_card.dart';
import 'empty_state.dart';

enum _BulkAction { delete, status, move }
enum _BulkMove { library, wishlist, borrowed }

// SORT FIELDS
enum _SortField {
  title,
  author,
  year,
  pageCount,
  language,
  publisher,
  averageRating,
  ratingsCount,
}

class BooksScreen extends StatefulWidget {
  final String title;
  final LibraryModel library;

  const BooksScreen({
    super.key,
    required this.title,
    required this.library,
  });

  @override
  State<BooksScreen> createState() => _BooksScreenState();
}

class _BooksScreenState extends State<BooksScreen> {
  final TextEditingController _searchCtrl = TextEditingController();

  // --------- Selection mode (step 1) ----------
  bool _selectMode = false;
  final Set<String> _selectedIds = <String>{};

  // ✅ SORT STATE
  _SortField _sortField = _SortField.title;

  void _selectAll(List<Book> visibleBooks) {
    setState(() {
      _selectMode = true;
      _selectedIds
        ..clear()
        ..addAll(visibleBooks.map((b) => b.id));
    });
  }

  bool _allSelected(List<Book> visibleBooks) =>
      visibleBooks.isNotEmpty && _selectedIds.length == visibleBooks.length;

  void _enterSelectMode() {
    setState(() => _selectMode = true);
  }

  void _exitSelectMode() {
    setState(() {
      _selectMode = false;
      _selectedIds.clear();
    });
  }

  void _toggleSelected(String id) {
    setState(() {
      _selectMode = true;
      if (_selectedIds.contains(id)) {
        _selectedIds.remove(id);
        if (_selectedIds.isEmpty) _selectMode = false;
      } else {
        _selectedIds.add(id);
      }
    });
  }

  List<Book> _selectedBooks() {
    return _selectedIds
        .map((id) => widget.library.getById(id))
        .whereType<Book>()
        .toList();
  }

  BookShelf _mapBulkMove(_BulkMove m) {
    switch (m) {
      case _BulkMove.library:
        return BookShelf.library;
      case _BulkMove.wishlist:
        return BookShelf.wishlist;
      case _BulkMove.borrowed:
        return BookShelf.borrowed;
    }
  }

  Future<bool> _confirmDelete(BuildContext context, int count) async {
    final res = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF2A2A2A),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: const Text("Delete books", style: TextStyle(color: Colors.white)),
        content: Text(
          "Delete $count selected ${count == 1 ? "book" : "books"}?",
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text("Cancel", style: TextStyle(color: Colors.white.withValues(alpha: 0.8))),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("Delete", style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
    return res ?? false;
  }

  void _bulkDelete(BuildContext context) async {
    final books = _selectedBooks();
    if (books.isEmpty) return;

    final ok = await _confirmDelete(context, books.length);
    if (!ok) return;

    for (final b in books) {
      widget.library.deleteBook(b);
    }

    _closeBulkMenus();
    _exitSelectMode();
  }

  void _bulkMove(BuildContext context, _BulkMove move) {
    final books = _selectedBooks();
    if (books.isEmpty) return;

    final shelf = _mapBulkMove(move);

    for (final b in books) {
      widget.library.moveBook(b, shelf);
    }

    _closeBulkMenus();
    _exitSelectMode();
  }

  OverlayEntry? _bulkMainEntry;
  OverlayEntry? _bulkSubEntry;

  void _closeBulkMenus() {
    _bulkSubEntry?.remove();
    _bulkSubEntry = null;

    _bulkMainEntry?.remove();
    _bulkMainEntry = null;
  }

  Future<void> _showBulkMenu(BuildContext pageContext, BuildContext anchorContext) async {
    _closeBulkMenus();

    final overlay = Overlay.of(pageContext);
    final overlayBox = overlay.context.findRenderObject() as RenderBox;
    final anchorBox = anchorContext.findRenderObject() as RenderBox;

    final anchorPos = anchorBox.localToGlobal(Offset.zero, ancestor: overlayBox);
    final anchorSize = anchorBox.size;

    const menuW = 250.0;
    const itemH = 44.0;
    const radius = 14.0;

    final mainLeft = (anchorPos.dx + anchorSize.width - menuW)
        .clamp(8.0, overlayBox.size.width - menuW - 8.0);
    final mainTop = anchorPos.dy + anchorSize.height + 8;

    void openSubMenu({
      required double top,
      required List<Widget> children,
      double width = 260,
    }) {
      _bulkSubEntry?.remove();
      _bulkSubEntry = OverlayEntry(
        builder: (_) => Stack(
          children: [
            Positioned(
              left: (mainLeft + menuW + 8).clamp(8.0, overlayBox.size.width - width - 8.0),
              top: top,
              width: width,
              child: Material(
                color: const Color(0xFF2A2A2A),
                borderRadius: BorderRadius.circular(radius),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(radius),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: children,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
      overlay.insert(_bulkSubEntry!);
    }

    Widget divider() => Container(height: 1, color: Colors.white.withValues(alpha: 0.10));

    Widget menuRow({
      required Widget leading,
      required String text,
      Color textColor = Colors.white,
      bool hasChevron = false,
      VoidCallback? onTap,
      int maxLines = 1,
    }) {
      return InkWell(
        onTap: onTap,
        child: SizedBox(
          height: itemH,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              children: [
                leading,
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    text,
                    maxLines: maxLines,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(pageContext).textTheme.bodyMedium?.copyWith(color: textColor),
                  ),
                ),
                if (hasChevron) const Icon(Icons.chevron_right, color: Colors.white54, size: 18),
              ],
            ),
          ),
        ),
      );
    }

    _bulkMainEntry = OverlayEntry(
      builder: (_) => Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: _closeBulkMenus,
              child: const SizedBox.expand(),
            ),
          ),
          Positioned(
            left: mainLeft,
            top: mainTop,
            width: menuW,
            child: Material(
              color: const Color(0xFF2A2A2A),
              borderRadius: BorderRadius.circular(radius),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(radius),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    menuRow(
                      leading: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 18),
                      text: "Delete",
                      textColor: Colors.redAccent,
                      onTap: () => _bulkDelete(pageContext),
                    ),
                    divider(),
                    menuRow(
                      leading: const Icon(Icons.drive_file_move_outline, color: Colors.white70, size: 18),
                      text: "Move...",
                      hasChevron: true,
                      onTap: () {
                        openSubMenu(
                          top: mainTop + itemH * 2,
                          children: [
                            menuRow(
                              leading: const SizedBox(width: 18, height: 18),
                              text: "Library",
                              onTap: () => _bulkMove(pageContext, _BulkMove.library),
                            ),
                            divider(),
                            menuRow(
                              leading: const SizedBox(width: 18, height: 18),
                              text: "Wishlist",
                              onTap: () => _bulkMove(pageContext, _BulkMove.wishlist),
                            ),
                            divider(),
                            menuRow(
                              leading: const SizedBox(width: 18, height: 18),
                              text: "Borrowed",
                              onTap: () => _bulkMove(pageContext, _BulkMove.borrowed),
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );

    overlay.insert(_bulkMainEntry!);
  }

  @override
  void dispose() {
    _closeBulkMenus();
    _searchCtrl.dispose();
    super.dispose();
  }

  ValueListenable<List<Book>> _listenableForTitle() {
    switch (widget.title) {
      case "All":
        return widget.library.allBooks;
      case "Library":
        return widget.library.libraryBooks;
      case "Wishlist":
        return widget.library.wishlistBooks;
      case "Borrowed":
        return widget.library.borrowedBooks;
      default:
        return widget.library.allBooks;
    }
  }

  bool _matches(Book b, String q) {
    if (q.isEmpty) return true;
    final query = q.toLowerCase().trim();

    final title = b.title.toLowerCase();
    final author = b.author.toLowerCase();
    final isbn10 = (b.isbn10 ?? "").toLowerCase();
    final isbn13 = (b.isbn13 ?? "").toLowerCase();

    return title.contains(query) || author.contains(query) || isbn10.contains(query) || isbn13.contains(query);
  }

  // ---------- Badge inference helpers (ID-based) ----------
  Set<String> _idSet(List<Book> books) => books.map((b) => b.id).toSet();

  List<BadgeSpec> _badgesForBook({
    required Book book,
    required Set<String> wishlistIds,
    required Set<String> libraryIds,
    required Set<String> borrowedIds,
  }) {
    final id = book.id;
    final badges = <BadgeSpec>[];

    if (wishlistIds.contains(id)) {
      badges.add(const BadgeSpec(icon: Icons.bookmark, color: PagePalColors.shelfWishlist));
    }

    if (libraryIds.contains(id)) {
      badges.add(const BadgeSpec(svgPath: 'assets/icons/library.svg', color: PagePalColors.shelfLibrary));
    }

    if (borrowedIds.contains(id)) {
      badges.add(const BadgeSpec(icon: Icons.account_balance, color: PagePalColors.shelfBorrowed));
    }

    return badges;
  }

  // ---------- Responsive grid helpers ----------
  int _crossAxisCountFor(double width) {
    if (width < 600) return 1;
    if (width < 900) return 2;
    return 3;
  }

  double _childAspectRatioFor(int cols) {
    if (cols == 1) return 2.9;
    if (cols == 2) return 3.2;
    return 3.8;
  }

  // =========================
  // ✅ SORTING LOGIC
  // =========================

  String _sortLabel(_SortField f) => switch (f) {
    _SortField.title => "By title",
    _SortField.author => "By author",
    _SortField.year => "By year",
    _SortField.pageCount => "By pages",
    _SortField.language => "By language",
    _SortField.publisher => "By publisher",
    _SortField.averageRating => "By average rating",
    _SortField.ratingsCount => "By ratings count",
  };

  int _cmpString(String? a, String? b) {
    final aa = (a ?? "").trim();
    final bb = (b ?? "").trim();

    final aEmpty = aa.isEmpty;
    final bEmpty = bb.isEmpty;
    if (aEmpty && bEmpty) return 0;
    if (aEmpty) return 1; // empty last
    if (bEmpty) return -1;

    return aa.toLowerCase().compareTo(bb.toLowerCase());
  }

  int _cmpNum(num? a, num? b) {
    if (a == null && b == null) return 0;
    if (a == null) return 1; // null last
    if (b == null) return -1;
    return a.compareTo(b);
  }

  int _compareBooks(Book a, Book b) {
    switch (_sortField) {
      case _SortField.title:
        return _cmpString(a.title, b.title);

      case _SortField.author:
        return _cmpString(a.author, b.author);

      case _SortField.year:
      // try numeric year first; fallback to string
        final ay = int.tryParse((a.year ?? "").trim());
        final by = int.tryParse((b.year ?? "").trim());
        final numCmp = _cmpNum(ay, by);
        if (numCmp != 0) return numCmp;
        return _cmpString(a.year, b.year);

      case _SortField.pageCount:
        return _cmpNum(a.pageCount, b.pageCount);

      case _SortField.language:
        return _cmpString(a.language, b.language);

      case _SortField.publisher:
        return _cmpString(a.publisher, b.publisher);

      case _SortField.averageRating:
        return _cmpNum(a.averageRating, b.averageRating);

      case _SortField.ratingsCount:
        return _cmpNum(a.ratingsCount, b.ratingsCount);
    }
  }

  List<Book> _sortedCopy(List<Book> books) {
    final out = List<Book>.from(books);
    out.sort(_compareBooks);
    return out;
  }

  // =========================
  // ✅ SORT MENU (LIKE PIC 1)
  // =========================

  Future<void> _showSortMenu(BuildContext pageContext, BuildContext anchorContext) async {
    final overlay = Overlay.of(pageContext).context.findRenderObject() as RenderBox;
    final box = anchorContext.findRenderObject() as RenderBox;
    final pos = box.localToGlobal(Offset.zero, ancestor: overlay);

    // anchor under the three-dots button (same pattern you already use)
    final position = RelativeRect.fromRect(
      Rect.fromLTWH(
        pos.dx,
        pos.dy + box.size.height + 8,
        box.size.width,
        box.size.height,
      ),
      Offset.zero & overlay.size,
    );

    const bg = Color(0xFF2A2A2A);

    PopupMenuItem<_SortField> item(_SortField f) {
      final selected = f == _sortField;
      return PopupMenuItem<_SortField>(
        value: f,
        height: 44,
        child: Row(
          children: [
            SizedBox(
              width: 22,
              child: selected
                  ? const Icon(Icons.check, color: Colors.white, size: 18)
                  : const SizedBox.shrink(),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                _sortLabel(f),
                style: Theme.of(pageContext).textTheme.bodyMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final selected = await showMenu<_SortField>(
      context: pageContext,
      position: position,
      color: bg,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      menuPadding: EdgeInsets.zero,
      elevation: 0,
      items: [
        // header (non-selectable) like your screenshot
        PopupMenuItem<_SortField>(
          enabled: false,
          height: 48,
          child: Row(
            children: [
              const SizedBox(width: 6),
              Text(
                "Sort",
                style: Theme.of(pageContext).textTheme.bodyMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Spacer(),
              Icon(Icons.expand_less, color: Colors.white.withValues(alpha: 0.65), size: 20),
              const SizedBox(width: 2),
            ],
          ),
        ),
        const PopupMenuDivider(height: 1),

        item(_SortField.title),
        item(_SortField.author),
        item(_SortField.year),
        item(_SortField.pageCount),
        item(_SortField.language),
        item(_SortField.publisher),
        item(_SortField.averageRating),
        item(_SortField.ratingsCount),
      ],
    );

    if (selected == null) return;

    setState(() {
      _sortField = selected;
    });
  }

  Future<void> showLibraryMenu(BuildContext pageContext, BuildContext anchorContext) async {
    final overlay = Overlay.of(pageContext).context.findRenderObject() as RenderBox;
    final box = anchorContext.findRenderObject() as RenderBox;
    final pos = box.localToGlobal(Offset.zero, ancestor: overlay);

    final position = RelativeRect.fromRect(
      Rect.fromLTWH(
        pos.dx,
        pos.dy + box.size.height + 8,
        box.size.width,
        box.size.height,
      ),
      Offset.zero & overlay.size,
    );

    final selected = await showMenu<String>(
      context: pageContext,
      position: position,
      color: const Color(0xFF2A2A2A),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      menuPadding: EdgeInsets.zero,
      items: [
        PopupMenuItem(
          height: 44,
          value: "select",
          child: Row(
            children: [
              const Icon(Icons.circle_outlined, color: Colors.white70, size: 18),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  "Select books",
                  style: Theme.of(pageContext).textTheme.bodyMedium?.copyWith(color: Colors.white),
                ),
              ),
            ],
          ),
        ),
        const PopupMenuDivider(height: 1),
        PopupMenuItem(
          height: 44,
          value: "sort",
          child: Row(
            children: [
              const Icon(Icons.sort, color: Colors.white70, size: 18),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  "Sort",
                  style: Theme.of(pageContext).textTheme.bodyMedium?.copyWith(color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      ],
    );

    if (selected == null) return;

    switch (selected) {
      case "select":
        _enterSelectMode();
        break;
      case "sort":
      // ✅ open the sort popup anchored at the same button
        await _showSortMenu(pageContext, anchorContext);
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final booksListenable = _listenableForTitle();
    final width = MediaQuery.of(context).size.width;
    final searchWidth = (width * 0.55).clamp(160.0, 320.0);

    return Scaffold(
      appBar: AppBar(
        leading: const BackButton(color: PagePalColors.accent),
        title: Text(widget.title),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: ValueListenableBuilder<List<Book>>(
              valueListenable: booksListenable,
              builder: (context, baseBooks, _) {
                var filtered = baseBooks.where((b) => _matches(b, _searchCtrl.text)).toList();
                filtered = _sortedCopy(filtered); // apply sorting here (also for select mode)

                if (_selectMode) {
                  final allSel = _allSelected(filtered);

                  return Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      InkWell(
                        borderRadius: BorderRadius.circular(999),
                        onTap: _exitSelectMode,
                        child: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: PagePalColors.accent.withValues(alpha: 0.15),
                            border: Border.all(
                              color: PagePalColors.accent.withValues(alpha: 0.45),
                              width: 1,
                            ),
                          ),
                          child: const Icon(Icons.check, color: PagePalColors.accent, size: 20),
                        ),
                      ),
                      const SizedBox(width: 10),
                      InkWell(
                        borderRadius: BorderRadius.circular(999),
                        onTap: () => _selectAll(filtered),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(999),
                            color: Colors.white.withValues(alpha: 0.08),
                            border: Border.all(color: Colors.white.withValues(alpha: 0.12), width: 1),
                          ),
                          child: Text(
                            allSel ? "Selected" : "Select All",
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Builder(
                        builder: (btnCtx) => InkWell(
                          borderRadius: BorderRadius.circular(999),
                          onTap: () => _showBulkMenu(context, btnCtx),
                          child: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white.withValues(alpha: 0.08),
                              border: Border.all(color: Colors.white.withValues(alpha: 0.12), width: 1),
                            ),
                            child: const Icon(Icons.filter_none, color: Colors.white, size: 18),
                          ),
                        ),
                      ),
                    ],
                  );
                }

                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Builder(
                      builder: (btnCtx) => InkWell(
                        borderRadius: BorderRadius.circular(999),
                        onTap: () => showLibraryMenu(context, btnCtx),
                        child: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: PagePalColors.accent.withValues(alpha: 0.15),
                            border: Border.all(
                              color: PagePalColors.accent.withValues(alpha: 0.45),
                              width: 1,
                            ),
                          ),
                          child: const Icon(Icons.more_horiz, color: PagePalColors.accent, size: 20),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    SizedBox(
                      width: searchWidth,
                      child: SearchBookBar(
                        controller: _searchCtrl,
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
      body: ValueListenableBuilder<List<Book>>(
        valueListenable: booksListenable,
        builder: (context, baseBooks, _) {
          var filtered = baseBooks.where((b) => _matches(b, _searchCtrl.text)).toList();
          filtered = _sortedCopy(filtered); // apply sorting to grid too

          return ValueListenableBuilder<List<Book>>(
            valueListenable: widget.library.wishlistBooks,
            builder: (context, wishlist, _) {
              return ValueListenableBuilder<List<Book>>(
                valueListenable: widget.library.libraryBooks,
                builder: (context, library, _) {
                  return ValueListenableBuilder<List<Book>>(
                    valueListenable: widget.library.borrowedBooks,
                    builder: (context, borrowed, _) {
                      final wishlistIds = _idSet(wishlist);
                      final libraryIds = _idSet(library);
                      final borrowedIds = _idSet(borrowed);

                      if (filtered.isEmpty) {
                        return EmptyState(
                          message: _searchCtrl.text.trim().isEmpty
                              ? 'No books in this section'
                              : 'No results for "${_searchCtrl.text.trim()}"',
                          icon: _searchCtrl.text.trim().isEmpty
                              ? Icons.menu_book_outlined
                              : Icons.search_off,
                        );
                      }

                      final cols = _crossAxisCountFor(width);
                      final aspect = _childAspectRatioFor(cols);

                      final bool isAndroid =
                          !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
                      final double? androidOneColExtent =
                      (isAndroid && cols == 1) ? 152.0 : null;

                      final double maxCardHeight = 130.0;

                      final double? gridItemHeight = androidOneColExtent == null
                          ? maxCardHeight
                          : androidOneColExtent.clamp(0.0, maxCardHeight);

                      return Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "${filtered.length} ${filtered.length == 1 ? "book" : "books"}",
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            const SizedBox(height: 12),
                            Expanded(
                              child: GridView.builder(
                                itemCount: filtered.length,
                                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: cols,
                                  mainAxisSpacing: 12,
                                  crossAxisSpacing: 12,
                                  mainAxisExtent: gridItemHeight,
                                  childAspectRatio: gridItemHeight == null ? aspect : 1.0,
                                ),
                                itemBuilder: (context, i) {
                                  final b = filtered[i];

                                  final badges = _badgesForBook(
                                    book: b,
                                    wishlistIds: wishlistIds,
                                    libraryIds: libraryIds,
                                    borrowedIds: borrowedIds,
                                  );

                                  final isSelected = _selectedIds.contains(b.id);

                                  return GestureDetector(
                                    onTap: () {
                                      if (_selectMode) _toggleSelected(b.id);
                                    },
                                    onLongPress: () {
                                      _enterSelectMode();
                                      _toggleSelected(b.id);
                                    },
                                    child: AnimatedOpacity(
                                      duration: const Duration(milliseconds: 140),
                                      opacity: _selectMode ? (isSelected ? 1.0 : 0.35) : 1.0,
                                      child: AnimatedContainer(
                                        duration: const Duration(milliseconds: 140),
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(12),
                                          border: (_selectMode && isSelected)
                                              ? Border.all(color: PagePalColors.accent, width: 2)
                                              : null,
                                        ),
                                        child: IgnorePointer(
                                          ignoring: _selectMode,
                                          child: BookCard(
                                            book: b,
                                            badges: badges,
                                            compact: cols == 1 ? false : (width < 700),
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
