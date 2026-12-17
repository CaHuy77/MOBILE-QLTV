import 'package:flutter/material.dart';
import '../../../backend/repositories/book_repository.dart';
import '../../../backend/repositories/reader_repository.dart';
import '../../../backend/services/borrow_service.dart';
import '../../../models/book.dart';
import '../../../models/reader.dart';
import '../../core/helpers.dart';
import '../../widgets/headbar.dart';

class BorrowFormScreen extends StatefulWidget {
  const BorrowFormScreen({super.key});
  @override
  State<BorrowFormScreen> createState() => _BorrowFormScreenState();
}

class _BorrowFormScreenState extends State<BorrowFormScreen> {
  List<Reader> _readers = [];
  List<Book> _books = [];
  int? _readerId, _bookId;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final readers = await ReaderRepository().getAll();
    final books = await BookRepository().getAll();
    if (!mounted) return;
    setState(() {
      _readers = readers;
      _books = books.where((b) => b.available > 0).toList();
    });
  }

  Future<void> _save() async {
    if (_readerId == null || _bookId == null) {
      return showMessage(context, 'Hãy chọn độc giả và sách');
    }
    setState(() => _saving = true);
    try {
      await BorrowService().borrow(_readerId!, _bookId!, 14);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showMessage(context, 'Không lập được phiếu: $e');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: const HeadBar('Lập phiếu mượn'),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          DropdownButtonFormField<int>(
            decoration: const InputDecoration(labelText: 'Độc giả'),
            isExpanded: true,
            items: [
              for (final r in _readers)
                DropdownMenuItem(value: r.id, child: Text(r.name)),
            ],
            onChanged: (v) => _readerId = v,
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<int>(
            decoration: const InputDecoration(labelText: 'Sách'),
            isExpanded: true,
            items: [
              for (final b in _books)
                DropdownMenuItem(value: b.id, child: Text(b.title)),
            ],
            onChanged: (v) => _bookId = v,
          ),
          const SizedBox(height: 12),
          const Text('Thời hạn mượn: 14 ngày'),
          const SizedBox(height: 16),
          FilledButton(
              onPressed: _saving ? null : _save, child: const Text('Cho mượn')),
        ]),
      );
}
