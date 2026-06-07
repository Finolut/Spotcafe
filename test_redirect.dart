import 'dart:convert';
import 'package:http/http.dart' as http;

void main() async {
  String url = 'https://maps.app.goo.gl/B9RkE9Wf3pP5sMhA8'; // using a generic dummy ID, I will check what it returns
  print('Testing: $url');
  
  final client = http.Client();
  var currentUrl = url;
  
  for (int i = 0; i < 5; i++) {
    final req = http.Request('GET', Uri.parse(currentUrl))..followRedirects = false;
    final resp = await client.send(req);
    print('Attempt $i: ${resp.statusCode}');
    
    if (resp.isRedirect) {
      final location = resp.headers['location'];
      print('Location: $location');
      if (location != null) {
        currentUrl = location;
        if (currentUrl.contains('@')) {
           print('FOUND @ in $currentUrl');
           break;
        }
      } else {
        break;
      }
    } else {
      final body = await resp.stream.bytesToString();
      print('Not a redirect anymore. Body length: ${body.length}');
      print('Body snippet: ${body.substring(0, body.length > 300 ? 300 : body.length)}');
      break;
    }
  }
  client.close();
  print('Final URL: $currentUrl');
}
