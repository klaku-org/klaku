import 'package:flutter/material.dart';

/// One app per window or page frame, all dressed alike.
Widget themedApp(Widget home) => MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Klaku Notes',
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFF7A6400),
        visualDensity: VisualDensity.compact,
        // Squared off, so a hovered button reads as a button and not a dot.
        iconButtonTheme: IconButtonThemeData(
          style: IconButton.styleFrom(
            shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(6))),
          ),
        ),
      ),
      home: home,
    );
