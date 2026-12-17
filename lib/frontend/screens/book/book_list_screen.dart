import 'package:flutter/material.dart';
import '../../../backend/repositories/book_repository.dart';
import '../../../models/book.dart';
import '../../core/helpers.dart';
import '../../widgets/headbar.dart';
import 'book_form_screen.dart';

class BookListScreen extends StatefulWidget {
  const BookListScreen({super.key});
  @override
  State<BookListScreen> createState() => _BookListScreenState();
}

class _BookListScreenState extends State<BookListScreen> {
  final _repo = BookRepository();
  List<Book> _books = [];
  String _keyword = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final books = await _repo.getAll(_keyword);
    if (mounted) setState(() => _books = books);
  }

  Future<void> _openForm([Book? book]) async {
    await Navigator.push(context,
        MaterialPageRoute(builder: (_) => BookFormScreen(book: book)));
    _load();
  }

  Future<void> _delete(Book book) async {
    try {
      await _repo.delete(book.id!);
      _load();
    } catch (_) {
      if (mounted) showMessage(context, 'Sách đã có phiếu mượn, không xóa được');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: const HeadBar('Sách'),
        floatingActionButton: FloatingActionButton(
            onPressed: _openForm, child: const Icon(Icons.add)),
        body: Column(children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              decoration: const InputDecoration(labelText: 'Tìm sách'),
              onChanged: (v) {
                _keyword = v;
                _load();
              },
            ),
          ),
          Expanded(
            child: ListView(children: [
              for (final b in _books)
                ListTile(
                  title: Text(b.title),
                  subtitle: Text('${b.author} - Còn ${b.available}/${b.total}'),
                  onTap: () => _openForm(b),
                  trailing: IconButton(
                      icon: const Icon(Icons.delete),
                      onPressed: () => _delete(b)),
                ),
            ]),
          ),
        ]),
      );
}
