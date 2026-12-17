import 'package:flutter/material.dart';
import '../../widgets/headbar.dart';
import '../book/book_list_screen.dart';
import '../borrow/borrow_screen.dart';
import '../reader/reader_list_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  Widget _item(BuildContext context, IconData icon, String title, Widget screen) =>
      Card(
        child: ListTile(
          leading: Icon(icon),
          title: Text(title),
          onTap: () => Navigator.push(
              context, MaterialPageRoute(builder: (_) => screen)),
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: const HeadBar('Thư viện'),
        body: ListView(padding: const EdgeInsets.all(12), children: [
          _item(context, Icons.book, 'Quản lý sách', const BookListScreen()),
          _item(context, Icons.people, 'Quản lý độc giả', const ReaderListScreen()),
          _item(context, Icons.swap_horiz, 'Mượn - trả', const BorrowScreen()),
        ]),
      );
}
