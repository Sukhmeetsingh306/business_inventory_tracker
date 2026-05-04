// const bool isLocal = bool.fromEnvironment('IS_LOCAL', defaultValue: true);

// String webUri = isLocal
//     ? "http://192.168.1.61:5051"
//     // ? "http://192.168.69.70:5051"
//     // ? "http://192.168.69.255:5050"
//     : "https://api.inventorymanager.in";
import 'package:flutter/foundation.dart';

const bool isLocal = false;

String webUri = isLocal
    ? (kIsWeb ? "http://localhost:5051" : "http://192.168.1.61:5051")
    : "https://business-inventory-tracker.onrender.com";
