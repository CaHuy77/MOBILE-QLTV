import 'package:flutter/material.dart';

String? validateRequired(String? v) =>
    (v == null || v.trim().isEmpty) ? 'Không được để trống' : null;

String formatDate(DateTime d) => '${d.day}/${d.month}/${d.year}';

void showMessage(BuildContext context, String text) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
