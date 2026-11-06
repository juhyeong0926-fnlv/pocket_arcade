import 'package:flutter/material.dart';
import 'package:flutter_embed_unity/flutter_embed_unity.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: EmbedUnity(
          onMessageFromUnity: (String message) {
            debugPrint('Unity에서 받은 메시지: $message');
          },
        ),
      ),
    );
  }
}