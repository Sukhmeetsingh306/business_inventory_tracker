import 'package:http/http.dart' as http;

Future<void> warmUpServer(String webUri) async {
  try {
    await http.get(Uri.parse("$webUri/ping"));
  } catch (_) {}
}
