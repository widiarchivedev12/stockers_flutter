import 'package:flutter/material.dart';

import '../../../shared/widgets/placeholder_screen.dart';

class EntryFormScreen extends StatelessWidget {
  const EntryFormScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderScreen(
      title: 'Input Mutasi',
      message: 'Form mutasi belum tersedia.',
    );
  }
}
