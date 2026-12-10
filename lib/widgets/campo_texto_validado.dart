import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// [TextFormField] padronizado: valida enquanto o usuário interage.
class CampoTextoValidado extends StatelessWidget {
  const CampoTextoValidado({
    super.key,
    required this.controller,
    required this.rotulo,
    this.validator,
    this.dica,
    this.icone,
    this.keyboardType,
    this.textInputAction,
    this.inputFormatters,
    this.maxLength,
    this.maxLines = 1,
    this.enabled = true,
    this.readOnly = false,
    this.onTap,
    this.sufixo,
  });

  final TextEditingController controller;
  final String rotulo;
  final FormFieldValidator<String>? validator;
  final String? dica;
  final IconData? icone;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final List<TextInputFormatter>? inputFormatters;
  final int? maxLength;
  final int maxLines;
  final bool enabled;
  final bool readOnly;
  final VoidCallback? onTap;
  final Widget? sufixo;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      validator: validator,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      inputFormatters: inputFormatters,
      maxLength: maxLength,
      maxLines: maxLines,
      enabled: enabled,
      readOnly: readOnly,
      onTap: onTap,
      decoration: InputDecoration(
        labelText: rotulo,
        hintText: dica,
        prefixIcon: icone == null ? null : Icon(icone),
        suffixIcon: sufixo,
      ),
    );
  }
}
