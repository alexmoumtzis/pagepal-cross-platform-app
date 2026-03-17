import 'open_library_api.dart';

abstract class OnlineSearchState {
  const OnlineSearchState();
}

class OnlineSearchNotStarted extends OnlineSearchState {
  const OnlineSearchNotStarted();
}

class OnlineSearchLoading extends OnlineSearchState {
  final String query;
  const OnlineSearchLoading({required this.query});
}

class OnlineSearchLoaded extends OnlineSearchState {
  final String query;
  final List<OpenLibraryBook> results;
  const OnlineSearchLoaded({required this.query, required this.results});
}

class OnlineSearchEmpty extends OnlineSearchState {
  final String query;
  const OnlineSearchEmpty({required this.query});
}

class OnlineSearchError extends OnlineSearchState {
  final String query;
  final String message;
  const OnlineSearchError({required this.query, required this.message});
}
