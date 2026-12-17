import 'package:flutter/material.dart';
import '../../../backend/repositories/reader_repository.dart';
import '../../../models/reader.dart';
import '../../core/helpers.dart';
import '../../widgets/headbar.dart';

class ReaderFormScreen extends StatefulWidget {
  final Reader? reader;
  const ReaderFormScreen({super.key, this.reader});
  @override
  State<ReaderFormScreen> createState() => _ReaderFormScreenState();
}

class _ReaderFormScreenState extends State<ReaderFormScreen> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.reader?.name);
  late final _phone = TextEditingController(text: widget.reader?.phone);

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    await ReaderRepository().save(Reader(
        id: widget.reader?.id,
        name: _name.text.trim(),
        phone: _phone.text.trim()));
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: const HeadBar('Thông tin độc giả'),
        body: Form(
          key: _form,
          child: ListView(padding: const EdgeInsets.all(16), children: [
            TextFormField(controller: _name, validator: validateRequired,
                decoration: const InputDecoration(labelText: 'Họ tên')),
            const SizedBox(height: 12),
            TextFormField(controller: _phone, validator: validateRequired,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Số điện thoại')),
            const SizedBox(height: 16),
            FilledButton(onPressed: _save, child: const Text('Lưu')),
          ]),
        ),
      );
}
