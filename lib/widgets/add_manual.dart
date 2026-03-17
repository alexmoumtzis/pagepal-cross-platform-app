import 'package:flutter/material.dart';

import '../book.dart';
import '../model/library_model.dart';
import '../theme/pagepal_colors.dart';

class AddBookManualDialog extends StatefulWidget {
  const AddBookManualDialog({super.key});

  @override
  State<AddBookManualDialog> createState() => _AddBookManualDialogState();
}

class _AddBookManualDialogState extends State<AddBookManualDialog> {
  // --- controllers (match Edit UI fields) ---
  final _titleCtrl = TextEditingController();
  final _authorCtrl = TextEditingController();
  final _publisherCtrl = TextEditingController();
  final _yearCtrl = TextEditingController();
  final _pageCountCtrl = TextEditingController();
  final _languageCtrl = TextEditingController();
  final _coverUrlCtrl = TextEditingController();
  final _descriptionCtrl = TextEditingController();

  // --- add fields that were missing before ---
  final _isbn10Ctrl = TextEditingController();
  final _isbn13Ctrl = TextEditingController();

  final List<String> _categories = <String>[];

  BookShelf _shelf = BookShelf.library;

  bool get _canSave => _titleCtrl.text.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    _titleCtrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _authorCtrl.dispose();
    _publisherCtrl.dispose();
    _yearCtrl.dispose();
    _pageCountCtrl.dispose();
    _languageCtrl.dispose();
    _coverUrlCtrl.dispose();
    _descriptionCtrl.dispose();
    _isbn10Ctrl.dispose();
    _isbn13Ctrl.dispose();
    super.dispose();
  }

  void _toast(BuildContext context, String msg) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
    );
  }

  Future<void> _addCategory() async {
    final ctrl = TextEditingController();
    final res = await showDialog<String>(
      context: context,
      useRootNavigator: true,
      builder: (_) => _SmallInputDialog(
        title: "Add category",
        hint: "Category…",
        controller: ctrl,
        actionLabel: "Add",
      ),
    );

    final v = (res ?? '').trim();
    if (v.isEmpty) return;

    setState(() {
      if (!_categories.any((e) => e.toLowerCase() == v.toLowerCase())) {
        _categories.add(v);
      }
    });
  }

  void _removeCategory(String v) {
    setState(() => _categories.remove(v));
  }

  void _save() {
    if (!_canSave) return;

    int? parseNullableInt(String s) {
      final t = s.trim();
      if (t.isEmpty) return null;
      return int.tryParse(t);
    }

    String? normalizeNullableString(String s) {
      final t = s.trim();
      return t.isEmpty ? null : t;
    }

    final title = _titleCtrl.text.trim();
    final author = _authorCtrl.text.trim().isEmpty ? "Unknown author" : _authorCtrl.text.trim();

    final isbn10 = normalizeNullableString(_isbn10Ctrl.text);
    final isbn13 = normalizeNullableString(_isbn13Ctrl.text);

    final book = Book.create(
      title: title,
      author: author,
      shelfType: _shelf,
      pageCount: parseNullableInt(_pageCountCtrl.text),
      year: normalizeNullableString(_yearCtrl.text),
      coverUrl: normalizeNullableString(_coverUrlCtrl.text),
      categories: _categories.isEmpty ? null : List<String>.from(_categories),
      publisher: normalizeNullableString(_publisherCtrl.text),
      language: normalizeNullableString(_languageCtrl.text),
      description: normalizeNullableString(_descriptionCtrl.text),
      isbn10: isbn10,
      isbn13: isbn13,
    );

    LibraryModel().addBook(book, _shelf);
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Container(
          color: const Color(0xFF181818),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: 560,
              minWidth: 320,
              maxHeight: 760,
            ),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 10, 8, 8),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.white70),
                        onPressed: () => Navigator.of(context).pop(false),
                      ),
                      Expanded(
                        child: Center(
                          child: Text(
                            "Add book",
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: _canSave ? _save : null,
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.white,
                          backgroundColor: Colors.white.withValues(alpha: 0.08),
                          shape: const StadiumBorder(),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        ),
                        child: const Text("Save", style: TextStyle(fontWeight: FontWeight.w800)),
                      ),
                      const SizedBox(width: 6),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                    child: Column(
                      children: [
                        const SizedBox(height: 6),

                        // Add to (same "card" feel as edit)
                        _ShelfCard(
                          shelf: _shelf,
                          onChanged: (v) => setState(() => _shelf = v),
                        ),
                        const SizedBox(height: 12),

                        _InputCard(
                          title: "Title",
                          icon: Icons.title,
                          controller: _titleCtrl,
                          hintText: "Insert title…",
                        ),
                        const SizedBox(height: 12),

                        _InputCard(
                          title: "Author(s)",
                          icon: Icons.person_outline,
                          controller: _authorCtrl,
                          hintText: "Insert author…",
                          optional: true,
                        ),
                        const SizedBox(height: 12),

                        _InputCard(
                          title: "Publisher",
                          icon: Icons.local_library_outlined,
                          controller: _publisherCtrl,
                          hintText: "Insert publisher…",
                          optional: true,
                        ),
                        const SizedBox(height: 12),

                        Row(
                          children: [
                            Expanded(
                              child: _InputCard(
                                title: "Year",
                                icon: Icons.calendar_month,
                                controller: _yearCtrl,
                                hintText: "e.g. 2004",
                                optional: true,
                                keyboardType: TextInputType.number,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _InputCard(
                                title: "Pages",
                                icon: Icons.menu_book_outlined,
                                controller: _pageCountCtrl,
                                hintText: "e.g. 100",
                                optional: true,
                                keyboardType: TextInputType.number,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        Row(
                          children: [
                            Expanded(
                              child: _InputCard(
                                title: "ISBN 10",
                                icon: Icons.qr_code_2,
                                controller: _isbn10Ctrl,
                                hintText: "Optional",
                                optional: true,
                                showOptionalLabel: false,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _InputCard(
                                title: "ISBN 13",
                                icon: Icons.qr_code,
                                controller: _isbn13Ctrl,
                                hintText: "Optional",
                                optional: true,
                                showOptionalLabel: false,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        _InputCard(
                          title: "Language",
                          icon: Icons.language,
                          controller: _languageCtrl,
                          hintText: "e.g. en",
                          optional: true,
                        ),
                        const SizedBox(height: 12),

                        _InputCard(
                          title: "Cover image",
                          icon: Icons.image_outlined,
                          controller: _coverUrlCtrl,
                          hintText: "Paste image URL or file path…",
                          optional: true,
                        ),
                        const SizedBox(height: 12),

                        _InputCard(
                          title: "Description",
                          icon: Icons.description_outlined,
                          controller: _descriptionCtrl,
                          hintText: "Insert description…",
                          optional: true,
                          maxLines: 6,
                        ),
                        const SizedBox(height: 12),

                        _CategoriesCard(
                          categories: _categories,
                          onAdd: _addCategory,
                          onRemove: _removeCategory,
                        ),

                        const SizedBox(height: 10),

                        // small validation hint (optional)
                        if (!_canSave)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              "Title is required to save.",
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: Colors.white.withValues(alpha: 0.45),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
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

// -------------------- UI pieces (copied to match Edit Book look) --------------------

class _InputCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final TextEditingController controller;
  final String hintText;
  final bool optional;
  final bool showOptionalLabel; //  add
  final TextInputType? keyboardType;
  final int maxLines;

  const _InputCard({
    required this.title,
    required this.icon,
    required this.controller,
    required this.hintText,
    this.optional = false,
    this.showOptionalLabel = true, // add
    this.keyboardType,
    this.maxLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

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
              Icon(icon, size: 18, color: PagePalColors.accent),
              const SizedBox(width: 8),
              Text(
                title,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: PagePalColors.accent,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (optional && showOptionalLabel) ...[
                const SizedBox(width: 8),
                Text(
                  "optional",
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.white.withValues(alpha: 0.45),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: controller,
            keyboardType: keyboardType,
            maxLines: maxLines,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
            decoration: InputDecoration(
              hintText: hintText,
              hintStyle: theme.textTheme.bodyMedium?.copyWith(
                color: Colors.white.withValues(alpha: 0.35),
                fontWeight: FontWeight.w600,
              ),
              filled: true,
              fillColor: Colors.white.withValues(alpha: 0.04),
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(
                  color: PagePalColors.accent.withValues(alpha: 0.6),
                  width: 1.2,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}


class _ShelfCard extends StatelessWidget {
  final BookShelf shelf;
  final ValueChanged<BookShelf> onChanged;

  const _ShelfCard({
    required this.shelf,
    required this.onChanged,
  });

  String _label(BookShelf s) => switch (s) {
    BookShelf.library => "Library",
    BookShelf.wishlist => "Wishlist",
    BookShelf.borrowed => "Borrowed",
  };

  IconData _icon(BookShelf s) => switch (s) {
    BookShelf.library => Icons.library_books_outlined,
    BookShelf.wishlist => Icons.bookmark_border,
    BookShelf.borrowed => Icons.account_balance_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final key = GlobalKey();

    Future<void> openMenu() async {
      final btnCtx = key.currentContext;
      if (btnCtx == null) return;

      final RenderBox btnBox = btnCtx.findRenderObject() as RenderBox;
      final RenderBox overlay =
      Overlay.of(context).context.findRenderObject() as RenderBox;

      final Offset topLeft = btnBox.localToGlobal(Offset.zero, ancestor: overlay);
      final Size size = btnBox.size;

      const double menuWidth = 180;
      const double gap = 8;

      final double top = topLeft.dy + size.height + gap;
      final double left = (topLeft.dx + size.width - menuWidth).clamp(
        8.0,
        overlay.size.width - menuWidth - 8.0,
      );

      final position = RelativeRect.fromLTRB(
        left,
        top,
        overlay.size.width - left - menuWidth,
        overlay.size.height - top,
      );

      final selected = await showMenu<BookShelf>(
        context: context,
        position: position,
        color: const Color(0xFF2A2A2A),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        menuPadding: EdgeInsets.zero,
        elevation: 0,
        items: [
          for (final s in BookShelf.values) ...[
            PopupMenuItem<BookShelf>(
              height: 42,
              value: s,
              child: Row(
                children: [
                  Icon(_icon(s), size: 18, color: Colors.white),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _label(s),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (s == shelf)
                    const Icon(Icons.check, color: Colors.white70, size: 18),
                ],
              ),
            ),
            if (s != BookShelf.values.last) const PopupMenuDivider(height: 1),
          ],
        ],
      );

      if (selected == null) return;
      onChanged(selected);
    }

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(18),
      ),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      child: Row(
        children: [
          // Left label area (forced to show)
          Expanded(
            child: Row(
              children: [
                Icon(Icons.playlist_add, size: 18, color: PagePalColors.accent),
                const SizedBox(width: 8),
                Text(
                  "Add to",
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: PagePalColors.accent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),

          // Right pill (fixed)
          InkWell(
            key: key,
            onTap: openMenu,
            borderRadius: BorderRadius.circular(999),
            child: Container(
              height: 38,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.20),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _label(shelf),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Icon(Icons.expand_more, color: Colors.white.withValues(alpha: 0.75)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}



class _CategoriesCard extends StatelessWidget {
  final List<String> categories;
  final VoidCallback onAdd;
  final void Function(String v) onRemove;

  const _CategoriesCard({
    required this.categories,
    required this.onAdd,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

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
              const Icon(Icons.category_outlined, size: 18, color: PagePalColors.accent),
              const SizedBox(width: 8),
              Text(
                "Categories",
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: PagePalColors.accent,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              SizedBox(
                height: 28,
                child: OutlinedButton.icon(
                  onPressed: onAdd,
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text("Add"),
                  style: OutlinedButton.styleFrom(
                    shape: const StadiumBorder(),
                    side: BorderSide(
                      color: PagePalColors.accent.withValues(alpha: 0.55),
                      width: 1.1,
                    ),
                    foregroundColor: PagePalColors.accent,
                    backgroundColor: Colors.white.withValues(alpha: 0.04),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    textStyle: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (categories.isEmpty)
            Text(
              "None",
              style: theme.textTheme.bodySmall?.copyWith(
                color: Colors.white.withValues(alpha: 0.45),
                fontWeight: FontWeight.w600,
              ),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final c in categories)
                  _ChipPill(
                    text: c,
                    onRemove: () => onRemove(c),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _ChipPill extends StatelessWidget {
  final String text;
  final VoidCallback onRemove;

  const _ChipPill({required this.text, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.20),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            text,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.9),
              fontWeight: FontWeight.w800,
              fontSize: 12,
            ),
          ),
          const SizedBox(width: 6),
          InkWell(
            onTap: onRemove,
            borderRadius: BorderRadius.circular(999),
            child: Icon(Icons.close, size: 16, color: Colors.white.withValues(alpha: 0.65)),
          ),
        ],
      ),
    );
  }
}

class _SmallInputDialog extends StatelessWidget {
  final String title;
  final String hint;
  final TextEditingController controller;
  final String actionLabel;

  const _SmallInputDialog({
    required this.title,
    required this.hint,
    required this.controller,
    required this.actionLabel,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Container(
          color: const Color(0xFF181818),
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(null),
                    icon: const Icon(Icons.close, color: Colors.white70),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              TextField(
                controller: controller,
                autofocus: true,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
                decoration: InputDecoration(
                  hintText: hint,
                  hintStyle: theme.textTheme.bodyMedium?.copyWith(
                    color: Colors.white.withValues(alpha: 0.35),
                    fontWeight: FontWeight.w600,
                  ),
                  filled: true,
                  fillColor: Colors.white.withValues(alpha: 0.04),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: PagePalColors.accent.withValues(alpha: 0.6), width: 1.2),
                  ),
                ),
                onSubmitted: (v) => Navigator.of(context).pop(v),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Spacer(),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(null),
                    child: Text(
                      "Cancel",
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.7),
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(controller.text),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: PagePalColors.accent,
                      foregroundColor: Colors.black,
                      shape: const StadiumBorder(),
                      textStyle: const TextStyle(fontWeight: FontWeight.w900),
                    ),
                    child: Text(actionLabel),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
