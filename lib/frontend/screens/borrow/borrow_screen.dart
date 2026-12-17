import 'package:flutter/material.dart';
import '../../../backend/services/borrow_service.dart';
import '../../../models/borrow_slip.dart';
import '../../core/helpers.dart';
import '../../widgets/headbar.dart';
import 'borrow_form_screen.dart';

class BorrowScreen extends StatefulWidget {
  const BorrowScreen({super.key});
  @override
  State<BorrowScreen> createState() => _BorrowScreenState();
}

class _BorrowScreenState extends State<BorrowScreen> {
  final _service = BorrowService();
  List<BorrowSlip> _slips = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final slips = await _service.getAll();
    if (mounted) setState(() => _slips = slips);
  }

  String _status(BorrowSlip s) {
    if (s.returned) return 'Đã trả - Phạt ${s.fine}đ';
    final fine = _service.calculateFine(s.dueDate);
    final due = 'Hạn ${formatDate(s.dueDate)}';
    return fine > 0 ? '$due - QUÁ HẠN, phạt $fineđ' : due;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: const HeadBar('Mượn - trả'),
        floatingActionButton: FloatingActionButton(
          child: const Icon(Icons.add),
          onPressed: () async {
            await Navigator.push(context,
                MaterialPageRoute(builder: (_) => const BorrowFormScreen()));
            _load();
          },
        ),
        body: ListView(children: [
          for (final s in _slips)
            ListTile(
              title: Text('${s.readerName} - ${s.bookTitle}'),
              subtitle: Text(_status(s)),
              trailing: s.returned
                  ? const Icon(Icons.check)
                  : TextButton(
                      child: const Text('Trả'),
                      onPressed: () async {
                        await _service.giveBack(s);
                        _load();
                      },
                    ),
            ),
        ]),
      );
}
