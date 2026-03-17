import 'dart:convert';
import 'dart:io';

import 'package:csv/csv.dart';
import 'package:file_picker/file_picker.dart';
import 'package:file_saver/file_saver.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'package:pagepal/theme/pagepal_colors.dart';
import 'package:pagepal/widgets/add_manual.dart';
import 'package:pagepal/widgets/book_screen.dart';
import 'package:pagepal/widgets/search_online.dart';

import 'widgets/category_tile.dart';
import 'book.dart';
import 'model/library_model.dart';


enum _ImportMode { add, replace }


class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final GlobalKey _addBtnKey = GlobalKey();
  final GlobalKey _importExportBtnKey = GlobalKey();

  bool _isAddMenuOpen = false;
  bool _isImportExportMenuOpen = false;

  final _library = LibraryModel();

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    final width = size.width;
    final height = size.height;

    final tileWidth = (width * 0.35).clamp(120.0, 200.0);
    final tileHeight = (height * 0.18).clamp(100.0, 170.0);

    final gap = (width * 0.04).clamp(10.0, 20.0);

    return Scaffold(
      body: SafeArea(
        child: Container(
          width: double.infinity,
          height: double.infinity,
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                children: [
                  Text(
                    "PagePal",
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const Spacer(),
                  const Spacer(),

                  // ADD (+)
                  IconButton(
                    key: _addBtnKey,
                    onPressed: () => _showMenu(context, "Add", _addBtnKey),
                    iconSize: 26,
                    splashColor: Colors.transparent,
                    highlightColor: Colors.transparent,
                    hoverColor: Colors.transparent,
                    focusColor: Colors.transparent,
                    icon: Icon(
                      Icons.add,
                      color: _isAddMenuOpen
                          ? PagePalColors.accent.withValues(alpha: 0.5)
                          : PagePalColors.accent,
                    ),
                  ),

                  const SizedBox(width: 12),

                  // IMPORT / EXPORT
                  IconButton(
                    key: _importExportBtnKey,
                    onPressed: () =>
                        _showMenu(context, "ImportExport", _importExportBtnKey),
                    iconSize: 26,
                    splashColor: Colors.transparent,
                    highlightColor: Colors.transparent,
                    hoverColor: Colors.transparent,
                    focusColor: Colors.transparent,
                    icon: Icon(
                      Icons.import_export,
                      color: _isImportExportMenuOpen
                          ? PagePalColors.accent.withValues(alpha: 0.5)
                          : PagePalColors.accent,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              Expanded(
                child: Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Expanded(
                            child: Center(
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      _FixedSizeTile(
                                        width: tileWidth,
                                        height: tileHeight,
                                        child: ValueListenableBuilder<List<Book>>(
                                          valueListenable: _library.allBooks,
                                          builder: (context, books, _) {
                                            return CategoryTile(
                                              label: "All",
                                              count: books.length,
                                              color: PagePalColors.shelfAll,
                                              icon: Icons.storage,
                                              onTap: () => _openBooksScreen("All"),
                                            );
                                          },
                                        ),
                                      ),
                                      SizedBox(height: gap),
                                      _FixedSizeTile(
                                        width: tileWidth,
                                        height: tileHeight,
                                        child: ValueListenableBuilder<List<Book>>(
                                          valueListenable: _library.wishlistBooks,
                                          builder: (context, books, _) {
                                            return CategoryTile(
                                              label: "Wishlist",
                                              count: books.length,
                                              color: PagePalColors.shelfWishlist,
                                              icon: Icons.bookmark,
                                              onTap: () =>
                                                  _openBooksScreen("Wishlist"),
                                            );
                                          },
                                        ),
                                      ),
                                    ],
                                  ),

                                  SizedBox(width: gap),

                                  Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      _FixedSizeTile(
                                        width: tileWidth,
                                        height: tileHeight,
                                        child: ValueListenableBuilder<List<Book>>(
                                          valueListenable: _library.libraryBooks,
                                          builder: (context, books, _) {
                                            return CategoryTile(
                                              label: "Library",
                                              count: books.length,
                                              color: PagePalColors.shelfLibrary,
                                              svgPath: 'assets/icons/library.svg',
                                              onTap: () =>
                                                  _openBooksScreen("Library"),
                                            );
                                          },
                                        ),
                                      ),
                                      SizedBox(height: gap),
                                      _FixedSizeTile(
                                        width: tileWidth,
                                        height: tileHeight,
                                        child: ValueListenableBuilder<List<Book>>(
                                          valueListenable: _library.borrowedBooks,
                                          builder: (context, books, _) {
                                            return CategoryTile(
                                              label: "Borrowed",
                                              count: books.length,
                                              color: PagePalColors.shelfBorrowed,
                                              icon: Icons.account_balance,
                                              onTap: () =>
                                                  _openBooksScreen("Borrowed"),
                                            );
                                          },
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          )
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openBooksScreen(String title) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BooksScreen(title: title, library: _library),
      ),
    );
  }

  void _showMenu(BuildContext context, String source, GlobalKey anchorKey) async {
    final anchorCtx = anchorKey.currentContext;
    if (anchorCtx == null) return;

    setState(() {
      if (source == "Add") {
        _isAddMenuOpen = true;
      } else {
        _isImportExportMenuOpen = true;
      }
    });

    final RenderBox btnBox = anchorCtx.findRenderObject() as RenderBox;
    final RenderBox overlay =
    Overlay.of(context).context.findRenderObject() as RenderBox;

    final Offset btnTopLeft =
    btnBox.localToGlobal(Offset.zero, ancestor: overlay);
    final Size btnSize = btnBox.size;

    const double menuWidthGuess = 200;
    const double verticalGap = 6;

    final double top = btnTopLeft.dy + btnSize.height + verticalGap;

    final double left = (btnTopLeft.dx + btnSize.width - menuWidthGuess).clamp(
      8.0,
      overlay.size.width - menuWidthGuess - 8.0,
    );

    final RelativeRect position = RelativeRect.fromLTRB(
      left,
      top,
      overlay.size.width - left - menuWidthGuess,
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
          value: source == "Add" ? "online" : "import",
          child: Row(
            children: [
              Expanded(
                child: Text(
                  source == "Add" ? "Search online" : "Import CSV",
                  style: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(color: Colors.white),
                ),
              ),
              Icon(
                source == "Add" ? Icons.search : Icons.download,
                color: Colors.white,
                size: 18,
              ),
            ],
          ),
        ),
        const PopupMenuDivider(height: 1),
        PopupMenuItem(
          height: 36,
          value: source == "Add" ? "manual" : "export",
          child: Row(
            children: [
              Expanded(
                child: Text(
                  source == "Add" ? "Manually insert" : "Export CSV",
                  style: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(color: Colors.white),
                ),
              ),
              Icon(
                source == "Add" ? Icons.edit : Icons.outbound_outlined,
                color: Colors.white,
                size: 18,
              ),
            ],
          ),
        ),
      ],
    );

    setState(() {
      _isAddMenuOpen = false;
      _isImportExportMenuOpen = false;
    });

    if (!mounted || selected == null) return;

    if (selected == "online") {
      await _openOnlineDialog();
    } else if (selected == "manual") {
      await _openManualDialog();
    } else if (selected == "import") {
      await _importCsv();
    } else if (selected == "export") {
      await _exportCsv();
    }
  }

  Future<void> _openManualDialog() async {
    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => const AddBookManualDialog(),
    );
  }

  Future<void> _openOnlineDialog() async {
    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => const SearchOnlineDialog(),
    );
  }

  // ---------------- IMPORT / EXPORT ----------------

  Future<void> _exportCsv() async {
    try {
      final books = _library.snapshotAll();

      final rows = <List<dynamic>>[
        Book.csvHeader,
        ...books.map((b) => b.toCsvRow()),
      ];

      final csvStr = const ListToCsvConverter().convert(rows);
      final bytes = Uint8List.fromList(utf8.encode(csvStr));

      final fileName =
          "pagepal_books_${DateTime.now().toIso8601String().replaceAll(':', '-')}.csv";

      if (kIsWeb) {
        // Web: trigger browser download (no path_provider, no temp files)
        await FileSaver.instance.saveFile(
          name: fileName,
          bytes: bytes,
          ext: "csv",
          mimeType: MimeType.csv,
        );
      } else {
        // Mobile/Desktop: write temp file then share
        final dir = await getTemporaryDirectory();
        final file = File("${dir.path}/$fileName");
        await file.writeAsBytes(bytes, flush: true);

        await Share.shareXFiles(
          [XFile(file.path, mimeType: "text/csv", name: fileName)],
          text: "PagePal export",
        );
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("CSV exported")),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Export failed: $e")),
      );
    }
  }


  Future<_ImportMode?> _askImportMode(int incomingCount) {
    return showDialog<_ImportMode>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: const Color(0xFF2A2A2A),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          title: const Text(
            "Import CSV",
            style: TextStyle(color: Colors.white),
          ),
          content: Text(
            "You are importing $incomingCount books.\n\nWhat do you want to do?",
            style: const TextStyle(color: Colors.white70),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, null),
              child: Text(
                "Cancel",
                style: TextStyle(color: Colors.white.withValues(alpha: 0.8)),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, _ImportMode.replace),
              child: const Text(
                "Replace library",
                style: TextStyle(color: Colors.white),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: PagePalColors.accent,
                foregroundColor: Colors.black,
              ),
              onPressed: () => Navigator.pop(ctx, _ImportMode.add),
              child: const Text("Add to library"),
            ),
          ],
        );
      },
    );
  }

  Future<void> _importCsv() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ["csv"],
        withData: true, // important for web
      );

      if (result == null || result.files.isEmpty) return;

      final file = result.files.first;

      final bytes = file.bytes ??
          (file.path != null ? await File(file.path!).readAsBytes() : null);

      if (bytes == null) {
        throw Exception("Could not read selected file.");
      }

      final csvStr = utf8.decode(bytes);

      final table = const CsvToListConverter(
        shouldParseNumbers: false,
        eol: '\n',
      ).convert(csvStr);

      if (table.isEmpty) throw Exception("CSV is empty.");

      final header = table.first.map((e) => e.toString().trim()).toList();
      final index = <String, int>{};
      for (int i = 0; i < header.length; i++) {
        index[header[i]] = i;
      }

      String cell(List row, String key) {
        final i = index[key];
        if (i == null || i >= row.length) return "";
        return row[i]?.toString() ?? "";
      }

      final books = <Book>[];
      for (int r = 1; r < table.length; r++) {
        final row = table[r];
        if (row.isEmpty) continue;

        final m = <String, String>{};
        for (final k in Book.csvHeader) {
          m[k] = cell(row, k);
        }

        if ((m["title"] ?? "").trim().isEmpty) continue;

        books.add(Book.fromCsvRow(m));
      }

      if (books.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("No valid books found in CSV.")),
        );
        return;
      }

      // STEP 3: Prompt user (Add vs Replace)
      if (!mounted) return;
      final mode = await _askImportMode(books.length);
      if (mode == null) return; // cancelled

      if (mode == _ImportMode.replace) {
        _library.replaceAllBooks(books);

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Replaced library with ${books.length} books.")),
        );
        return;
      }

      // mode == add
      // Uses your model helper from step 2:
      final res = _library.addBooksFromCsv(
        books,
        defaultShelf: BookShelf.library,
        skipDuplicates: true,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            "Added ${res.added} books (skipped ${res.skipped}).",
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Import failed: $e")),
      );
    }
  }

}

class _FixedSizeTile extends StatelessWidget {
  final double width;
  final double height;
  final Widget child;

  const _FixedSizeTile({
    required this.width,
    required this.height,
    required this.child,
  });

  @override
  Widget build(BuildContext context) =>
      SizedBox(width: width, height: height, child: child);
}
