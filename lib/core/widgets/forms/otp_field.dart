import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../animations/app_motion.dart';
import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';

/// Code en cases séparées (code d'invitation, code reçu par e-mail).
///
/// Une case par caractère ; la case à remplir a un contour bleu lien.
class OtpField extends StatefulWidget {
  const OtpField({
    super.key,
    this.length = 6,
    this.initialValue = '',
    this.digitsOnly = false,
    this.onCompleted,
    this.onChanged,
  });

  final int length;
  final String initialValue;

  /// Chiffres seulement (code e-mail) ; sinon majuscules et chiffres.
  final bool digitsOnly;
  final ValueChanged<String>? onCompleted;
  final ValueChanged<String>? onChanged;

  @override
  State<OtpField> createState() => _OtpFieldState();
}

class _OtpFieldState extends State<OtpField> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialValue,
  );
  final FocusNode _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _controller.addListener(() {
      setState(() {});
      widget.onChanged?.call(_controller.text);
      if (_controller.text.length == widget.length) {
        widget.onCompleted?.call(_controller.text);
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final value = _controller.text;
    return Stack(
      alignment: Alignment.center,
      children: [
        ExcludeSemantics(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < widget.length; i++) ...[
                if (i > 0) const SizedBox(width: AppDimens.space8),
                Flexible(
                  child: AnimatedContainer(
                    duration: AppMotion.standard,
                    width: AppDimens.otpCellWidth,
                    height: AppDimens.otpCellHeight,
                    alignment: Alignment.center,
                    decoration: AppShapes.box(
                      color: p.surface,
                      radius: AppDimens.radiusSm,
                      borderColor: i == value.length ? p.link : p.line,
                      borderWidth: i == value.length
                          ? AppDimens.borderFocus
                          : AppDimens.border,
                    ),
                    child: Text(
                      i < value.length ? value[i] : '',
                      style: context.text.otp,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        // Champ invisible qui reçoit le clavier.
        Positioned.fill(
          child: Opacity(
            opacity: 0,
            // Invisible, mais toujours lu par les lecteurs d'écran.
            alwaysIncludeSemantics: true,
            child: TextField(
              controller: _controller,
              focusNode: _focus,
              maxLength: widget.length,
              showCursor: false,
              // Toucher en dehors ferme le clavier (sur iPhone, le clavier
              // chiffres n'a pas de touche pour se fermer).
              onTapOutside: (_) => _focus.unfocus(),
              enableInteractiveSelection: false,
              keyboardType: widget.digitsOnly
                  ? TextInputType.number
                  : TextInputType.visiblePassword,
              textCapitalization: TextCapitalization.characters,
              inputFormatters: [
                FilteringTextInputFormatter.allow(
                  RegExp(widget.digitsOnly ? '[0-9]' : '[A-Za-z0-9]'),
                ),
                TextInputFormatter.withFunction(
                  (_, v) => v.copyWith(text: v.text.toUpperCase()),
                ),
              ],
              decoration: const InputDecoration(counterText: ''),
            ),
          ),
        ),
      ],
    );
  }
}
