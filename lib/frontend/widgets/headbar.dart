import 'package:flutter/material.dart';

class HeadBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  const HeadBar(this.title, {super.key});

  @override
  Widget build(BuildContext context) =>
      AppBar(title: Text(title), centerTitle: true);

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}
