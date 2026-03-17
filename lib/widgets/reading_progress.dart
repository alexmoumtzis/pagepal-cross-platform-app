import 'package:flutter/material.dart';
import 'package:pagepal/widgets/reading_status_dialog.dart'; // ProgressType + ReadingStatus
import '../book.dart';
import '../model/library_model.dart';
import '../theme/pagepal_colors.dart';

class ReadingProgressDialog extends StatefulWidget {
  final Book book;
  final ProgressType type;

  final int? initialPages;
  final double? initialPercentage;
  final int? initialMinutesRead;

  const ReadingProgressDialog({
    super.key,
    required this.book,
    required this.type,
    this.initialPages,
    this.initialPercentage,
    this.initialMinutesRead,
  });

  @override
  State<ReadingProgressDialog> createState() => _ReadingProgressDialogState();
}

class _ReadingProgressDialogState extends State<ReadingProgressDialog> {
  late int _pages;
  late double _pct; // 0..100
  late int _minutesRead;

  DateTime? _selectedDate;

  // Not finished → show "Resume reading" first, then show normal progress UI
  late bool _showProgressUI;

  DateTime _today() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  int get _totalPages => widget.book.pageCount ?? 0;
  int get _totalMinutes => widget.book.timeToReadMinutes ?? 0;

  // Save enabled rule:
  // - pages / percentage require a non-zero pageCount
  // - time requires a non-zero minutesToRead
  bool get _saveEnabled {
    switch (widget.type) {
      case ProgressType.pages:
      case ProgressType.percentage:
        return _totalPages > 0;
      case ProgressType.time:
        return _totalMinutes > 0;
    }
  }

  // ------------------- PAGES: VISUAL DOMAIN (whole book) -------------------
  int get _sliderPagesMin => 0;
  int get _sliderPagesMax => _totalPages > 0 ? _totalPages : 999999;
  int get _sliderPagesSpan =>
      (_sliderPagesMax - _sliderPagesMin).clamp(0, 999999);

  // ------------------- PERCENT: VISUAL DOMAIN (0..100) -------------------
  double get _sliderPctMin => 0.0;
  double get _sliderPctMax => 100.0;
  double get _sliderPctSpan => (_sliderPctMax - _sliderPctMin); // = 100

  // ------------------- TIME: VISUAL DOMAIN (0..totalMinutes) -------------------
  int get _sliderTimeMin => 0;
  int get _sliderTimeMax => _totalMinutes > 0 ? _totalMinutes : 999999;
  int get _sliderTimeSpan =>
      (_sliderTimeMax - _sliderTimeMin).clamp(0, 999999);

  // ------------------- PAGE RANGE (start/end) -------------------
  int get _minPageFromRange {
    final sp = widget.book.startPages;
    if (sp == null) return 0;
    if (_totalPages > 0) return sp.clamp(0, _totalPages);
    return sp.clamp(0, 999999);
  }

  int get _maxPageFromRange {
    final ep = widget.book.endPages;
    if (ep != null) {
      final upper = _totalPages > 0 ? _totalPages : 999999;
      return ep.clamp(_minPageFromRange, upper);
    }
    return _totalPages > 0 ? _totalPages : 999999;
  }

  // ------------------- MIN/MAX allowed for PAGES -------------------
  int get _minAllowedPages {
    final alreadyPages = widget.book.pagesRead ?? 0;
    final base = _minPageFromRange;
    return alreadyPages > base ? alreadyPages : base;
  }

  int get _maxAllowedPages {
    final upper = _maxPageFromRange;
    return upper < _minAllowedPages ? _minAllowedPages : upper;
  }

  // ------------------- MIN/MAX allowed for PERCENTAGE -------------------
  double get _minAllowedPct {
    double fromStart = 0.0;
    if (_totalPages > 0) {
      fromStart = (_minPageFromRange / _totalPages) * 100.0;
    }

    final alreadyPct =
    (widget.book.percentageRead ?? 0.0).clamp(0.0, 100.0);

    double fromPagesRead = 0.0;
    if (_totalPages > 0) {
      final alreadyPages = (widget.book.pagesRead ?? 0).clamp(0, _totalPages);
      fromPagesRead = (alreadyPages / _totalPages) * 100.0;
    }

    return [fromStart, alreadyPct, fromPagesRead]
        .reduce((a, b) => a > b ? a : b)
        .clamp(0.0, 100.0);
  }

  double get _maxAllowedPct {
    double fromEnd = 100.0;
    if (_totalPages > 0) {
      fromEnd = (_maxPageFromRange / _totalPages) * 100.0;
    }
    final max = fromEnd.clamp(0.0, 100.0);
    return max < _minAllowedPct ? _minAllowedPct : max;
  }

  // ------------------- MIN/MAX allowed for TIME -------------------
  int get _minAllowedTime {
    final alreadyTime = widget.book.timeRead ?? 0;

    int fromStart = 0;
    int fromPagesRead = 0;

    if (_totalMinutes > 0 && _totalPages > 0) {
      fromStart = (_totalMinutes * (_minPageFromRange / _totalPages)).round();
      final alreadyPages = (widget.book.pagesRead ?? 0).clamp(0, _totalPages);
      fromPagesRead = (_totalMinutes * (alreadyPages / _totalPages)).round();
    }

    final min =
    [alreadyTime, fromStart, fromPagesRead].reduce((a, b) => a > b ? a : b);
    return min.clamp(0, _sliderTimeMax);
  }

  int get _maxAllowedTime {
    int fromEnd = _sliderTimeMax;

    if (_totalMinutes > 0 && _totalPages > 0) {
      fromEnd = (_totalMinutes * (_maxPageFromRange / _totalPages)).round();
    }

    final max = fromEnd.clamp(0, _sliderTimeMax);
    return max < _minAllowedTime ? _minAllowedTime : max;
  }

  // pages -> percentage based on (pagesReadFromStart) / (end-start)
  double? _pctFromPagesWithinRange(int pagesRead) {
    final start = _minPageFromRange;
    final end = _maxPageFromRange;
    final span = (end - start);

    if (span <= 0) return null;

    final fromStart = (pagesRead - start).clamp(0, span);
    return ((fromStart / span) * 100.0).clamp(0.0, 100.0);
  }

  // derive progress signals (used for auto status transitions)
  bool _hasAnyProgress() {
    switch (widget.type) {
      case ProgressType.pages:
        return _pages > 0;
      case ProgressType.percentage:
        return _pct > 0;
      case ProgressType.time:
        return _minutesRead > 0;
    }
  }

  bool _isCompleted() {
    switch (widget.type) {
      case ProgressType.pages:
        return _totalPages > 0 && _pages >= _totalPages;
      case ProgressType.percentage:
        return _pct >= 100.0;
      case ProgressType.time:
        return _totalMinutes > 0 && _minutesRead >= _totalMinutes;
    }
  }

  @override
  void initState() {
    super.initState();

    _selectedDate = _today();

    _showProgressUI = widget.book.status != ReadingStatus.notfinished;

    final initialPages = widget.initialPages ?? _minAllowedPages;
    _pages = initialPages.clamp(_minAllowedPages, _maxAllowedPages);

    final initialPct = widget.initialPercentage ?? _minAllowedPct;
    _pct = initialPct.clamp(_minAllowedPct, _maxAllowedPct);

    final initialMin = widget.initialMinutesRead ?? _minAllowedTime;
    _minutesRead = initialMin.clamp(_minAllowedTime, _maxAllowedTime);
  }

  String _formatHhMm(int minutes) {
    final h = minutes ~/ 60;
    final m = minutes % 60;
    if (h <= 0) return '${m}m';
    return '${h}h ${m}m';
  }

  void _inc() {
    setState(() {
      switch (widget.type) {
        case ProgressType.pages:
          _pages = (_pages + 1).clamp(_minAllowedPages, _maxAllowedPages);
          break;
        case ProgressType.percentage:
          _pct = (_pct + 1).clamp(_minAllowedPct, _maxAllowedPct);
          break;
        case ProgressType.time:
          _minutesRead =
              (_minutesRead + 5).clamp(_minAllowedTime, _maxAllowedTime);
          break;
      }
    });
  }

  void _dec() {
    setState(() {
      switch (widget.type) {
        case ProgressType.pages:
          _pages = (_pages - 1).clamp(_minAllowedPages, _maxAllowedPages);
          break;
        case ProgressType.percentage:
          _pct = (_pct - 1).clamp(_minAllowedPct, _maxAllowedPct);
          break;
        case ProgressType.time:
          _minutesRead =
              (_minutesRead - 5).clamp(_minAllowedTime, _maxAllowedTime);
          break;
      }
    });
  }

  Widget _buildDateRow(BuildContext context) {
    final theme = Theme.of(context);
    final loc = MaterialLocalizations.of(context);

    if (_selectedDate == null) {
      return Center(
        child: TextButton.icon(
          onPressed: () => setState(() => _selectedDate = _today()),
          style: TextButton.styleFrom(
            backgroundColor: PagePalColors.accent,
            foregroundColor: Colors.white,
            shape: const StadiumBorder(),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          ),
          icon: const Icon(Icons.calendar_month, size: 18),
          label: const Text("Add date",
              style: TextStyle(fontWeight: FontWeight.w800)),
        ),
      );
    }

    final label = loc.formatMediumDate(_selectedDate!);

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: Colors.white.withValues(alpha: 0.9),
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: 10),
        InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: () => setState(() => _selectedDate = null),
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.close, size: 18, color: Colors.white70),
          ),
        ),
      ],
    );
  }

  // resume action for Not finished state
  void _resumeReading() {
    LibraryModel().updateBook(widget.book, status: ReadingStatus.reading);
    setState(() => _showProgressUI = true);
  }

  void _save() {
    if (!_saveEnabled) return;

    final model = LibraryModel();

    double? safePct(num? nume, num? den) {
      if (nume == null || den == null || den <= 0) return null;
      return ((nume / den) * 100.0).clamp(0.0, 100.0);
    }

    switch (widget.type) {
      case ProgressType.pages: {
        final pagesRead = _pages.clamp(_minAllowedPages, _maxAllowedPages);
        final percentageRead = _pctFromPagesWithinRange(pagesRead);

        model.updateBook(
          widget.book,
          pagesRead: pagesRead,
          percentageRead: percentageRead,
          timeRead: null,
        );
        break;
      }

      case ProgressType.percentage: {
        final percentageRead = _pct.clamp(_minAllowedPct, _maxAllowedPct);

        model.updateBook(
          widget.book,
          percentageRead: percentageRead,
          pagesRead: null,
          timeRead: null,
        );
        break;
      }

      case ProgressType.time: {
        final timeRead = _minutesRead.clamp(_minAllowedTime, _maxAllowedTime);
        final percentageRead = safePct(timeRead, widget.book.timeToReadMinutes);

        model.updateBook(
          widget.book,
          timeRead: timeRead,
          percentageRead: percentageRead,
          pagesRead: null,
        );
        break;
      }
    }

    final current = widget.book.status;

    ReadingStatus? newStatus;
    if (_isCompleted()) {
      newStatus = ReadingStatus.read;
    } else if (_hasAnyProgress() && current == ReadingStatus.toread) {
      newStatus = ReadingStatus.reading;
    }

    if (newStatus != null) {
      model.updateBook(widget.book, status: newStatus);
    }

    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // if Not finished, show resume UI first
    if (widget.book.status == ReadingStatus.notfinished && !_showProgressUI) {
      return Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Container(
            color: const Color(0xFF181818),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: 560,
                minWidth: 320,
                maxHeight: 420,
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
                              "Reading progress",
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(false),
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.white.withValues(alpha: 0.35),
                            backgroundColor: Colors.white.withValues(alpha: 0.08),
                            shape: const StadiumBorder(),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 10),
                          ),
                          child: const Text(
                            "Save",
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        const SizedBox(width: 6),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
                      child: Column(
                        children: [
                          const Spacer(),
                          // centered (button stays identical)
                          Align(
                            alignment: Alignment.center,
                            child: SizedBox(
                              width: double.infinity,
                              height: 52,
                              child: ElevatedButton.icon(
                                onPressed: _resumeReading,
                                icon: const Icon(Icons.remove_red_eye_outlined),
                                label: const Text("Resume reading"),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF0B3E47)
                                      .withValues(alpha: 0.85),
                                  foregroundColor: PagePalColors.accent,
                                  shape: const StadiumBorder(),
                                  textStyle: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 16,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const Spacer(),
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

    String mainText;
    String subText;

    if (widget.type == ProgressType.pages) {
      mainText = '$_pages';
      subText = (_totalPages > 0) ? 'of $_totalPages pages' : 'pages';
    } else if (widget.type == ProgressType.percentage) {
      mainText = _pct.toStringAsFixed(0);
      subText = 'of 100%';
    } else {
      final remaining = (_totalMinutes > 0)
          ? (_totalMinutes - _minutesRead).clamp(0, _totalMinutes)
          : 0;
      mainText = _formatHhMm(remaining);
      subText = 'left';
    }

    double slider01() {
      if (widget.type == ProgressType.pages) {
        if (_sliderPagesSpan <= 0) return 0.0;
        return ((_pages - _sliderPagesMin) / _sliderPagesSpan).clamp(0.0, 1.0);
      }
      if (widget.type == ProgressType.percentage) {
        return ((_pct - _sliderPctMin) / _sliderPctSpan).clamp(0.0, 1.0);
      }
      if (_sliderTimeSpan <= 0) return 0.0;
      return ((_minutesRead - _sliderTimeMin) / _sliderTimeSpan)
          .clamp(0.0, 1.0);
    }

    void setFromSlider(double v) {
      setState(() {
        if (widget.type == ProgressType.pages) {
          final raw = (_sliderPagesMin + (v * _sliderPagesSpan).round());
          _pages = raw.clamp(_minAllowedPages, _maxAllowedPages);
        } else if (widget.type == ProgressType.percentage) {
          final raw = (_sliderPctMin + (v * _sliderPctSpan));
          _pct = raw.clamp(_minAllowedPct, _maxAllowedPct);
        } else {
          final raw = (_sliderTimeMin + (v * _sliderTimeSpan).round());
          _minutesRead = raw.clamp(_minAllowedTime, _maxAllowedTime);
        }
      });
    }

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Container(
          color: const Color(0xFF181818),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: 560,
              minWidth: 320,
              maxHeight: 420,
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
                            "Reading progress",
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: _saveEnabled ? _save : null,
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.white,
                          backgroundColor: Colors.white.withValues(alpha: 0.08),
                          shape: const StadiumBorder(),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 10),
                        ),
                        child: const Text("Save",
                            style: TextStyle(fontWeight: FontWeight.w700)),
                      ),
                      const SizedBox(width: 6),
                    ],
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
                    child: Column(
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.06),
                            borderRadius: BorderRadius.circular(22),
                          ),
                          padding: const EdgeInsets.fromLTRB(14, 16, 14, 18),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  _CircleIconButton(
                                      icon: Icons.remove, onTap: _dec),
                                  Expanded(
                                    child: Column(
                                      children: [
                                        Text(
                                          mainText,
                                          style: theme.textTheme.displaySmall
                                              ?.copyWith(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w800,
                                            height: 1.0,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          subText,
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                            color: Colors.white
                                                .withValues(alpha: 0.55),
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  _CircleIconButton(
                                      icon: Icons.add, onTap: _inc),
                                ],
                              ),
                              const SizedBox(height: 14),
                              Row(
                                children: [
                                  Expanded(
                                    child: Slider(
                                      value: slider01(),
                                      onChanged: setFromSlider,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              _buildDateRow(context),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          height: 44,
                          child: ElevatedButton.icon(
                            onPressed: () {
                              LibraryModel().updateBook(
                                widget.book,
                                status: ReadingStatus.notfinished,
                              );
                              Navigator.of(context).pop(true);
                            },
                            icon: const Icon(Icons.not_interested),
                            label: const Text("Mark as abandoned"),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF0B3E47)
                                  .withValues(alpha: 0.85),
                              foregroundColor: PagePalColors.accent,
                              shape: const StadiumBorder(),
                              textStyle:
                              const TextStyle(fontWeight: FontWeight.w900),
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

class _CircleIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _CircleIconButton({
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        decoration: const BoxDecoration(
          color: PagePalColors.accent,
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: Colors.white),
      ),
    );
  }
}
