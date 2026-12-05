import 'package:material_ui/material_ui.dart';

/// Unfocuses any focused text input when the user taps outside its
/// [TextFieldTapRegion] group (including touch taps on mobile platforms).
class UnfocusOnTapOutside extends StatelessWidget {
  const UnfocusOnTapOutside({super.key, required this.child});

  final Widget child;

  static final Map<Type, Action<Intent>> _actions = <Type, Action<Intent>>{
    EditableTextTapOutsideIntent: CallbackAction<EditableTextTapOutsideIntent>(
      onInvoke: (intent) {
        intent.focusNode.unfocus();
        return null;
      },
    ),
  };

  @override
  Widget build(BuildContext context) {
    return Actions(actions: _actions, child: child);
  }
}
