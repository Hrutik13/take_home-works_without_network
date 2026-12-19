import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'app_theme.dart';
import 'visit_store.dart';

class AddVisitPage extends StatefulWidget {
  const AddVisitPage({super.key});

  @override
  State<AddVisitPage> createState() => _AddVisitPageState();
}

class _AddVisitPageState extends State<AddVisitPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _shopController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();
  final ImagePicker _imagePicker = ImagePicker();

  String _outcome = 'Owner not available';
  String? _photoPath;
  bool _saving = false;
  bool _capturingPhoto = false;

  static const List<String> _outcomes = [
    'Order placed',
    'Follow-up needed',
    'Owner not available',
    'Shop closed',
  ];

  @override
  void dispose() {
    _shopController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _saveVisit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);
    await VisitStore.instance.add(
      _shopController.text.trim(),
      _outcome,
      _noteController.text.trim(),
      photoPath: _photoPath,
    );

    if (mounted) Navigator.pop(context, true);
  }

  Future<void> _capturePhoto() async {
    if (_capturingPhoto) return;
    setState(() => _capturingPhoto = true);

    try {
      final photo = await _imagePicker.pickImage(
        source: ImageSource.camera,
        imageQuality: 80,
        maxWidth: 1600,
      );
      if (photo == null) return;

      final savedPath = await VisitStore.instance.persistPhoto(photo.path);
      if (mounted) setState(() => _photoPath = savedPath);
    } catch (error) {
      debugPrint('Shop photo capture failed: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open the camera: $error')),
      );
    } finally {
      if (mounted) setState(() => _capturingPhoto = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back),
        ),
        title: const Text(
          'New visit',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(22, 18, 22, 24),
            children: [
              const Text(
                'Capture the\nmoment.',
                style: TextStyle(
                  fontSize: 36,
                  height: 1.08,
                  letterSpacing: -1,
                  fontWeight: FontWeight.w800,
                  color: ink,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Your visit is saved on this phone, even offline.',
                style: TextStyle(color: Color(0xFF6D7770), fontSize: 14),
              ),
              const SizedBox(height: 30),
              _buildFieldLabel('SHOP NAME'),
              const SizedBox(height: 9),
              TextFormField(
                controller: _shopController,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: _inputDecoration(
                  'e.g. Green Leaf Grocers',
                  Icons.storefront_outlined,
                ),
                validator: (value) =>
                    value == null || value.trim().isEmpty
                        ? 'Enter the shop name'
                        : null,
              ),
              const SizedBox(height: 25),
              _buildFieldLabel('VISIT OUTCOME'),
              const SizedBox(height: 9),
              DropdownButtonFormField<String>(
                value: _outcome,
                decoration: _inputDecoration(
                  null,
                  Icons.fact_check_outlined,
                ),
                items: _outcomes
                    .map(
                      (outcome) => DropdownMenuItem(
                        value: outcome,
                        child: Text(outcome),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) setState(() => _outcome = value);
                },
              ),
              const SizedBox(height: 25),
              _buildFieldLabel('A QUICK NOTE  ·  OPTIONAL'),
              const SizedBox(height: 9),
              TextFormField(
                controller: _noteController,
                textCapitalization: TextCapitalization.sentences,
                minLines: 3,
                maxLines: 5,
                decoration: _inputDecoration(
                  'Anything to remember for next time?',
                  Icons.notes_rounded,
                ),
              ),
              const SizedBox(height: 24),
              _buildPhotoSection(),
              const SizedBox(height: 24),
              _buildLocalSaveNotice(),
              const SizedBox(height: 24),
              _buildSaveButton(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPhotoSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildFieldLabel('SHOP FRONT PHOTO  ·  OPTIONAL'),
        const SizedBox(height: 9),
        if (_photoPath == null)
          OutlinedButton.icon(
            onPressed: _capturingPhoto ? null : _capturePhoto,
            icon: _capturingPhoto
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.camera_alt_outlined),
            label: Text(
              _capturingPhoto ? 'Opening camera…' : 'Take a photo',
            ),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(double.infinity, 52),
              foregroundColor: green,
              backgroundColor: Colors.white,
              side: const BorderSide(color: Color(0xFFE5E8E2)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
            ),
          )
        else
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Stack(
              children: [
                SizedBox(
                  width: double.infinity,
                  height: 190,
                  child: Image.file(File(_photoPath!), fit: BoxFit.cover),
                ),
                Positioned(
                  top: 10,
                  right: 10,
                  child: IconButton.filledTonal(
                    tooltip: 'Remove photo',
                    onPressed: () => setState(() => _photoPath = null),
                    icon: const Icon(Icons.close),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildFieldLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        color: Color(0xFF58655D),
        fontSize: 11,
        letterSpacing: 1.1,
        fontWeight: FontWeight.w700,
      ),
    );
  }

  InputDecoration _inputDecoration(String? hint, IconData icon) {
    return InputDecoration(
      hintText: hint,
      prefixIcon: Icon(icon, size: 20, color: const Color(0xFF78867C)),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 16,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: Color(0xFFE5E8E2)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: green, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: Colors.redAccent),
      ),
    );
  }

  Widget _buildLocalSaveNotice() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFE8EEE6),
        borderRadius: BorderRadius.circular(15),
      ),
      child: const Row(
        children: [
          Icon(Icons.shield_outlined, size: 19, color: green),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Saved locally first. Sync will happen when a connection is available.',
              style: TextStyle(
                color: Color(0xFF3F5F4D),
                fontSize: 12,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSaveButton() {
    return SizedBox(
      height: 56,
      child: FilledButton.icon(
        onPressed: _saving ? null : _saveVisit,
        icon: _saving
            ? const SizedBox(
                width: 17,
                height: 17,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : const Icon(Icons.check_rounded),
        label: Text(
          _saving ? 'Saving visit…' : 'Save visit',
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
        style: FilledButton.styleFrom(
          backgroundColor: green,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }
}
