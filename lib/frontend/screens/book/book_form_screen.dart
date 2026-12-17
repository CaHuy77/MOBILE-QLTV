import 'package:flutter/material.dart';
import '../../../backend/repositories/book_repository.dart';
import '../../../models/book.dart';
import '../../core/helpers.dart';
import '../../widgets/headbar.dart';

class BookFormScreen extends StatefulWidget {
  final Book? book;
  const BookFormScreen({super.key, this.book});
  @override
  State<BookFormScreen> createState() => _BookFormScreenState();
}

class _BookFormScreenState extends State<BookFormScreen> {
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.book?.title);
  late final _author = TextEditingController(text: widget.book?.author);
  late final _total = TextEditingController(text: widget.book?.total.toString());

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final total = int.parse(_total.text);
    final old = widget.book;
    final borrowed = old == null ? 0 : old.total - old.available;
    if (total < borrowed) {
      return showMessage(context, 'Đang cho mượn $borrowed cuốn');
    }
    await BookRepository().save(Book(
        id: old?.id,
        title: _title.text.trim(),
        author: _author.text.trim(),
        total: total,
        available: total - borrowed));
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: HeadBar(widget.book == null ? 'Thêm sách' : 'Sửa sách'),
        body: Form(
          key: _form,
          child: ListView(padding: const EdgeInsets.all(16), children: [
            TextFormField(controller: _title, validator: validateRequired,
                decoration: const InputDecoration(labelText: 'Tên sách')),
            const SizedBox(height: 12),
            TextFormField(controller: _author, validator: validateRequired,
                decoration: const InputDecoration(labelText: 'Tác giả')),
            const SizedBox(height: 12),
            TextFormField(
                controller: _total,
                keyboardType: TextInputType.number,
                validator: (v) => (int.tryParse(v ?? '') ?? -1) < 0
                    ? 'Nhập số từ 0 trở lên'
                    : null,
                decoration: const InputDecoration(labelText: 'Số lượng')),
            const SizedBox(height: 16),
            FilledButton(onPressed: _save, child: const Text('Lưu')),
          ]),
        ),
      );
}
