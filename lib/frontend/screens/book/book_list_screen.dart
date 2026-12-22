import 'dart:async';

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
  final BookRepository _repo = BookRepository();
  final TextEditingController _searchController =
      TextEditingController();

  List<Book> _books = [];

  bool _loading = true;
  bool _includeInactive = true;

  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  // Tải danh sách sách
  Future<void> _load() async {
    if (mounted) {
      setState(() => _loading = true);
    }

    try {
      final result = await _repo.getAll(
        keyword: _searchController.text,
        includeInactive: _includeInactive,
      );

      if (!mounted) return;

      setState(() {
        _books = result;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => _loading = false);

      showMessage(
        context,
        'Không tải được danh sách sách: $e',
      );
    }
  }

  // Tìm kiếm có độ trễ
  void _search(String value) {
    _debounce?.cancel();

    _debounce = Timer(
      const Duration(milliseconds: 350),
      _load,
    );
  }

  // Mở form thêm hoặc sửa
  Future<void> _openForm([Book? book]) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => BookFormScreen(book: book),
      ),
    );

    if (changed == true) {
      _load();
    }
  }

  // Xác nhận và xóa sách
  Future<void> _delete(Book book) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xác nhận xóa'),
        content: Text(
          'Bạn có chắc chắn muốn xóa sách "${book.title}" không?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await _repo.delete(book.id!);

      if (!mounted) return;

      showMessage(context, 'Đã xóa sách thành công.');

      _load();
    } catch (e) {
      if (!mounted) return;

      showMessage(
        context,
        e.toString().replaceFirst('Bad state: ', ''),
      );
    }
  }

  // Thay đổi trạng thái sách
  Future<void> _toggleActive(
    Book book,
    bool active,
  ) async {
    try {
      await _repo.setActive(book.id!, active);

      if (!mounted) return;

      showMessage(
        context,
        active
            ? 'Đã kích hoạt sách.'
            : 'Đã ngừng kinh doanh sách.',
      );

      _load();
    } catch (e) {
      if (!mounted) return;

      showMessage(context, 'Không cập nhật được trạng thái: $e');
    }
  }

  // Hiển thị menu thao tác
  Widget _buildMenu(Book book) {
    return PopupMenuButton<String>(
      onSelected: (value) {
        switch (value) {
          case 'edit':
            _openForm(book);
            break;

          case 'delete':
            _delete(book);
            break;

          case 'active':
            _toggleActive(book, !book.isActive);
            break;
        }
      },
      itemBuilder: (context) => [
        const PopupMenuItem(
          value: 'edit',
          child: Row(
            children: [
              Icon(Icons.edit_outlined),
              SizedBox(width: 10),
              Text('Chỉnh sửa'),
            ],
          ),
        ),

        PopupMenuItem(
          value: 'active',
          child: Row(
            children: [
              Icon(
                book.isActive
                    ? Icons.visibility_off
                    : Icons.visibility,
              ),
              const SizedBox(width: 10),
              Text(
                book.isActive
                    ? 'Ngừng kinh doanh'
                    : 'Kích hoạt',
              ),
            ],
          ),
        ),

        const PopupMenuItem(
          value: 'delete',
          child: Row(
            children: [
              Icon(Icons.delete_outline, color: Colors.red),
              SizedBox(width: 10),
              Text('Xóa'),
            ],
          ),
        ),
      ],
    );
  }

  // Hiển thị một quyển sách
  Widget _buildBookCard(Book book) {
    return Card(
      margin: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 5,
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 8,
        ),

        leading: CircleAvatar(
          backgroundColor: book.isActive
              ? Colors.blue.shade50
              : Colors.grey.shade200,
          child: Icon(
            Icons.menu_book,
            color: book.isActive ? Colors.blue : Colors.grey,
          ),
        ),

        title: Text(
          book.title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),

        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Tác giả: ${book.author}'),

              Text(
                'Thể loại: ${book.categoryName ?? 'Chưa cập nhật'}',
              ),

              Text(
                'Tổng: ${book.total} | '
                'Còn: ${book.available} | '
                'Đang mượn: ${book.borrowed}',
              ),

              const SizedBox(height: 5),

              Text(
                book.isActive
                    ? 'Đang kinh doanh'
                    : 'Ngừng kinh doanh',
                style: TextStyle(
                  color: book.isActive
                      ? Colors.green
                      : Colors.red,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),

        isThreeLine: true,

        onTap: () => _openForm(book),

        trailing: _buildMenu(book),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const HeadBar('Quản lý sách'),

      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add),
        label: const Text('Thêm sách'),
      ),

      body: Column(
        children: [
          // Thanh tìm kiếm
          Padding(
            padding: const EdgeInsets.fromLTRB(
              16,
              14,
              16,
              5,
            ),
            child: TextField(
              controller: _searchController,
              onChanged: _search,
              decoration: InputDecoration(
                hintText: 'Tên sách, ISBN hoặc tác giả',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  onPressed: () {
                    _searchController.clear();
                    _load();
                  },
                  icon: const Icon(Icons.close),
                ),
                border: const OutlineInputBorder(),
              ),
            ),
          ),

          // Lọc trạng thái
          SwitchListTile(
            dense: true,
            title: const Text(
              'Hiển thị cả sách ngừng kinh doanh',
            ),
            value: _includeInactive,
            onChanged: (value) {
              setState(() {
                _includeInactive = value;
              });

              _load();
            },
          ),

          // Danh sách sách
          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(),
                  )
                : _books.isEmpty
                    ? const Center(
                        child: Text('Không tìm thấy sách nào.'),
                      )
                    : RefreshIndicator(
                        onRefresh: _load,
                        child: ListView.builder(
                          padding: const EdgeInsets.only(
                            bottom: 90,
                          ),
                          itemCount: _books.length,
                          itemBuilder: (context, index) {
                            return _buildBookCard(
                              _books[index],
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}