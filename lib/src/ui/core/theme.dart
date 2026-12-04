import 'package:flutter/material.dart';

/// One app per window, all dressed alike, text drawn at [textScale] of its
/// designed size.
Widget themedApp(Widget home, {double textScale = 1}) => MaterialApp(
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
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
    );
