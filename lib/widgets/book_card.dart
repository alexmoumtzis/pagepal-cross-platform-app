import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../book.dart';
import '../model/library_model.dart';
import '../theme/pagepal_colors.dart';
import 'book_details_dialog.dart';

class BadgeSpec {
  final IconData? icon;
  final String? svgPath;
  final Color color;

  const BadgeSpec({
    this.icon,
    this.svgPath,
    required this.color,
  }) : assert(icon != null || svgPath != null);
}

class BookCard extends StatelessWidget {
  final Book book;
  final bool compact;
  final List<BadgeSpec> badges;

  const BookCard({
    super.key,
    required this.book,
    this.compact = false,
    this.badges = const [],
  });

  bool get _hasReadingStatus => book.status != null;
  bool get _isReading => book.status == ReadingStatus.reading;

  IconData _readingStatusIcon(ReadingStatus s) => switch (s) {
    ReadingStatus.toread => Icons.format_list_bulleted,
    ReadingStatus.reading => Icons.all_inclusive,
    ReadingStatus.read => Icons.check,
    ReadingStatus.notfinished => Icons.not_interested,
  };

  Color _readingStatusColor(ReadingStatus s) => switch (s) {
    ReadingStatus.read => const Color(0xFF33C267),
    ReadingStatus.notfinished => const Color(0xFFB35CFF),
    ReadingStatus.toread => const Color(0xFF0069F3),
    ReadingStatus.reading => PagePalColors.accent,
  };

  double _progress01() {
    final pct = (book.percentageRead ?? 0.0).clamp(0.0, 100.0);
    if (pct > 0) return (pct / 100.0).clamp(0.0, 1.0);

    final totalPages = book.pageCount ?? 0;
    final pagesRead = book.pagesRead ?? 0;
    if (totalPages > 0 && pagesRead > 0) {
      return (pagesRead / totalPages).clamp(0.0, 1.0);
    }

    final totalMin = book.timeToReadMinutes ?? 0;
    final readMin = book.timeRead ?? 0;
    if (totalMin > 0 && readMin > 0) {
      return (readMin / totalMin).clamp(0.0, 1.0);
    }

    return 0.0;
  }

  int _progressPercent() => (_progress01() * 100).round().clamp(0, 100);

  bool _isHttpUrl(String s) {
    final t = s.trim().toLowerCase();
    return t.startsWith('http://') || t.startsWith('https://');
  }

  double _clamp(double v, double min, double max) =>
      v < min ? min : (v > max ? max : v);

  Widget _buildCoverThumb({
    required String? coverUrl,
    required double width,
    required double height,
    required double radius,
  }) {
    Widget placeholder() => Container(
      width: width,
      height: height,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Icon(
        Icons.book_outlined,
        color: Colors.white70,
        size: (height * 0.30).clamp(16.0, 26.0),
      ),
    );

    final raw = (coverUrl ?? '').trim();
    if (raw.isEmpty) return placeholder();

    if (_isHttpUrl(raw)) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Image.network(
          raw,
          width: width,
          height: height,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => placeholder(),
        ),
      );
    }

    if (kIsWeb) return placeholder();

    final f = File(raw);
    if (!f.existsSync()) return placeholder();

    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Image.file(
        f,
        width: width,
        height: height,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => placeholder(),
      ),
    );
  }

  Widget? _readingStatusBadge({
    required Color color,
    required double iconSize,
    required EdgeInsets padding,
  }) {
    final s = book.status;
    if (s == null) return null;

    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.45), width: 1),
      ),
      child: Icon(_readingStatusIcon(s), size: iconSize, color: color),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Material(
      color: const Color(0xFF1F1F1F),
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.hardEdge,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          showDialog<void>(
            context: context,
            barrierDismissible: true,
            builder: (_) => BookDetailsDialog(book: book),
          );
        },
        child: LayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.maxWidth;
            final h = constraints.maxHeight;

            // ---------- SCALE WITH CARD ----------
            final pad = _clamp(h * 0.10, 8, 12);
            final gap = _clamp(w * 0.03, 8, 12);

            final titleSize = _clamp(h * 0.17, 12, 16);
            final authorSize = _clamp(h * 0.13, 10, 13);

            final badgeIcon = _clamp(h * 0.14, 12, 16);
            final badgePadV = _clamp(h * 0.045, 3, 6);
            final badgePadH = _clamp(w * 0.025, 8, 10);

            // Heights that are sensitive to pixel rounding
            double progressSlotH = _clamp(h * 0.20, 18, 28);
            double titleAuthorGap = _clamp(h * 0.04, 4.0, 10.0);
            double afterAuthorGap = _clamp(h * 0.02, 0.5, 3.0);
            double afterBadgesGap = _clamp(h * 0.02, 2.0, 6.0);

            // Badges row height (keep stable)
            final badgesH = badgeIcon + (badgePadV * 2) + 2;

            // Cover sizing
            final coverH = _clamp(h - pad * 2, 44, compact ? 70 : 90);
            final coverW = _clamp(coverH * 0.62, 34, compact ? 50 : 60);

            final statusColor = book.status != null
                ? _readingStatusColor(book.status!)
                : PagePalColors.accent;

            final statusBadge = _readingStatusBadge(
              color: statusColor,
              iconSize: badgeIcon,
              padding: EdgeInsets.symmetric(
                horizontal: badgePadH,
                vertical: badgePadV,
              ),
            );

            final availableH = (h - 2 * pad).clamp(0.0, 10000.0);
            final fixedH = afterAuthorGap + badgesH + afterBadgesGap + progressSlotH;
            const minTextArea = 36.0;

            if (fixedH + minTextArea > availableH) {
              final squishy =
                  afterAuthorGap + afterBadgesGap + progressSlotH + titleAuthorGap;
              if (squishy > 0) {
                final targetSquishy =
                (availableH - badgesH - minTextArea).clamp(0.0, squishy);
                final scale = (targetSquishy / squishy).clamp(0.0, 1.0);

                afterAuthorGap *= scale;
                afterBadgesGap *= scale;
                progressSlotH *= scale;
                titleAuthorGap *= scale;
              }
            }

            Widget badgesRow() {
              final items = <Widget>[
                for (final b in badges)
                  _StatusBadge(
                    badge: b,
                    iconSize: badgeIcon,
                    padding: EdgeInsets.symmetric(
                      horizontal: badgePadH,
                      vertical: badgePadV,
                    ),
                  ),
                if (statusBadge != null) statusBadge,
              ];

              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (int i = 0; i < items.length; i++) ...[
                      if (i != 0) const SizedBox(width: 8),
                      items[i],
                    ],
                  ],
                ),
              );
            }

            Widget progressSlot() {
              if (!_isReading) return const SizedBox.expand();

              final progress = _progress01();
              final percentText = "${_progressPercent()}%";
              final progressBarH = _clamp(h * 0.055, 4, 6);

              return Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: progressBarH,
                        backgroundColor: Colors.white.withValues(alpha: 0.10),
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          PagePalColors.accent,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: _clamp(w * 0.02, 8, 10)),
                  Text(
                    percentText,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: _clamp(h * 0.12, 10, 12),
                      color: Colors.white.withValues(alpha: 0.65),
                      fontWeight: FontWeight.w800,
                      height: 1.0,
                    ),
                  ),
                ],
              );
            }

            return Padding(
              padding: EdgeInsets.all(pad),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SizedBox(
                    width: coverW,
                    height: coverH,
                    child: _buildCoverThumb(
                      coverUrl: book.coverUrl,
                      width: coverW,
                      height: coverH,
                      radius: 8,
                    ),
                  ),
                  SizedBox(width: gap),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Title: 1 line + ellipsis
                              Flexible(
                                fit: FlexFit.loose,
                                child: Text(
                                  book.title ?? "Untitled",
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontSize: titleSize,
                                    fontWeight: FontWeight.w700,
                                    height: 1.03,
                                  ),
                                ),
                              ),
                              SizedBox(height: titleAuthorGap),
                              Flexible(
                                fit: FlexFit.loose,
                                child: Text(
                                  book.author ?? "",
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    fontSize: authorSize,
                                    color: Colors.white70,
                                    height: 1.02,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: afterAuthorGap),

                        // --- badges + progress area ---
                        SizedBox(
                          // reserve the same total space as before
                          height: badgesH + afterBadgesGap + progressSlotH,
                          child: _isReading
                          // If progress exists -> keep your current design
                              ? Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                height: badgesH,
                                child: (badges.isNotEmpty || _hasReadingStatus)
                                    ? badgesRow()
                                    : const SizedBox.expand(),
                              ),
                              SizedBox(height: afterBadgesGap),
                              SizedBox(
                                height: progressSlotH,
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: progressSlot(),
                                ),
                              ),
                            ],
                          )
                          // If NO progress -> center badges vertically in that available space (height only)
                              : Align(
                            alignment: Alignment.centerLeft,
                            child: SizedBox(
                              height: badgesH,
                              child: (badges.isNotEmpty || _hasReadingStatus)
                                  ? badgesRow()
                                  : const SizedBox.expand(),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final BadgeSpec badge;
  final double iconSize;
  final EdgeInsets padding;

  const _StatusBadge({
    required this.badge,
    required this.iconSize,
    required this.padding,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: badge.color.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: badge.color.withValues(alpha: 0.45), width: 1),
      ),
      child: badge.icon != null
          ? Icon(badge.icon, size: iconSize, color: badge.color)
          : SvgPicture.asset(
        badge.svgPath!,
        width: iconSize,
        height: iconSize,
        colorFilter: ColorFilter.mode(badge.color, BlendMode.srcIn),
      ),
    );
  }
}
