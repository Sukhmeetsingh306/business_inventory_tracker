import 'package:business_inventory_app/utils/fonts/google_fonts_utils.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../code/text_code.dart';

class DropDownButtonForm extends StatefulWidget {
  final String? selectedCode;
  final List<String> productCodes;
  final String name;
  final String hintText;
  final ValueChanged<String?> onPressed;
  final String? Function(String?)? validator;

  const DropDownButtonForm({
    super.key,
    required this.selectedCode,
    required this.productCodes,
    required this.name,
    required this.hintText,
    required this.onPressed,
    this.validator,
  });

  @override
  State<DropDownButtonForm> createState() => _DropDownButtonFormState();
}

class _DropDownButtonFormState extends State<DropDownButtonForm> {
  Future<void> _showSearchDialog() async {
    final TextEditingController searchController = TextEditingController();
    List<String> filteredList = widget.productCodes.toSet().toList();

    final screen = MediaQuery.of(context).size;
    final bool isLargeScreen = screen.width > 900;
    final double maxHeight = screen.height * 0.55; // Safe height

    await showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setStateDialog) {
          return AlertDialog(
            title: Text("Select ${widget.name}"),
            content: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: isLargeScreen ? 420 : screen.width * 0.9,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,

                  children: [
                    TextField(
                      controller: searchController,
                      decoration: InputDecoration(
                        hintText: "Search ${widget.name}",
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                      ),
                      onChanged: (value) {
                        setStateDialog(() {
                          filteredList = widget.productCodes
                              .where(
                                (item) => item.toLowerCase().contains(
                                  value.toLowerCase(),
                                ),
                              )
                              .toList();
                        });
                      },
                    ),

                    const SizedBox(height: 12),

                    SizedBox(
                      height: maxHeight,
                      width: double.maxFinite,
                      child: ListView(
                        shrinkWrap: true,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              TextButton.icon(
                                onPressed: widget.selectedCode == null
                                    ? null
                                    : () {
                                        Navigator.pop(context);
                                        widget.onPressed(
                                          null,
                                        ); // make field null
                                      },
                                icon: Icon(
                                  Icons.clear,
                                  color: widget.selectedCode == null
                                      ? Colors.grey
                                      : Colors.redAccent,
                                ),
                                label: googleInterText(
                                  "Clear",
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                  color: widget.selectedCode == null
                                      ? Colors.grey
                                      : Colors.redAccent,
                                ),
                              ),
                              TextButton.icon(
                                onPressed: () {
                                  Navigator.pop(context);
                                  widget.onPressed("create_new");
                                },
                                icon: Icon(Icons.add, color: Colors.blueAccent),
                                label: googleInterText(
                                  "Create New",
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.blueAccent,
                                ),
                              ),
                            ],
                          ),

                          // Row(
                          //   children: [
                          //     Expanded(
                          //       child: ListTile(
                          //         leading: Icon(
                          //           Icons.clear,
                          //           color: widget.selectedCode == null
                          //               ? Colors.grey
                          //               : Colors.redAccent,
                          //         ),
                          //         title: Text(
                          //           "Clear",
                          //           style: TextStyle(
                          //             fontWeight: FontWeight.w600,
                          //             color: widget.selectedCode == null
                          //                 ? Colors.grey
                          //                 : Colors.redAccent,
                          //           ),
                          //         ),
                          //         onTap: widget.selectedCode == null
                          //             ? null
                          //             : () {
                          //                 Navigator.pop(context);
                          //                 widget.onPressed(
                          //                   null,
                          //                 ); // make field null
                          //               },
                          //       ),
                          //     ),
                          //     Expanded(
                          //       child: ListTile(
                          //         leading: const Icon(
                          //           Icons.add,
                          //           color: Colors.blueAccent,
                          //         ),
                          //         title: const Text(
                          //           "Create New",
                          //           style: TextStyle(
                          //             fontWeight: FontWeight.bold,
                          //             color: Colors.blueAccent,
                          //           ),
                          //         ),
                          //         onTap: () {
                          //           Navigator.pop(context);
                          //           widget.onPressed("create_new");
                          //         },
                          //       ),
                          //     ),
                          //   ],
                          // ),
                          const Divider(height: 1),

                          ...filteredList.map((item) {
                            return ListTile(
                              title: Text(item),
                              onTap: () {
                                Navigator.pop(context);
                                widget.onPressed(item);
                              },
                            );
                          }),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        textFieldHighLight(widget.name),

        GestureDetector(
          onTap: () {
            FocusScope.of(context).unfocus();
            _showSearchDialog();
          },
          child: AbsorbPointer(
            child: DropdownButtonFormField<String>(
              isExpanded: true,
              value: widget.selectedCode,
              decoration: InputDecoration(
                hintText: widget.hintText,
                hintStyle: GoogleFonts.inter(
                  color: Colors.black,
                  fontWeight: FontWeight.w400,
                  fontSize: 16,
                ),
                border: OutlineInputBorder(
                  borderSide: BorderSide(color: Colors.grey),
                  borderRadius: BorderRadius.circular(10.0),
                ),
                prefixIcon: const Icon(Icons.category_outlined),
              ),

              items: const [],

              hint: Text(
                widget.selectedCode ?? widget.hintText,
                style: GoogleFonts.inter(fontSize: 16),
                overflow: TextOverflow.ellipsis,
              ),

              validator: widget.validator,
              onChanged: (_) {},
            ),
          ),
        ),
      ],
    );
  }
}
