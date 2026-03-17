import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'dart:typed_data';

import '../book.dart';
import '../model/library_model.dart';
import '../theme/pagepal_colors.dart';

class BookEditDialog extends StatefulWidget {
  final Book book;
  const BookEditDialog({super.key, required this.book});

  @override
  State<BookEditDialog> createState() => _BookEditDialogState();
}

class _BookEditDialogState extends State<BookEditDialog> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _authorCtrl;
  late final TextEditingController _publisherCtrl;
  late final TextEditingController _yearCtrl;
  late final TextEditingController _pageCountCtrl;
  late final TextEditingController _languageCtrl;
  late final TextEditingController _coverUrlCtrl;
  late final TextEditingController _descriptionCtrl;

  late final List<String> _categories;

  // fallback: if user enters a URL and it fails to load, allow a backup URL/file path
  String? _coverFallback;

  bool get _canSave => _titleCtrl.text.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();

    _titleCtrl = TextEditingController(text: widget.book.title);
    _authorCtrl = TextEditingController(text: widget.book.author);
    _publisherCtrl = TextEditingController(text: widget.book.publisher ?? '');
    _yearCtrl = TextEditingController(text: widget.book.year ?? '');
    _pageCountCtrl = TextEditingController(
      text: widget.book.pageCount?.toString() ?? '',
    );
    _languageCtrl = TextEditingController(text: widget.book.language ?? '');
    _coverUrlCtrl = TextEditingController(text: widget.book.coverUrl ?? '');
    _descriptionCtrl = TextEditingController(text: widget.book.description ?? '');

    _categories = (widget.book.categories ?? const <String>[])
        .where((e) => e.trim().isNotEmpty)
        .map((e) => e.trim())
        .toList();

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
    super.dispose();
  }

  bool _isHttpUrl(String s) {
    final t = s.trim().toLowerCase();
    return t.startsWith('http://') || t.startsWith('https://');
  }

  void _toast(BuildContext context, String msg) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
    );
  }

  Future<String> _bytesToTempFile(Uint8List bytes) async {
    final dir = await getTemporaryDirectory();
    final file = File(
      '${dir.path}/pagepal_cover_${DateTime.now().millisecondsSinceEpoch}.png',
    );
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }

  Future<void> _editCoverUrl(GlobalKey anchorKey) async {
    final btnCtx = anchorKey.currentContext;
    if (btnCtx == null) return;

    final RenderBox btnBox = btnCtx.findRenderObject() as RenderBox;
    final RenderBox overlay = Overlay.of(context).context.findRenderObject() as RenderBox;

    final Offset btnTopLeft = btnBox.localToGlobal(Offset.zero, ancestor: overlay);
    final Size btnSize = btnBox.size;

    const double menuWidth = 220;
    const double verticalGap = 8;

    final double top = btnTopLeft.dy + btnSize.height + verticalGap;

    final double left = (btnTopLeft.dx + btnSize.width - menuWidth).clamp(
      8.0,
      overlay.size.width - menuWidth - 8.0,
    );

    final RelativeRect position = RelativeRect.fromLTRB(
      left,
      top,
      overlay.size.width - left - menuWidth,
      overlay.size.height - top,
    );

    final selected = await showMenu<String>(
      context: context,
      position: position,
      color: const Color(0xFF2A2A2A),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      menuPadding: EdgeInsets.zero,
      items: [
        PopupMenuItem(
          height: 36,
          value: "url",
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  "Enter url",
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.white,
                  ),
                ),
              ),
              const Icon(Icons.link, color: Colors.white, size: 18),
            ],
          ),
        ),
        const PopupMenuDivider(height: 1),
        PopupMenuItem(
          height: 36,
          value: "file",
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  "Select from files",
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.white,
                  ),
                ),
              ),
              const Icon(Icons.folder_open, color: Colors.white, size: 18),
            ],
          ),
        ),
      ],
    );

    if (!mounted || selected == null) return;

    if (selected == "url") {
      final ctrl = TextEditingController(text: _coverUrlCtrl.text);
      final res = await showDialog<String>(
        context: context,
        useRootNavigator: true,
        builder: (_) => _SmallInputDialog(
          title: "Edit image",
          hint: "Paste image URL…",
          controller: ctrl,
          actionLabel: "Save",
        ),
      );

      final v = (res ?? '').trim();
      if (!mounted) return;

      if (v.isEmpty || !_isHttpUrl(v)) {
        _toast(context, "Please enter a valid http(s) URL.");
        return;
      }

      final prev = _coverUrlCtrl.text.trim();
      final prevIsUsable = prev.isNotEmpty && prev != v;

      setState(() {
        if (prevIsUsable) _coverFallback = prev;
        _coverUrlCtrl.text = v;
      });
      return;
    }

    // -------- FILE PICKER (FIXED) --------
    // Let the menu route fully close first.
    await Future<void>.delayed(const Duration(milliseconds: 10));

    FilePickerResult? result;
    try {
      result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        allowMultiple: false,
        withData: true, // IMPORTANT: gives bytes when path is null (web)
        lockParentWindow: true, // helps on desktop
      );
    } catch (e) {
      if (!mounted) return;
      _toast(context, "File picker failed: $e");
      return;
    }

    if (!mounted || result == null || result.files.isEmpty) return;

    final picked = result.files.single;

    String? path = picked.path?.trim();

    // Web (and some sandboxed environments) can return null path.
    if (path == null || path.isEmpty) {
      final bytes = picked.bytes;
      if (bytes == null || bytes.isEmpty) {
        _toast(context, "Could not read the selected file.");
        return;
      }
      // Persist bytes to temp so Image.file + your existing logic works.
      path = await _bytesToTempFile(bytes);
    }

    final prev = _coverUrlCtrl.text.trim();
    final prevIsUsable = prev.isNotEmpty && prev != path;

    setState(() {
      if (prevIsUsable) _coverFallback = prev;
      _coverUrlCtrl.text = path!;
    });

    if (kIsWeb) {
      _toast(context, "Image imported (stored temporarily for this session).");
    }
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

    final model = LibraryModel();

    int? parseNullableInt(String s) {
      final t = s.trim();
      if (t.isEmpty) return null;
      return int.tryParse(t);
    }

    String? normalizeNullableString(String s) {
      final t = s.trim();
      return t.isEmpty ? null : t;
    }

    model.updateBook(
      widget.book,
      title: _titleCtrl.text.trim(),
      author: _authorCtrl.text.trim().isEmpty ? "Unknown author" : _authorCtrl.text.trim(),
      description: normalizeNullableString(_descriptionCtrl.text),
      pageCount: parseNullableInt(_pageCountCtrl.text),
      year: normalizeNullableString(_yearCtrl.text),
      coverUrl: normalizeNullableString(_coverUrlCtrl.text),
      categories: List<String>.from(_categories),
      publisher: normalizeNullableString(_publisherCtrl.text),
      language: normalizeNullableString(_languageCtrl.text),
    );

    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cover = _coverUrlCtrl.text.trim().isEmpty ? null : _coverUrlCtrl.text.trim();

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
                            "Edit book",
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

                        _CoverHeader(
                          coverUrl: cover,
                          fallback: _coverFallback,
                          onBadCoverDetected: (badUrl) {
                            if (!mounted) return;
                            final fb = (_coverFallback ?? '').trim();
                            if (fb.isEmpty) return;

                            setState(() {
                              _coverUrlCtrl.text = fb;
                              _coverFallback = badUrl;
                            });
                            _toast(context, "Couldn’t load cover. Reverted to previous image.");
                          },
                          onEditImage: (key) => _editCoverUrl(key),
                        ),

                        const SizedBox(height: 14),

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

                        _InputCard(
                          title: "Language",
                          icon: Icons.language,
                          controller: _languageCtrl,
                          hintText: "e.g. en",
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


// -------------------- UI pieces --------------------

class _CoverHeader extends StatefulWidget {
  final String? coverUrl;
  final String? fallback;

  final void Function(String badUrl) onBadCoverDetected;

  //pass the button key back so the parent can anchor the menu
  final void Function(GlobalKey editButtonKey) onEditImage;

  const _CoverHeader({
    required this.coverUrl,
    required this.fallback,
    required this.onBadCoverDetected,
    required this.onEditImage,
  });

  @override
  State<_CoverHeader> createState() => _CoverHeaderState();
}

class _CoverHeaderState extends State<_CoverHeader> {
  final GlobalKey _editBtnKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _MiniCover(
          coverUrl: widget.coverUrl,
          fallback: widget.fallback,
          onBadCoverDetected: widget.onBadCoverDetected,
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 38,
          child: OutlinedButton(
            key: _editBtnKey,
            onPressed: () => widget.onEditImage(_editBtnKey),
            style: OutlinedButton.styleFrom(
              shape: const StadiumBorder(),
              side: BorderSide(
                color: PagePalColors.accent.withValues(alpha: 0.6),
                width: 1.2,
              ),
              backgroundColor: const Color(0xFF042735),
              foregroundColor: PagePalColors.accent,
            ),
            child: const Text(
              "Edit image",
              style: TextStyle(fontWeight: FontWeight.w900),
            ),
          ),
        ),
      ],
    );
  }
}

class _MiniCover extends StatefulWidget {
  final String? coverUrl;
  final String? fallback;
  final void Function(String badUrl) onBadCoverDetected;

  const _MiniCover({
    required this.coverUrl,
    required this.fallback,
    required this.onBadCoverDetected,
  });

  @override
  State<_MiniCover> createState() => _MiniCoverState();
}

class _MiniCoverState extends State<_MiniCover> {
  bool _failed = false;

  bool _isHttpUrl(String s) {
    final t = s.trim().toLowerCase();
    return t.startsWith('http://') || t.startsWith('https://');
  }

  @override
  void didUpdateWidget(covariant _MiniCover oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.coverUrl != widget.coverUrl) {
      _failed = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    const double w = 110;
    const double h = 165;

    Widget frame(Widget child) => Container(
      width: w,
      height: h,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
      ),
      alignment: Alignment.center,
      child: child,
    );

    Widget placeholderIcon() =>
        const Icon(Icons.book_outlined, color: Colors.white70, size: 36);

    Widget spinner() => const SizedBox(
      width: 22,
      height: 22,
      child: CircularProgressIndicator(strokeWidth: 2),
    );

    final raw = (widget.coverUrl ?? '').trim();
    final fb = (widget.fallback ?? '').trim();

    final display = (!_failed && raw.isNotEmpty) ? raw : (fb.isNotEmpty ? fb : '');

    if (display.isEmpty) return frame(placeholderIcon());

    // NETWORK
    if (_isHttpUrl(display)) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: SizedBox(
          width: w,
          height: h,
          child: Image.network(
            display,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) {
              if (!_failed && raw == display) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (!mounted) return;
                  setState(() => _failed = true);
                  widget.onBadCoverDetected(display);
                });
              }
              if (fb.isNotEmpty && fb != display) {
                return _MiniCover(
                  coverUrl: fb,
                  fallback: null,
                  onBadCoverDetected: (_) {},
                );
              }
              return frame(placeholderIcon());
            },
            loadingBuilder: (context, child, progress) {
              if (progress == null) return child;
              return frame(spinner());
            },
          ),
        ),
      );
    }

    // LOCAL FILE
    final f = File(display);
    if (!f.existsSync()) {
      if (!_failed && raw == display) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          setState(() => _failed = true);
          widget.onBadCoverDetected(display);
        });
      }
      if (fb.isNotEmpty && fb != display) {
        return _MiniCover(
          coverUrl: fb,
          fallback: null,
          onBadCoverDetected: (_) {},
        );
      }
      return frame(placeholderIcon());
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        width: w,
        height: h,
        child: Image.file(
          f,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) {
            if (!_failed && raw == display) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (!mounted) return;
                setState(() => _failed = true);
                widget.onBadCoverDetected(display);
              });
            }
            if (fb.isNotEmpty && fb != display) {
              return _MiniCover(
                coverUrl: fb,
                fallback: null,
                onBadCoverDetected: (_) {},
              );
            }
            return frame(placeholderIcon());
          },
        ),
      ),
    );
  }
}

class _InputCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final TextEditingController controller;
  final String hintText;
  final bool optional;
  final TextInputType? keyboardType;
  final int maxLines;

  const _InputCard({
    required this.title,
    required this.icon,
    required this.controller,
    required this.hintText,
    this.optional = false,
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
              if (optional) ...[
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
