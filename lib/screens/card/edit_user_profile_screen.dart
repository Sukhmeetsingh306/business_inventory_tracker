// import 'dart:convert';
// import 'package:flutter/material.dart';
// import 'package:shared_preferences/shared_preferences.dart';
// import '../../api/controllers/login_controllers_api.dart';
// import '../../api/model/login_model_api.dart';
// import '../../utils/code/build_code.dart';
// import '../../utils/fonts/google_fonts_utils.dart';
// import '../../utils/form/appTextButton_form.dart';
// import '../../utils/space_widget_utils.dart';
// import '../../utils/theme/color/color_theme.dart';

// class EditUserProfileScreen extends StatefulWidget {
//   final LoginModelApi user;
//   const EditUserProfileScreen({super.key, required this.user});

//   @override
//   State<EditUserProfileScreen> createState() => _EditUserProfileScreenState();
// }

// class _EditUserProfileScreenState extends State<EditUserProfileScreen> {
//   final _formKey = GlobalKey<FormState>();
//   bool _saving = false;

//   late TextEditingController companyName;
//   late TextEditingController companyDescription;
//   late TextEditingController companyNumber;
//   late TextEditingController address;
//   late TextEditingController gstNumber;
//   late TextEditingController panNumber;
//   late TextEditingController bankName;
//   late TextEditingController bankAccountNumber;
//   late TextEditingController bankBranch;
//   late TextEditingController ifsCode;

//   final controller = BusinessLoginController();

//   @override
//   void initState() {
//     super.initState();
//     companyName = TextEditingController(text: widget.user.companyName);
//     companyDescription = TextEditingController(
//       text: widget.user.companyDescription,
//     );
//     companyNumber = TextEditingController(
//       text: widget.user.companyNumber.join(", "),
//     );
//     address = TextEditingController(text: widget.user.address ?? "");
//     gstNumber = TextEditingController(text: widget.user.gstNumber ?? "");
//     panNumber = TextEditingController(text: widget.user.panNumber);
//     bankName = TextEditingController(text: widget.user.bankName);
//     bankAccountNumber = TextEditingController(
//       text: widget.user.bankAccountNumber,
//     );
//     bankBranch = TextEditingController(text: widget.user.bankBranch);
//     ifsCode = TextEditingController(text: widget.user.ifsCode);
//   }

//   @override
//   void dispose() {
//     companyName.dispose();
//     companyDescription.dispose();
//     companyNumber.dispose();
//     address.dispose();
//     gstNumber.dispose();
//     panNumber.dispose();
//     bankName.dispose();
//     bankAccountNumber.dispose();
//     bankBranch.dispose();
//     ifsCode.dispose();
//     super.dispose();
//   }

//   Future<void> _update() async {
//     if (!_formKey.currentState!.validate()) return;

//     setState(() => _saving = true);

//     final success = await controller.updateUserProfile(
//       context: context,
//       updatedFields: {
//         "companyName": companyName.text.trim(),
//         "companyDescription": companyDescription.text.trim(),
//         "companyNumber": [companyNumber.text.trim()],
//         "address": address.text.trim(),
//         "gstNumber": gstNumber.text.trim(),
//         "panNumber": panNumber.text.trim(),
//         "bankName": bankName.text.trim(),
//         "bankAccountNumber": bankAccountNumber.text.trim(),
//         "bankBranch": bankBranch.text.trim(),
//         "ifsCode": ifsCode.text.trim(),
//       },
//     );

//     if (success && context.mounted) {
//       final pref = await SharedPreferences.getInstance();
//       final updatedUserJson = pref.getString('user');
//       final updatedUser = LoginModelApi.fromLogin(jsonDecode(updatedUserJson!));
//       Navigator.pop(context, updatedUser);
//     }

//     setState(() => _saving = false);
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: const Color(0xFFF3F4F6),
//       appBar: AppBar(
//         backgroundColor: ColorTheme.color.warehouseBackgroundColor,
//         title: googleInterText(
//           "Edit Profile",
//           color: ColorTheme.color.textWhiteColor,
//           fontWeight: FontWeight.w700,
//           fontSize: 20,
//         ),
//         iconTheme: const IconThemeData(color: Colors.white),
//         elevation: 6,
//         centerTitle: true,
//         actions: [
//           if (_saving)
//             const Padding(
//               padding: EdgeInsets.symmetric(horizontal: 16),
//               child: Center(
//                 child: CircularProgressIndicator(color: Colors.white),
//               ),
//             )
//           else
//             TextButton(
//               onPressed: _update,
//               child: googleInterText(
//                 "UPDATE",
//                 color: Colors.white,
//                 fontWeight: FontWeight.w600,
//                 fontSize: 16,
//               ),
//             ),
//         ],
//       ),
//       body: Form(
//         key: _formKey,
//         child: SingleChildScrollView(
//           padding: const EdgeInsets.all(16),
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               _buildCompanyInfoCard(),
//               const SizedBox(height: 16),
//               _buildTaxCard(),
//               const SizedBox(height: 16),
//               _buildBankCard(),
//               const SizedBox(height: 24),
//               Padding(
//                 padding: const EdgeInsets.symmetric(horizontal: 16),
//                 child: buttonWithIcon(
//                   'Save Changes',
//                   const Icon(Icons.save, color: Colors.white),
//                   onPressed: _saving ? null : _update,
//                   //color: ColorTheme.color.warehouseBackgroundColor,
//                 ),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }

//   Widget _buildCompanyInfoCard() {
//     return Card(
//       shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
//       child: Padding(
//         padding: const EdgeInsets.all(20),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             googleInterText(
//               'Company Information',
//               fontSize: 18,
//               fontWeight: FontWeight.bold,
//               color: ColorTheme.color.warehouseBackgroundColor,
//             ),
//             const SizedBox(height: 20),
//             _buildField("Company Name *", companyName),
//             const SizedBox(height: 16),
//             _buildField("Description *", companyDescription, maxLines: 3),
//             const SizedBox(height: 16),
//             _buildField("Contact Number *", companyNumber),
//             const SizedBox(height: 16),
//             _buildField("Address *", address, maxLines: 3),
//           ],
//         ),
//       ),
//     );
//   }

//   Widget _buildTaxCard() {
//     return Card(
//       shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
//       child: Padding(
//         padding: const EdgeInsets.all(20),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             Row(
//               children: [
//                 Image.asset('assets/icon/gst.png', scale: 22),
//                 const SizedBox(width: 12),
//                 googleInterText(
//                   'Tax Information',
//                   fontSize: 18,
//                   fontWeight: FontWeight.bold,
//                   color: ColorTheme.color.warehouseBackgroundColor,
//                 ),
//               ],
//             ),
//             const SizedBox(height: 20),
//             _buildField("PAN Number *", panNumber),
//             const SizedBox(height: 16),
//             _buildField("GST Number *", gstNumber),
//           ],
//         ),
//       ),
//     );
//   }

//   Widget _buildBankCard() {
//     return Card(
//       shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
//       child: Padding(
//         padding: const EdgeInsets.all(20),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             Row(
//               children: [
//                 Image.asset('assets/icon/bank.png', scale: 22),
//                 const SizedBox(width: 12),
//                 googleInterText(
//                   'Bank Details',
//                   fontSize: 18,
//                   fontWeight: FontWeight.bold,
//                   color: ColorTheme.color.warehouseBackgroundColor,
//                 ),
//               ],
//             ),
//             const SizedBox(height: 20),
//             _buildField("Bank Name *", bankName),
//             const SizedBox(height: 16),
//             _buildField("Account Number *", bankAccountNumber),
//             const SizedBox(height: 16),
//             _buildField("Branch *", bankBranch),
//             const SizedBox(height: 16),
//             _buildField("IFSC Code *", ifsCode),
//           ],
//         ),
//       ),
//     );
//   }

//   Widget _buildField(
//     String label,
//     TextEditingController controller, {
//     int maxLines = 1,
//   }) {
//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         Text(
//           label,
//           style: TextStyle(
//             fontSize: 14,
//             color: Colors.grey.shade700,
//             fontWeight: FontWeight.w500,
//           ),
//         ),
//         const SizedBox(height: 8),
//         TextFormField(
//           controller: controller,
//           maxLines: maxLines,
//           decoration: InputDecoration(
//             hintText: label,
//             hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 15),
//             border: OutlineInputBorder(
//               borderRadius: BorderRadius.circular(12),
//               borderSide: BorderSide(color: Colors.grey.shade300),
//             ),
//             enabledBorder: OutlineInputBorder(
//               borderRadius: BorderRadius.circular(12),
//               borderSide: BorderSide(color: Colors.grey.shade300),
//             ),
//             focusedBorder: OutlineInputBorder(
//               borderRadius: BorderRadius.circular(12),
//               borderSide: BorderSide(
//                 color: ColorTheme.color.warehouseBackgroundColor,
//                 width: 2,
//               ),
//             ),
//             filled: true,
//             fillColor: Colors.grey.shade50,
//             contentPadding: const EdgeInsets.symmetric(
//               horizontal: 16,
//               vertical: 16,
//             ),
//           ),
//           validator: (v) =>
//               v == null || v.trim().isEmpty ? "$label is required" : null,
//         ),
//       ],
//     );
//   }
// }
