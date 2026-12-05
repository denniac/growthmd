import 'package:growthmd/features/profile/presentation/viewmodel/profile_viewmodel.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Modal bottom sheet for customizing the professional's local name and
/// specialty/contact line.
class EditProfileSheet extends StatefulWidget {
  const EditProfileSheet({
    super.key,
    required this.initialName,
    required this.initialSubtitle,
  });

  final String initialName;
  final String initialSubtitle;

  @override
  State<EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends State<EditProfileSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _subtitleController;
  String? _validationError;

  static const Color _ink = Color(0xFF101820);
  static const Color _muted = Color(0xFF64748B);
  static const Color _border = Color(0xFFE1E7EC);
  static const Color _inputFill = Color(0xFFFAFBFC);
  static const Color _tealAccent = Color(0xFF206B7B);

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName);
    _subtitleController = TextEditingController(text: widget.initialSubtitle);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _subtitleController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final fullName = _nameController.text.trim();
    final subtitle = _subtitleController.text.trim();

    if (fullName.isEmpty) {
      setState(() => _validationError = 'Ingresa el nombre del profesional.');
      return;
    }

    setState(() => _validationError = null);

    final viewModel = context.read<ProfileViewModel>();
    final saved = await viewModel.updateDetails(
      fullName: fullName,
      subtitle: subtitle,
    );

    if (!mounted) return;
    if (saved) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ProfileViewModel>();
    final theme = Theme.of(context);
    final activeColor = theme.colorScheme.primary;
    final errorText = _validationError ?? viewModel.errorMessage;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          24,
          0,
          24,
          24 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Editar perfil',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: _ink,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Personaliza tu nombre y especialidad para la app y los '
                'reportes PDF.',
                style: TextStyle(fontSize: 13, color: _muted),
              ),
              const SizedBox(height: 20),
              TextField(
                key: const Key('profile_name_field'),
                controller: _nameController,
                textInputAction: TextInputAction.next,
                textCapitalization: TextCapitalization.words,
                onChanged: (_) {
                  if (_validationError != null) {
                    setState(() => _validationError = null);
                  }
                },
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: _ink,
                ),
                decoration: _inputDecoration(
                  label: 'NOMBRE DEL PROFESIONAL',
                  hint: 'Ej. Dra. Camila Torres',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('profile_subtitle_field'),
                controller: _subtitleController,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submit(),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: _ink,
                ),
                decoration: _inputDecoration(
                  label: 'ESPECIALIDAD O CORREO (OPCIONAL)',
                  hint: 'Ej. Pediatría · RM 12345',
                ),
              ),
              if (errorText != null) ...[
                const SizedBox(height: 12),
                Text(
                  errorText,
                  style: TextStyle(
                    fontSize: 13,
                    color: theme.colorScheme.error,
                  ),
                ),
              ],
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 58,
                child: FilledButton(
                  onPressed: viewModel.isSaving ? null : _submit,
                  style: FilledButton.styleFrom(
                    backgroundColor: activeColor,
                    foregroundColor: Colors.white,
                    shadowColor: activeColor.withValues(alpha: 0.35),
                    elevation: 4,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text(
                    'Guardar perfil',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancelar'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String label,
    required String hint,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      hintStyle: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: Color(0xFF9AA8B5),
      ),
      labelStyle: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.4,
        color: _muted,
      ),
      filled: true,
      fillColor: _inputFill,
      contentPadding: const EdgeInsets.all(14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: _border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: _border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: _tealAccent, width: 1.5),
      ),
    );
  }
}
