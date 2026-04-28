import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

Widget shieldIcon() {
  return Center(
    child: Container(
      decoration: BoxDecoration(
        color: Colors.grey.shade300,
        borderRadius: BorderRadius.circular(50),
      ),
      width: 45,
      height: 45,
      child: ShaderMask(
        shaderCallback: (Rect bounds) {
          return const LinearGradient(
            colors: [Color.fromARGB(255, 2, 70, 166), Colors.white],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            stops: [0.5, 0.5],
          ).createShader(bounds);
        },
        child: Icon(
          Icons.shield_sharp,
          size: kIsWeb ? 30 : 26,
          color: Colors.white, // base color, masked by shader colors
        ),
      ),
    ),
  );
}
