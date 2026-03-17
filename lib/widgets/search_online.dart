import 'package:flutter/material.dart';
import '../theme/pagepal_colors.dart';
import '../web_api/open_library_api.dart';
import '../web_api/google_books_api.dart';
import 'online_book_details.dart';

import '../web_api/online_search_notifier.dart';
import '../web_api/online_search_state.dart';
import '../web_api/open_library_dependency.dart';

class SearchOnlineDialog extends StatefulWidget {
  const SearchOnlineDialog({super.key});

  @override
  State<SearchOnlineDialog> createState() => _SearchOnlineDialogState();
}

class _SearchOnlineDialogState extends State<SearchOnlineDialog> {
  final _searchCtrl = TextEditingController();
  late final OnlineSearchNotifier _notifier;

  final _googleApi = GoogleBooksApi();

  static const double _coverWidth = 50;
  static const double _coverHeight = 80;

  //static const _cyan = Color(0xFF40C8EB);

  // Prevent calling Open Library on very short queries (often triggers 422)
  static const int _minQueryLength = 2;

  @override
  void initState() {
    super.initState();
    _notifier = OnlineSearchNotifier(
      dependency: OpenLibraryDependency(OpenLibraryApi()),
    );
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _notifier.dispose();
    super.dispose();
  }

  // ---------------------------
  // Friendly error mapping
  // ---------------------------
  _UiError _mapError(String rawMessage) {
    // Keep this robust even if message formats change
    final msg = rawMessage.toLowerCase();

    if (msg.contains('422')) {
      return const _UiError(
        title: 'Search needs more',
        message: 'Try typing a longer title or add an author name.',
        canRetry: false,
      );
    }
    if (msg.contains('socketexception') ||
        msg.contains('failed host lookup') ||
        msg.contains('network') ||
        msg.contains('connection')) {
      return const _UiError(
        title: 'No internet connection',
        message: 'Check your connection and try again.',
      );
    }
    if (msg.contains('429') || msg.contains('rate')) {
      return const _UiError(
        title: 'Too many requests',
        message: 'We are being rate-limited. Please try again in a minute.',
      );
    }

    return const _UiError(
      title: 'Something went wrong',
      message: 'We could not fetch results right now. Please try again.',
    );
  }

  void _retrySearch() {
    final q = _searchCtrl.text.trim();
    if (q.length < _minQueryLength) return;
    _notifier.onQueryChanged(q);
  }

  void _clearSearch() {
    _searchCtrl.clear();
    _notifier.onQueryChanged('');
    FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final media = MediaQuery.of(context);

    // Dialog should NEVER be larger than the available viewport.
    final maxW = 520.0;
    final minW = 320.0;

    // Keep a little margin from edges, then clamp.
    final availableW = media.size.width - 32 * 2;
    final dialogW = availableW.clamp(minW, maxW);

    // Height must respect screen + safe areas + keyboard.
    final availableH = media.size.height -
        media.padding.top -
        media.padding.bottom -
        32 * 2 -
        media.viewInsets.bottom;

    final minH = 360.0;
    final maxH = 650.0;
    final dialogH = availableH.clamp(minH, maxH);

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 32, vertical: 32),
      child: SafeArea(
        child: AnimatedPadding(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOut,
          padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: dialogW,
                minWidth: dialogW,
                maxHeight: dialogH,
                minHeight: dialogH,
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: Container(
                  color: const Color(0xFF181818),
                  child: Column(
                    children: [
                      // ---------- HEADER ----------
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
                                  "Search",
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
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

                      // ---------- SEARCH FIELD ----------
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: TextField(
                          controller: _searchCtrl,
                          style: theme.textTheme.bodyMedium,
                          maxLines: 1,
                          textInputAction: TextInputAction.search,
                          decoration: InputDecoration(
                            hintText: "Search books by title, author or ISBN",
                            hintStyle: theme.textTheme.bodyMedium?.copyWith(
                              color: Colors.white.withValues(alpha: 0.6),
                            ),
                            prefixIcon: Icon(
                              Icons.search,
                              color: Colors.white.withValues(alpha: 0.7),
                            ),
                            filled: true,
                            fillColor: Colors.white.withValues(alpha: 0.10),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 14,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide.none,
                            ),
                          ),
                          onChanged: (q) {
                            final trimmed = q.trim();


                            if (trimmed.isEmpty) {
                              _notifier.onQueryChanged('');
                              return;
                            }
                            if (trimmed.length < _minQueryLength) {
                              // Keep "not started" empty state while user types
                              _notifier.onQueryChanged('');
                              return;
                            }

                            _notifier.onQueryChanged(trimmed);
                          },
                        ),
                      ),

                      const SizedBox(height: 16),

                      // ---------- BODY / RESULTS ----------
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                          child: ValueListenableBuilder<OnlineSearchState>(
                            valueListenable: _notifier,
                            builder: (context, state, _) {
                              if (state is OnlineSearchNotStarted) {
                                return _buildEmptyState(theme);
                              }

                              if (state is OnlineSearchLoading) {
                                return const Center(
                                  child: SizedBox(
                                    width: 26,
                                    height: 26,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  ),
                                );
                              }

                              if (state is OnlineSearchError) {
                                final uiErr = _mapError(state.message);
                                return _buildErrorState(theme, uiErr);
                              }

                              if (state is OnlineSearchEmpty) {
                                return Center(
                                  child: Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: Text(
                                      'No results for "${state.query}"',
                                      style: theme.textTheme.bodyMedium?.copyWith(
                                        color: Colors.white70,
                                      ),
                                      textAlign: TextAlign.center,
                                      maxLines: 3,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                );
                              }

                              if (state is OnlineSearchLoaded) {
                                return _buildResultsList(theme, state.results);
                              }

                              return const SizedBox();
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(ThemeData theme) {
    return Center(
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircleAvatar(
              radius: 72,
              backgroundColor: Colors.white.withValues(alpha: 0.08),
              child: Icon(Icons.search, size: 64, color: PagePalColors.accent),
            ),
            const SizedBox(height: 24),
            Text(
              "Search books by title,\nauthor or ISBN",
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: Colors.white.withValues(alpha: 0.9),
                fontSize: 16,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(ThemeData theme, _UiError uiError) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.search_off, size: 42, color: Colors.white70),
            const SizedBox(height: 12),
            Text(
              uiError.title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              uiError.message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: Colors.white70,
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              alignment: WrapAlignment.center,
              children: [
                if (uiError.canRetry)
                  ElevatedButton.icon(
                    onPressed: _retrySearch,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Retry'),
                  ),
                OutlinedButton.icon(
                  onPressed: _clearSearch,
                  icon: const Icon(Icons.clear),
                  label: const Text('Clear'),
                ),
              ],
            )
          ],
        ),
      ),
    );
  }

  Widget _buildResultsList(ThemeData theme, List<OpenLibraryBook> results) {
    return ListView.builder(
      itemCount: results.length,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      itemBuilder: (context, index) {
        final book = results[index];

        final title = book.title;
        final author = book.author;
        final coverUrl = book.coverUrl;

        final subtitle =
        (author != null && author.isNotEmpty) ? author : 'Unknown author';

        return Padding(
          padding: const EdgeInsets.only(bottom: 10.0),
          child: Material(
            color: Colors.white.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(16),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => _openDetails(book),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    _buildCoverThumb(coverUrl),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title.isNotEmpty ? title : "Untitled",
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: Colors.white.withValues(alpha: 0.7),
                              fontSize: 12,
                            ),
                          ),
                        ],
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

  Widget _buildCoverThumb(String? coverUrl) {
    Widget frame({required Widget child}) {
      return Container(
        width: _coverWidth,
        height: _coverHeight,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(6),
        ),
        alignment: Alignment.center,
        child: child,
      );
    }

    Widget icon() => const Icon(
      Icons.book_outlined,
      color: Colors.white70,
      size: 24,
    );

    Widget spinner() => const SizedBox(
      width: 18,
      height: 18,
      child: CircularProgressIndicator(strokeWidth: 2),
    );

    // No URL -> icon only
    if (coverUrl == null || coverUrl.isEmpty) {
      return frame(child: icon());
    }

    return StatefulBuilder(
      builder: (context, setState) {
        bool isLoaded = false;
        bool hasFailed = false;

        return ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: SizedBox(
            width: _coverWidth,
            height: _coverHeight,
            child: Stack(
              fit: StackFit.expand,
              children: [
                // ---------- BACKGROUND STATE ----------
                frame(
                  child: hasFailed
                      ? icon()
                      : isLoaded
                      ? const SizedBox.shrink()
                      : spinner(),
                ),

                // ---------- IMAGE LAYER ----------
                if (!hasFailed)
                  Image.network(
                    coverUrl,
                    fit: BoxFit.cover,
                    frameBuilder: (context, child, frame, wasSync) {
                      if (wasSync || frame != null) {
                        if (!isLoaded) {
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            setState(() => isLoaded = true);
                          });
                        }
                        return AnimatedOpacity(
                          opacity: 1,
                          duration: const Duration(milliseconds: 180),
                          curve: Curves.easeOut,
                          child: child,
                        );
                      }

                      // still loading -> background spinner visible
                      return const SizedBox.shrink();
                    },
                    errorBuilder: (_, __, ___) {
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        setState(() => hasFailed = true);
                      });
                      return const SizedBox.shrink();
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }



  Future<void> _openDetails(OpenLibraryBook olBook) async {
    GoogleBook? googleBook;
    try {
      googleBook = await _googleApi.findBestMatch(
        title: olBook.title,
        author: olBook.author,
      );
    } catch (e) {
      debugPrint('GoogleBooks match error: $e');
    }

    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => OnlineBookDetailsDialog(
        olBook: olBook,
        googleBook: googleBook,
      ),
    );
  }
}

class _UiError {
  final String title;
  final String message;
  final bool canRetry;
  const _UiError({
    required this.title,
    required this.message,
    this.canRetry = true,
  });
}
