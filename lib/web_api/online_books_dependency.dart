import 'package:pagepal/web_api/open_library_api.dart';

abstract class OnlineBooksDependency {
  Future<List<OpenLibraryBook>> searchBooks(String query);
}
