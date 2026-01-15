import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl_phone_field/intl_phone_field.dart';
import 'package:intl_phone_field/phone_number.dart';

// Widget textFormField(
//   TextEditingController controller,
//   String labelText,
//   String hintText,
//   FormFieldValidator<String> validator, {
//   Widget? suffixIcon,
//   TextInputType? keyboardType,
//   Iterable<String>? autofillHints,
//   void Function(String)? onChanged,
//   bool? obscureText,
//   AutovalidateMode? autovalidateMode,
//   List<TextInputFormatter>? inputFormatters,
// }) {
//   return TextFormField(
//     controller: controller,
//     decoration: InputDecoration(
//       labelText: labelText,
//       labelStyle: GoogleFonts.getFont(
//         'Inter',
//         color: ColorTheme.color.textWhiteColor,
//         fontWeight: FontWeight.w400,
//         fontSize: 16,
//       ),
//       hintText: hintText,
//       hintStyle: GoogleFonts.getFont(
//         'Inter',
//         color: ColorTheme.color.textWhiteColor,
//         fontWeight: FontWeight.w400,
//         fontSize: 16,
//       ),
//       enabledBorder: OutlineInputBorder(
//         borderSide: BorderSide(
//           color: Colors.transparent, // Ensure transparent border
//           width: 1.0,
//         ),
//         borderRadius: BorderRadius.circular(8),
//       ),
//       focusedBorder: OutlineInputBorder(
//         borderSide: BorderSide(
//           color: Colors.transparent,
//           width: 1.0,
//         ),
//         borderRadius: BorderRadius.circular(8),
//       ),
//       filled: true, // Ensure it's filled
//       fillColor: Colors.black, // Set desired background color
//       contentPadding: EdgeInsets.symmetric(vertical: 20, horizontal: 16),
//       suffixIcon: suffixIcon,
//     ),
// style: GoogleFonts.getFont(
//   'Inter',
//   color: Colors.white, // Ensure text color is visible
//   fontWeight: FontWeight.w400,
//   fontSize: 16,
// ),
//     keyboardType: keyboardType,
//     autofillHints: autofillHints,
//     validator: validator,
//     onChanged: onChanged,
//     obscureText: obscureText ?? false,
//     autovalidateMode: autovalidateMode,
//     inputFormatters: inputFormatters,
//   );
// }
final TextStyle _inputHintStyle = GoogleFonts.inter(
  color: Colors.grey,
  fontWeight: FontWeight.w400,
  fontSize: 16,
);

final TextStyle _inputTextStyle = GoogleFonts.inter(
  color: Colors.black,
  fontWeight: FontWeight.w400,
  fontSize: 16,
);

Widget textFormField(
  TextEditingController controller,
  FormFieldValidator<String> validator, {
  String? labelText,
  String? hintText,
  String? prefixText,
  Widget? suffixIcon,
  String? suffixText,
  Widget? prefixIcon,
  TextInputType? keyboardType,
  Iterable<String>? autofillHints,
  void Function(String)? onChanged,
  void Function()? onTap,
  void Function()? onEditingComplete,
  bool? obscureText,
  AutovalidateMode? autovalidateMode,
  List<TextInputFormatter>? inputFormatters,
  int? maxLines,
  int? maxLength,
  int? minLines,
  bool? enabled,
  FocusNode? focusNode,
}) {
  final bool isObscured = obscureText ?? false;

  final int safeMaxLines = isObscured ? 1 : (maxLines ?? 1);
  final int? safeMinLines = isObscured ? 1 : minLines;

  return TextFormField(
    controller: controller,
    focusNode: focusNode,
    decoration: InputDecoration(
      suffixText: suffixText,
      hintText: hintText,
      prefixIcon: prefixIcon,
      prefixText: prefixText,
      hintStyle: _inputHintStyle,
      labelText: labelText,
      suffixIcon: suffixIcon,
      floatingLabelBehavior: FloatingLabelBehavior.never,
      border: OutlineInputBorder(
        borderSide: const BorderSide(color: Colors.grey),
        borderRadius: BorderRadius.circular(10.0),
      ),
      enabledBorder: OutlineInputBorder(
        borderSide: const BorderSide(color: Colors.grey),
        borderRadius: BorderRadius.circular(10.0),
      ),
      focusedBorder: OutlineInputBorder(
        borderSide: const BorderSide(color: Colors.grey),
        borderRadius: BorderRadius.circular(10.0),
      ),
      alignLabelWithHint: true,
    ),
    style: _inputTextStyle,
    keyboardType: keyboardType,
    autofillHints: autofillHints,
    validator: validator,
    onChanged: onChanged,
    obscureText: isObscured,
    autovalidateMode: autovalidateMode,
    inputFormatters: inputFormatters,
    maxLength: maxLength,
    minLines: safeMinLines,
    maxLines: safeMaxLines,
    enabled: enabled,
    onEditingComplete: onEditingComplete,
    textAlignVertical: TextAlignVertical.top,
    onTap: onTap,
  );
}

Widget phoneNumber(
  TextEditingController controller,
  String hintText, {
  ValueChanged<PhoneNumber>? onChanged,
  String? labelText,
  String? errorText,
  Widget? prefixIcon,
  String? initialValue,
}) {
  return IntlPhoneField(
    controller: controller,
    initialValue: initialValue,
    decoration: InputDecoration(
      labelText: labelText,
      prefixIcon: prefixIcon,
      labelStyle: GoogleFonts.getFont(
        'Inter',
        color: Colors.black,
        fontWeight: FontWeight.w400,
        fontSize: 16,
      ),
      hintText: hintText,
      hintStyle: GoogleFonts.getFont(
        'Inter',
        color: Colors.black,
        fontWeight: FontWeight.w400,
        fontSize: 16,
      ),
      border: OutlineInputBorder(
        borderSide: BorderSide(color: Colors.grey),
        borderRadius: BorderRadius.circular(10.0),
      ),
      enabledBorder: OutlineInputBorder(
        borderSide: BorderSide(color: Colors.grey),
        borderRadius: BorderRadius.circular(10.0),
      ),
      focusedBorder: OutlineInputBorder(
        borderSide: BorderSide(color: Colors.grey),
        borderRadius: BorderRadius.circular(10.0),
      ),
      filled: true,
      fillColor: Colors.transparent,
      contentPadding: EdgeInsets.symmetric(vertical: 20, horizontal: 16),
      errorText: errorText,
    ),
    keyboardType: TextInputType.phone,
    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
    initialCountryCode: 'IN',
    dropdownTextStyle: TextStyle(color: Colors.black, fontSize: 16),
    dropdownIcon: Icon(Icons.arrow_drop_down, color: Colors.black),
    onChanged: onChanged, // This now matches the expected type
    style: GoogleFonts.getFont(
      'Inter',
      color: Colors.black,
      fontWeight: FontWeight.w400,
      fontSize: 16,
    ),
  );
}
