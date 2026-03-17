import 'dart:async';
import 'package:flutter/foundation.dart';
import 'online_books_dependency.dart';
import 'online_search_state.dart';

class OnlineSearchNotifier extends ValueNotifier<OnlineSearchState> {
  final OnlineBooksDependency dependency;

  OnlineSearchNotifier({required this.dependency})
      : super(const OnlineSearchNotStarted());

  Timer? _debounce;
  int _requestId = 0; // used to ignore stale responses

  void onQueryChanged(String raw) {
    final q = raw.trim();

    _debounce?.cancel();

    // If query is empty: reset to NotStarted
    if (q.isEmpty) {
      value = const OnlineSearchNotStarted();
      return;
    }

    // debounce typing
    _debounce = Timer(const Duration(milliseconds: 250), () {
      search(q);
    });
  }

  Future<void> search(String query) async {
    final int myId = ++_requestId; // newest request id

    value = OnlineSearchLoading(query: query);

    try {
      final results = await dependency.searchBooks(query);

      // If another request started after this one, ignore this response
      if (myId != _requestId) return;

      if (results.isEmpty) {
        value = OnlineSearchEmpty(query: query);
      } else {
        value = OnlineSearchLoaded(query: query, results: results);
      }
    } catch (e) {
      if (myId != _requestId) return;
      value = OnlineSearchError(query: query, message: e.toString());
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }
}
