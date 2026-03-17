import 'open_library_api.dart';
import 'online_books_dependency.dart';

class OpenLibraryDependency implements OnlineBooksDependency {
  final OpenLibraryApi _api;
  OpenLibraryDependency(this._api);

  @override
  Future<List<OpenLibraryBook>> searchBooks(String query) {
    return _api.searchBooks(query);
  }
}
