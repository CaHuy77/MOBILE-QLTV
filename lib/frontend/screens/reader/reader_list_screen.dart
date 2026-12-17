import 'package:flutter/material.dart';
import '../../../backend/repositories/reader_repository.dart';
import '../../../models/reader.dart';
import '../../core/helpers.dart';
import '../../widgets/headbar.dart';
import 'reader_form_screen.dart';

class ReaderListScreen extends StatefulWidget {
  const ReaderListScreen({super.key});
  @override
  State<ReaderListScreen> createState() => _ReaderListScreenState();
}

class _ReaderListScreenState extends State<ReaderListScreen> {
  final _repo = ReaderRepository();
  List<Reader> _readers = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final readers = await _repo.getAll();
    if (mounted) setState(() => _readers = readers);
  }

  Future<void> _openForm([Reader? reader]) async {
    await Navigator.push(context,
        MaterialPageRoute(builder: (_) => ReaderFormScreen(reader: reader)));
    _load();
  }

  Future<void> _delete(Reader reader) async {
    try {
      await _repo.delete(reader.id!);
      _load();
    } catch (_) {
      if (mounted) showMessage(context, 'Độc giả đã có phiếu mượn, không xóa được');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: const HeadBar('Độc giả'),
        floatingActionButton: FloatingActionButton(
            onPressed: _openForm, child: const Icon(Icons.add)),
        body: ListView(children: [
          for (final r in _readers)
            ListTile(
              title: Text(r.name),
              subtitle: Text(r.phone),
              onTap: () => _openForm(r),
              trailing: IconButton(
                  icon: const Icon(Icons.delete), onPressed: () => _delete(r)),
            ),
        ]),
      );
}
