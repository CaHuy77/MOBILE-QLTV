import 'package:flutter/material.dart';

import '../../../backend/services/member_validation.dart';
import '../../../models/reader/reader.dart';
import '../../core/helpers.dart';
import '../../widgets/headbar.dart';

String memberError(Object error) => error is MemberException
    ? error.message
    : 'Không thể thực hiện thao tác. Vui lòng thử lại.';

String readerStatus(ReaderStatus status) => switch (status) {
  ReaderStatus.active => 'Hoạt động',
  ReaderStatus.suspended => 'Tạm đình chỉ',
  ReaderStatus.inactive => 'Ngừng hoạt động',
};

Future<T?> openMemberPage<T>(BuildContext context, Widget page) =>
    Navigator.of(context).push<T>(MaterialPageRoute(builder: (_) => page));

class MemberLoad<T> extends StatelessWidget {
  final Future<T>? future;
  final VoidCallback retry;
  final Widget Function(T) content;

  const MemberLoad({
    super.key,
    required this.future,
    required this.retry,
    required this.content,
  });

  @override
  Widget build(BuildContext context) => FutureBuilder<T>(
    future: future,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const Center(child: CircularProgressIndicator());
      }
      if (snapshot.hasError) {
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(memberError(snapshot.error!)),
              TextButton(onPressed: retry, child: const Text('Thử lại')),
            ],
          ),
        );
      }
      return content(snapshot.data as T);
    },
  );
}

class MemberFields {
  final Map<String, TextEditingController> _controllers;
  MemberFields(Map<String, String> initial)
    : _controllers = initial.map(
        (key, value) => MapEntry(key, TextEditingController(text: value)),
      );

  String operator [](String name) => _controller(name).text;

  TextEditingController _controller(String name) =>
      _controllers.putIfAbsent(name, TextEditingController.new);

  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
  }

  Widget field(
    String name,
    String label, {
    bool required = false,
    bool secret = false,
    TextInputType? keyboard,
    String? hint,
  }) => TextFormField(
    controller: _controller(name),
    decoration: InputDecoration(labelText: label, hintText: hint),
    obscureText: secret,
    autocorrect: !secret,
    enableSuggestions: !secret,
    keyboardType: keyboard,
    validator: required
        ? (value) =>
              (value ?? '').trim().isEmpty ? 'Vui lòng nhập $label.' : null
        : null,
  );
}

class MemberForm extends StatefulWidget {
  final String title;
  final String submitLabel;
  final String? success;
  final Map<String, String> initial;
  final List<Widget> Function(MemberFields) fields;
  final Future<void> Function(MemberFields) onSave;
  final VoidCallback? onDone;
  final List<Widget> actions;

  const MemberForm({
    super.key,
    required this.title,
    required this.submitLabel,
    required this.fields,
    required this.onSave,
    this.initial = const {},
    this.success,
    this.onDone,
    this.actions = const [],
  });

  @override
  State<MemberForm> createState() => _MemberFormState();
}

class _MemberFormState extends State<MemberForm> {
  final _key = GlobalKey<FormState>();
  late final _fields = MemberFields(widget.initial);
  var _busy = false;
  String? _error;

  @override
  void dispose() {
    _fields.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy || !_key.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onSave(_fields);
      if (!mounted) return;
      if (widget.success case final message?) showMessage(context, message);
      final onDone = widget.onDone;
      if (onDone == null) {
        Navigator.pop(context, true);
      } else {
        onDone();
      }
    } catch (error) {
      if (mounted) setState(() => _error = memberError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.title),
      centerTitle: true,
      actions: widget.actions,
    ),
    body: Form(
      key: _key,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          for (final field in widget.fields(_fields))
            Padding(padding: const EdgeInsets.only(bottom: 12), child: field),
          if (_error case final message?)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                message,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          FilledButton(
            onPressed: _busy ? null : _save,
            child: Text(widget.submitLabel),
          ),
          if (_busy)
            const Padding(
              padding: EdgeInsets.only(top: 12),
              child: LinearProgressIndicator(),
            ),
        ],
      ),
    ),
  );
}

class MemberListPage extends StatelessWidget {
  final String title;
  final VoidCallback? add;
  final List<Widget> children;

  const MemberListPage({
    super.key,
    required this.title,
    this.add,
    required this.children,
  });

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: HeadBar(title),
    floatingActionButton: add == null
        ? null
        : FloatingActionButton(
            onPressed: add,
            tooltip: 'Thêm',
            child: const Icon(Icons.add),
          ),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
      children: children,
    ),
  );
}

class MemberSearch extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final VoidCallback search;
  const MemberSearch({
    super.key,
    required this.controller,
    required this.label,
    required this.search,
  });

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextField(
      controller: controller,
      textInputAction: TextInputAction.search,
      onSubmitted: (_) => search(),
      decoration: InputDecoration(
        labelText: label,
        suffixIcon: IconButton(
          onPressed: search,
          icon: const Icon(Icons.search),
          tooltip: 'Tìm kiếm',
        ),
      ),
    ),
  );
}
