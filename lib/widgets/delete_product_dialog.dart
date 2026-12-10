import 'package:flutter/material.dart';

class DeleteProductDialog extends StatelessWidget {
  const DeleteProductDialog({
    super.key,
    required this.productName,
  });

  static const Color _bgCream = Color(0xFFF9FAF7);
  static const Color _danger = Color(0xFFB42318);

  final String productName;

  static Future<bool?> show(
    BuildContext context, {
    required String productName,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (_) => DeleteProductDialog(productName: productName),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: _bgCream,
      title: const Text('Eliminar platillo'),
      content: Text('¿Seguro que deseas eliminar "$productName"?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          style: FilledButton.styleFrom(
            backgroundColor: _danger,
            foregroundColor: Colors.white,
          ),
          child: const Text('Eliminar'),
        ),
      ],
    );
  }
}
