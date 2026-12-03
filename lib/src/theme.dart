import 'package:flutter/material.dart';

/// One app per window or page frame, all dressed alike.
Widget themedApp(Widget home) => MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Sticky Notes',
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFF7A6400),
        visualDensity: VisualDensity.compact,
      ),
      home: home,
    );
