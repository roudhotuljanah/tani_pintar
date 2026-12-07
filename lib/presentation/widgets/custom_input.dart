import 'package:flutter/material.dart';
import '../../app/theme/app_text_styles.dart';

class CustomInput extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String? hint;
  final bool obscureText;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;

  const CustomInput({
    super.key, required this.controller, required this.label,
    this.hint, this.obscureText = false,
    this.keyboardType, this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTextStyles.body),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller, obscureText: obscureText,
          keyboardType: keyboardType, validator: validator,
          decoration: InputDecoration(hintText: hint),
        ),
      ],
    );
  }
}