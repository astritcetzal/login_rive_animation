import 'package:flutter/material.dart';
import '../services/api_client.dart';
import '../services/storage_service.dart';

typedef CategoryOption = ({int id, String name});

class ProductFormSheet extends StatefulWidget {
  const ProductFormSheet({
    super.key,
    required this.isEditing,
    required this.productId,
    required this.initialName,
    required this.initialPrice,
    required this.initialCategoryId,
    required this.initialImageUrl,
    required this.initialAvailable,
    required this.availabilityKey,
    required this.categoryOptions,
  });

  static const Color _bgCream = Color(0xFFF9FAF7);

  final bool isEditing;
  final int? productId;
  final String initialName;
  final String initialPrice;
  final int? initialCategoryId;
  final String initialImageUrl;
  final bool initialAvailable;
  final String availabilityKey;
  final List<CategoryOption> categoryOptions;

  static Future<String?> show(
    BuildContext context, {
    required bool isEditing,
    required int? productId,
    required String initialName,
    required String initialPrice,
    required int? initialCategoryId,
    required String initialImageUrl,
    required bool initialAvailable,
    required String availabilityKey,
    required List<CategoryOption> categoryOptions,
  }) {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _bgCream,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => ProductFormSheet(
        isEditing: isEditing,
        productId: productId,
        initialName: initialName,
        initialPrice: initialPrice,
        initialCategoryId: initialCategoryId,
        initialImageUrl: initialImageUrl,
        initialAvailable: initialAvailable,
        availabilityKey: availabilityKey,
        categoryOptions: categoryOptions,
      ),
    );
  }

  @override
  State<ProductFormSheet> createState() => _ProductFormSheetState();
}

class _ProductFormSheetState extends State<ProductFormSheet> {
  static const Color _green = Color(0xFF6BB359);
  static const Color _espresso = Color(0xFF1E241E);
  static const Color _sandBorder = Color(0xFFE5EAE2);

  final _formKey = GlobalKey<FormState>();
  final StorageService _storageService = StorageService();
  late final TextEditingController _nameController;
  late final TextEditingController _priceController;
  late final TextEditingController _categoryIdController;
  late final TextEditingController _imageUrlController;

  int? _selectedCategoryId;
  late bool _isAvailable;
  bool _isSaving = false;
  bool _isUploadingImage = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName);
    _priceController = TextEditingController(text: widget.initialPrice);
    _selectedCategoryId = widget.initialCategoryId;
    _categoryIdController = TextEditingController(
      text: widget.initialCategoryId?.toString() ?? '',
    );
    _imageUrlController = TextEditingController(text: widget.initialImageUrl);
    _isAvailable = widget.initialAvailable;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _categoryIdController.dispose();
    _imageUrlController.dispose();
    super.dispose();
  }

  Future<void> _pickAndUploadImage() async {
    if (_isUploadingImage || _isSaving) return;

    setState(() {
      _isUploadingImage = true;
      _errorText = null;
    });

    try {
      final String? publicUrl =
          await _storageService.pickAndUploadProductImage();
      if (!mounted) return;
      if (publicUrl != null) {
        setState(() {
          _imageUrlController.text = publicUrl;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorText = 'Error al subir imagen: $e';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isUploadingImage = false;
        });
      }
    }
  }

  Widget _buildImagePreview(String imageUrl) {
    if (imageUrl.isEmpty) {
      return Container(
        height: 140,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _sandBorder),
        ),
        child: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.image_outlined, size: 36, color: Color(0xFF8C968A)),
              SizedBox(height: 6),
              Text(
                'Sin imagen seleccionada',
                style: TextStyle(color: Color(0xFF5F6B5E), fontSize: 13),
              ),
            ],
          ),
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Container(
        height: 160,
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: _sandBorder),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Image.network(
          imageUrl,
          fit: BoxFit.cover,
          loadingBuilder: (context, child, loadingProgress) {
            if (loadingProgress == null) return child;
            return const Center(
              child: CircularProgressIndicator(strokeWidth: 2),
            );
          },
          errorBuilder: (_, _, _) => const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.broken_image_outlined,
                    size: 32, color: Color(0xFFB42318)),
                SizedBox(height: 4),
                Text(
                  'No se pudo cargar la vista previa',
                  style: TextStyle(color: Color(0xFF5F6B5E), fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildImageSection() {
    final String currentUrl = _imageUrlController.text.trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildImagePreview(currentUrl),
        const SizedBox(height: 10),
        SizedBox(
          height: 46,
          child: OutlinedButton.icon(
            onPressed:
                (_isUploadingImage || _isSaving) ? null : _pickAndUploadImage,
            style: OutlinedButton.styleFrom(
              foregroundColor: _espresso,
              side: const BorderSide(color: _sandBorder),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            icon: _isUploadingImage
                ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.photo_library_outlined, size: 20),
            label: Text(
              _isUploadingImage
                  ? 'Subiendo imagen a Supabase...'
                  : 'Seleccionar imagen (PNG/JPG)',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ),
        /* Respaldo manual oculto temporalmente; se usa únicamente Supabase Storage.
        const SizedBox(height: 10),
        TextFormField(
          controller: _imageUrlController,
          keyboardType: TextInputType.url,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            labelText: 'URL de imagen (opcional / respaldo)',
            border: OutlineInputBorder(),
          ),
        ),
        */
      ],
    );
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final price = double.tryParse(_priceController.text.trim());
    final categoryId = widget.categoryOptions.isNotEmpty
        ? _selectedCategoryId
        : int.tryParse(_categoryIdController.text.trim());

    if (price == null || categoryId == null) return;

    setState(() {
      _isSaving = true;
      _errorText = null;
    });

    final payload = <String, dynamic>{
      'name': _nameController.text.trim(),
      'price': price,
      'categoryId': categoryId,
      'imageUrl': _imageUrlController.text.trim(),
      widget.availabilityKey: _isAvailable,
    };

    try {
      if (widget.isEditing && widget.productId != null) {
        await ApiClient.updateProduct(widget.productId!, payload);
      } else {
        await ApiClient.createProduct(payload);
      }
      if (!mounted) return;
      Navigator.pop(context, 'saved');
    } on ApiForbiddenException {
      if (!mounted) return;
      Navigator.pop(context, 'forbidden');
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _errorText = 'Error al guardar: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final bottomPadding =
        mediaQuery.viewInsets.bottom + mediaQuery.viewPadding.bottom + 24;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, bottomPadding),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  widget.isEditing ? 'Editar platillo' : 'Nuevo platillo',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: _espresso,
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Nombre del platillo',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) => (value == null || value.trim().isEmpty)
                      ? 'Ingresa el nombre'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _priceController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Precio',
                    prefixText: '\$ ',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    final parsed = double.tryParse(value?.trim() ?? '');
                    if (parsed == null || parsed <= 0) {
                      return 'Ingresa un precio válido';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                if (widget.categoryOptions.isNotEmpty)
                  DropdownButtonFormField<int>(
                    initialValue: widget.categoryOptions
                            .any((c) => c.id == _selectedCategoryId)
                        ? _selectedCategoryId
                        : widget.categoryOptions.first.id,
                    decoration: const InputDecoration(
                      labelText: 'Categoría',
                      border: OutlineInputBorder(),
                    ),
                    items: widget.categoryOptions
                        .map(
                          (cat) => DropdownMenuItem<int>(
                            value: cat.id,
                            child: Text(cat.name),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      setState(() {
                        _selectedCategoryId = value;
                      });
                    },
                  )
                else
                  TextFormField(
                    controller: _categoryIdController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'ID de categoría',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      final parsed = int.tryParse(value?.trim() ?? '');
                      if (parsed == null || parsed <= 0) {
                        return 'Ingresa un ID de categoría válido';
                      }
                      return null;
                    },
                  ),
                const SizedBox(height: 12),
                _buildImageSection(),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Disponibilidad',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    _isAvailable ? 'Disponible' : 'Agotado',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: _isAvailable
                          ? const Color(0xFF1F7A3E)
                          : const Color(0xFFE65100),
                    ),
                  ),
                  activeThumbColor: const Color(0xFF1F7A3E),
                  value: _isAvailable,
                  onChanged: (value) {
                    setState(() {
                      _isAvailable = value;
                    });
                  },
                ),
                if (_errorText != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _errorText!,
                    style: const TextStyle(
                      color: Color(0xFFB42318),
                      fontSize: 13,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 50,
                        child: OutlinedButton(
                          onPressed: _isSaving
                              ? null
                              : () => Navigator.of(context).pop(),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: _espresso,
                            side: const BorderSide(color: _sandBorder),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(28),
                            ),
                          ),
                          child: const Text(
                            'Cancelar',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: SizedBox(
                        height: 50,
                        child: ElevatedButton(
                          onPressed: (_isSaving || _isUploadingImage)
                              ? null
                              : _submit,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _green,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(28),
                            ),
                          ),
                          child: _isSaving
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : Text(
                                  widget.isEditing
                                      ? 'Guardar cambios'
                                      : 'Registrar platillo',
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
