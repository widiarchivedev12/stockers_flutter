import 'package:flutter/material.dart';

import '../../../shared/widgets/placeholder_screen.dart';

class StockCardScreen extends StatelessWidget {
  const StockCardScreen({super.key, required this.code});

  final String code;

  @override
  Widget build(BuildContext context) {
    return PlaceholderScreen(
      title: 'Kartu Stok $code',
      message: 'Kartu stok belum tersedia.',
    );
  }
}
