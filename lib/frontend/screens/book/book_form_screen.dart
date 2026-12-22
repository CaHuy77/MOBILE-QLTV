import 'package:flutter/material.dart';

import '../../../backend/repositories/book_repository.dart';
import '../../../models/book.dart';
import '../../core/helpers.dart';
import '../../widgets/headbar.dart';

class BookFormScreen extends StatefulWidget {
  final Book? book;

  const BookFormScreen({
    super.key,
    this.book,
  });

  @override
  State<BookFormScreen> createState() =>
      _BookFormScreenState();
}

class _BookFormScreenState extends State<BookFormScreen> {
  final _formKey = GlobalKey<FormState>();

  final BookRepository _repo = BookRepository();

  late final TextEditingController _title;
  late final TextEditingController _isbn;
  late final TextEditingController _authors;
  late final TextEditingController _category;
  late final TextEditingController _publisher;
  late final TextEditingController _year;
  late final TextEditingController _pages;
  late final TextEditingController _language;
  late final TextEditingController _description;
  late final TextEditingController _total;

  bool _active = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();

    final book = widget.book;

    _title = TextEditingController(
      text: book?.title ?? '',
    );

    _isbn = TextEditingController(
      text: book?.isbn ?? '',
    );

    _authors = TextEditingController(
      text: book?.authors.join(', ') ?? '',
    );

    _category = TextEditingController(
      text: book?.categoryName ?? '',
    );

    _publisher = TextEditingController(
      text: book?.publisherName ?? '',
    );

    _year = TextEditingController(
      text: book?.publicationYear?.toString() ?? '',
    );

    _pages = TextEditingController(
      text: book?.pageCount?.toString() ?? '',
    );

    _language = TextEditingController(
      text: book?.language ?? 'vi',
    );

    _description = TextEditingController(
      text: book?.description ?? '',
    );

    _total = TextEditingController(
      text: book?.total.toString() ?? '1',
    );

    _active = book?.isActive ?? true;
  }

  @override
  void dispose() {
    _title.dispose();
    _isbn.dispose();
    _authors.dispose();
    _category.dispose();
    _publisher.dispose();
    _year.dispose();
    _pages.dispose();
    _language.dispose();
    _description.dispose();
    _total.dispose();

    super.dispose();
  }

  // Kiểm tra số nguyên dương
  String? _validatePositiveInt(
    String? value,
    String field,
  ) {
    if (value == null || value.trim().isEmpty) {
      return null;
    }

    final number = int.tryParse(value.trim());

    if (number == null || number <= 0) {
      return '$field phải lớn hơn 0.';
    }

    return null;
  }

  // Lưu thông tin sách
  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final total = int.parse(_total.text.trim());

    final year = _year.text.trim().isEmpty
        ? null
        : int.parse(_year.text.trim());

    final pages = _pages.text.trim().isEmpty
        ? null
        : int.parse(_pages.text.trim());

    final authorNames = _authors.text
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toSet()
        .toList();

    setState(() {
      _saving = true;
    });

    try {
      final book = Book(
        id: widget.book?.id,
        title: _title.text.trim(),
        isbn: _isbn.text.trim(),
        authors: authorNames,
        categoryName: _category.text.trim(),
        publisherName: _publisher.text.trim(),
        publicationYear: year,
        pageCount: pages,
        language: _language.text.trim(),
        description: _description.text.trim(),
        isActive: _active,
      );

      await _repo.save(
        book,
        totalCopies: total,
      );

      if (!mounted) return;

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _saving = false;
      });

      showMessage(
        context,
        'Không lưu được sách: '
        '${e.toString().replaceFirst('Bad state: ', '')}',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.book != null;

    return Scaffold(
      appBar: HeadBar(
        editing ? 'Cập nhật sách' : 'Thêm sách mới',
      ),

      body: Form(
        key: _formKey,

        child: ListView(
          padding: const EdgeInsets.all(16),

          children: [
            // Tên sách
            TextFormField(
              controller: _title,
              decoration: const InputDecoration(
                labelText: 'Tên sách *',
                prefixIcon: Icon(Icons.menu_book),
              ),
              validator: validateRequired,
              textCapitalization: TextCapitalization.sentences,
            ),

            const SizedBox(height: 12),

            // ISBN
            TextFormField(
              controller: _isbn,
              decoration: const InputDecoration(
                labelText: 'ISBN',
                prefixIcon: Icon(Icons.qr_code),
              ),
            ),

            const SizedBox(height: 12),

            // Tác giả
            TextFormField(
              controller: _authors,
              decoration: const InputDecoration(
                labelText: 'Tác giả',
                helperText:
                    'Nhiều tác giả thì phân cách bằng dấu phẩy.',
                prefixIcon: Icon(Icons.person_outline),
              ),
            ),

            const SizedBox(height: 12),

            // Thể loại
            TextFormField(
              controller: _category,
              decoration: const InputDecoration(
                labelText: 'Thể loại',
                prefixIcon: Icon(Icons.category_outlined),
              ),
            ),

            const SizedBox(height: 12),

            // Nhà xuất bản
            TextFormField(
              controller: _publisher,
              decoration: const InputDecoration(
                labelText: 'Nhà xuất bản',
                prefixIcon: Icon(Icons.business_outlined),
              ),
            ),

            const SizedBox(height: 12),

            // Năm xuất bản
            TextFormField(
              controller: _year,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Năm xuất bản',
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return null;
                }

                final number = int.tryParse(value.trim());

                if (number == null ||
                    number < 1 ||
                    number > DateTime.now().year + 1) {
                  return 'Năm xuất bản không hợp lệ.';
                }

                return null;
              },
            ),

            const SizedBox(height: 12),

            // Số trang
            TextFormField(
              controller: _pages,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Số trang',
              ),
              validator: (value) {
                return _validatePositiveInt(
                  value,
                  'Số trang',
                );
              },
            ),

            const SizedBox(height: 12),

            // Ngôn ngữ
            TextFormField(
              controller: _language,
              decoration: const InputDecoration(
                labelText: 'Ngôn ngữ',
                hintText: 'vi',
              ),
            ),

            const SizedBox(height: 12),

            // Số lượng
            TextFormField(
              controller: _total,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Tổng số bản sách *',
                helperText:
                    'Không được thấp hơn số bản đang được mượn.',
                prefixIcon: Icon(Icons.inventory_2_outlined),
              ),
              validator: (value) {
                final number = int.tryParse(
                  value?.trim() ?? '',
                );

                if (number == null || number < 0) {
                  return 'Nhập số nguyên từ 0 trở lên.';
                }

                return null;
              },
            ),

            const SizedBox(height: 12),

            // Mô tả
            TextFormField(
              controller: _description,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Mô tả sách',
                alignLabelWithHint: true,
              ),
            ),

            const SizedBox(height: 12),

            // Trạng thái
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Đang kinh doanh'),
              subtitle: Text(
                _active
                    ? 'Sách được phép cho mượn.'
                    : 'Sách không được cho mượn mới.',
              ),
              value: _active,
              onChanged: (value) {
                setState(() {
                  _active = value;
                });
              },
            ),

            const SizedBox(height: 20),

            // Nút lưu
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(Icons.save),

              label: Text(
                _saving ? 'Đang lưu...' : 'Lưu thông tin sách',
              ),
            ),
          ],
        ),
      ),
    );
  }
}