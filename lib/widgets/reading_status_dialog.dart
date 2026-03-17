import 'package:flutter/material.dart';
import 'package:pagepal/widgets/reading_progress.dart';
import '../book.dart';
import '../model/library_model.dart';
import '../theme/pagepal_colors.dart';

enum ProgressType { pages, percentage, time }

class ReadingStatusDialog extends StatefulWidget {
  final Book book;
  final ReadingStatus? initialStatus;

  const ReadingStatusDialog({
    super.key,
    required this.book,
    this.initialStatus,
  });

  @override
  State<ReadingStatusDialog> createState() => _ReadingStatusDialogState();
}

class _ReadingStatusDialogState extends State<ReadingStatusDialog> {
  ProgressType _type = ProgressType.pages;
  late ReadingStatus _status;

  late final TextEditingController _pagesCtrl;
  final _startPageCtrl = TextEditingController();
  final _endPageCtrl = TextEditingController();
  final _minutesToReadCtrl = TextEditingController();

  bool get _saveEnabled {
    if (_type == ProgressType.time) {
      final v = int.tryParse(_minutesToReadCtrl.text.trim()) ?? 0;
      return v > 0;
    }
    final v = int.tryParse(_pagesCtrl.text.trim()) ?? 0;
    return v > 0;
  }

  @override
  void initState() {
    super.initState();

    _pagesCtrl = TextEditingController(text: widget.book.pageCount?.toString() ?? '');

    if (widget.book.timeToReadMinutes != null) {
      _type = ProgressType.time;
      _minutesToReadCtrl.text = widget.book.timeToReadMinutes?.toString() ?? '';
    } else if (widget.book.pageCount != null) {
      _pagesCtrl.text = widget.book.pageCount!.toString();
    }

    if (widget.book.startPages != null) _startPageCtrl.text = widget.book.startPages.toString();
    if (widget.book.endPages != null) _endPageCtrl.text = widget.book.endPages.toString();

    _status = (widget.initialStatus ?? widget.book.status)!;

    _pagesCtrl.addListener(() => setState(() {}));
    _minutesToReadCtrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _pagesCtrl.dispose();
    _startPageCtrl.dispose();
    _endPageCtrl.dispose();
    _minutesToReadCtrl.dispose();
    super.dispose();
  }

  String _typeLabel(ProgressType t) => switch (t) {
    ProgressType.pages => "Pages",
    ProgressType.percentage => "Percentage",
    ProgressType.time => "Time",
  };

  String _statusLabel(ReadingStatus s) => switch (s) {
    ReadingStatus.toread => "To read",
    ReadingStatus.reading => "Reading",
    ReadingStatus.read => "Read",
    ReadingStatus.notfinished => "Not finished",
  };

  IconData _statusIcon(ReadingStatus s) => switch (s) {
    ReadingStatus.toread => Icons.format_list_bulleted,
    ReadingStatus.reading => Icons.all_inclusive,
    ReadingStatus.read => Icons.check,
    ReadingStatus.notfinished => Icons.not_interested,
  };

  Future<void> _saveAndClose() async {
    if (!_saveEnabled) return;

    final model = LibraryModel();

    final int? pageCountOverride = int.tryParse(_pagesCtrl.text.trim());
    final int? startPages = int.tryParse(_startPageCtrl.text.trim());
    final int? endPages = int.tryParse(_endPageCtrl.text.trim());
    final int? minutesToRead = int.tryParse(_minutesToReadCtrl.text.trim());

    // Compute the "new totals" that should be used for progress auto-fill
    final int? newTotalPages =
    (_type == ProgressType.pages || _type == ProgressType.percentage) ? pageCountOverride : null;
    final int? newTotalMinutes = (_type == ProgressType.time) ? minutesToRead : null;

    // 1) Save configuration fields + status
    model.updateBook(
      widget.book,
      status: _status,
      pageCount: newTotalPages,
      startPages: _type == ProgressType.pages ? startPages : null,
      endPages: _type == ProgressType.pages ? endPages : null,
      timeToReadMinutes: newTotalMinutes,
    );

    // 2) Auto-fill progress for TO READ
    if (_status == ReadingStatus.toread) {
      model.updateBook(
        widget.book,
        pagesRead: _type == ProgressType.pages ? 0 : null,
        percentageRead: (_type == ProgressType.pages || _type == ProgressType.percentage) ? 0.0 : null,
        timeRead: _type == ProgressType.time ? 0 : null,
      );
    }

    // 3) Auto-fill progress for READ (completed) — FIXED to use the new totals
    if (_status == ReadingStatus.read) {
      model.updateBook(
        widget.book,
        pagesRead: _type == ProgressType.pages ? (newTotalPages ?? 0) : null,
        percentageRead: (_type == ProgressType.pages || _type == ProgressType.percentage) ? 100.0 : null,
        timeRead: _type == ProgressType.time ? (newTotalMinutes ?? 0) : null,
      );
    }

    // 4) If READING, open progress dialog before closing
    if (_status == ReadingStatus.reading) {
      await showDialog<bool>(
        context: context,
        useRootNavigator: true,
        builder: (_) => ReadingProgressDialog(
          book: widget.book,
          type: _type,
          initialPages: _type == ProgressType.pages ? (widget.book.pagesRead ?? 0) : null,
          initialPercentage: _type == ProgressType.percentage ? (widget.book.percentageRead ?? 0) : null,
          initialMinutesRead: _type == ProgressType.time ? (widget.book.timeRead ?? 0) : null,
        ),
      );
    }

    if (!mounted) return;
    Navigator.of(context).pop(true); // tell caller: saved/changed
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Container(
          color: const Color(0xFF181818),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560, minWidth: 320, maxHeight: 720),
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
                            "Add reading status",
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: _saveEnabled ? _saveAndClose : null,
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.white,
                          backgroundColor: Colors.white.withValues(alpha: 0.08),
                          shape: const StadiumBorder(),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        ),
                        child: const Text("Save", style: TextStyle(fontWeight: FontWeight.w700)),
                      ),
                      const SizedBox(width: 6),
                    ],
                  ),
                ),

                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _SectionCard(
                          title: "Type",
                          icon: Icons.flag_outlined,
                          child: _PillDropdown<ProgressType>(
                            value: _type,
                            items: ProgressType.values,
                            labelFor: _typeLabel,
                            iconFor: (t) => switch (t) {
                              ProgressType.pages => Icons.menu_book_outlined,
                              ProgressType.percentage => Icons.percent,
                              ProgressType.time => Icons.schedule,
                            },
                            onChanged: (v) => setState(() => _type = v),
                          ),
                        ),
                        const SizedBox(height: 14),

                        if (_type == ProgressType.pages || _type == ProgressType.percentage) ...[
                          _InputCard(
                            title: "Total pages",
                            icon: Icons.menu_book_outlined,
                            controller: _pagesCtrl,
                            keyboardType: TextInputType.number,
                            hintText: "Insert total pages",
                          ),
                          const SizedBox(height: 14),
                        ],

                        if (_type == ProgressType.time) ...[
                          _InputCard(
                            title: "Minutes to read",
                            icon: Icons.schedule,
                            controller: _minutesToReadCtrl,
                            keyboardType: TextInputType.number,
                            hintText: "e.g. 60",
                          ),
                          const SizedBox(height: 14),
                        ],

                        _SectionCard(
                          title: "Reading status",
                          icon: _statusIcon(_status),
                          child: _PillDropdown<ReadingStatus>(
                            value: _status,
                            items: ReadingStatus.values,
                            labelFor: _statusLabel,
                            iconFor: _statusIcon,
                            onChanged: (v) => setState(() => _status = v),
                          ),
                        ),

                        const SizedBox(height: 14),

                        if (_type == ProgressType.pages) ...[
                          _InputCard(
                            title: "Start page (optional)",
                            icon: Icons.menu_book_outlined,
                            controller: _startPageCtrl,
                            keyboardType: TextInputType.number,
                            hintText: "Insert start page",
                            optional: true,
                          ),
                          const SizedBox(height: 14),
                          _InputCard(
                            title: "End page (optional)",
                            icon: Icons.menu_book_outlined,
                            controller: _endPageCtrl,
                            keyboardType: TextInputType.number,
                            hintText: "Insert end page",
                            optional: true,
                          ),
                        ],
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

// --- Reusable components (unchanged from your file) ---

class _SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;

  const _SectionCard({required this.title, required this.icon, required this.child});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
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
            ],
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

class _InputCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final TextEditingController controller;
  final TextInputType keyboardType;
  final String hintText;
  final bool optional;

  const _InputCard({
    required this.title,
    required this.icon,
    required this.controller,
    required this.keyboardType,
    required this.hintText,
    this.optional = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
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
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: controller,
            keyboardType: keyboardType,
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
                borderSide: BorderSide(color: PagePalColors.accent.withValues(alpha: 0.6), width: 1.2),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PillDropdown<T> extends StatelessWidget {
  final T value;
  final List<T> items;
  final String Function(T) labelFor;
  final IconData Function(T)? iconFor;
  final ValueChanged<T> onChanged;

  const _PillDropdown({
    required this.value,
    required this.items,
    required this.labelFor,
    required this.onChanged,
    this.iconFor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        height: 40,
        decoration: BoxDecoration(
          color: PagePalColors.accent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<T>(
            value: value,
            isDense: true,
            menuMaxHeight: 220,
            dropdownColor: const Color(0xFF2A2A2A).withValues(alpha: 55),
            borderRadius: BorderRadius.circular(24),
            icon: const Icon(Icons.expand_more, color: Colors.white),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
            selectedItemBuilder: (context) {
              return items.map((it) => Align(alignment: Alignment.centerLeft, child: Text(labelFor(it)))).toList();
            },
            items: [
              for (final it in items)
                DropdownMenuItem<T>(
                  value: it,
                  child: Row(
                    children: [
                      if (iconFor != null) ...[
                        Icon(iconFor!(it), size: 18, color: Colors.white),
                        const SizedBox(width: 10),
                      ],
                      Text(labelFor(it)),
                    ],
                  ),
                ),
            ],
            onChanged: (v) {
              if (v != null) onChanged(v);
            },
          ),
        ),
      ),
    );
  }
}
