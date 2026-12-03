// Spike: can Flutter's experimental windowing API, on this machine, give us
// frameless note windows that move and resize themselves?
//
// ignore_for_file: invalid_use_of_internal_member, implementation_imports

import 'dart:ffi' as ffi;
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/src/foundation/_features.dart' show isWindowingEnabled;
import 'package:flutter/src/widgets/_window.dart';
import 'package:flutter/src/widgets/_window_linux.dart';

void main() {
  // The windowing API is gated on a flag the Flutter tool sets only on the
  // master channel. It is a plain framework variable, and nothing in the
  // engine checks it, so a stable SDK can turn it on here.
  isWindowingEnabled = true;
  WidgetsFlutterBinding.ensureInitialized();
  stderr.writeln(
    '[spike] WAYLAND_DISPLAY=${Platform.environment['WAYLAND_DISPLAY']} '
    'GDK_BACKEND=${Platform.environment['GDK_BACKEND']}',
  );
  runWidget(const SpikeApp());
}

class _ExitOnClose with RegularWindowControllerDelegate {
  @override
  void onWindowDestroyed() {
    super.onWindowDestroyed();
    exit(0);
  }
}

class SpikeApp extends StatefulWidget {
  const SpikeApp({super.key});

  @override
  State<SpikeApp> createState() => _SpikeAppState();
}

class _SpikeAppState extends State<SpikeApp> {
  final RegularWindowController _list = RegularWindowController(
    size: const Size(360, 480),
    title: 'Sticky Notes',
    delegate: _ExitOnClose(),
  );
  final List<RegularWindowController> _notes = [];

  @override
  void initState() {
    super.initState();
    if (Platform.environment['SPIKE_AUTO'] == '1') {
      _newNote(titlebarTrick: false);
      _newNote(titlebarTrick: true);
    }
  }

  void _newNote({required bool titlebarTrick}) {
    final owner = WidgetsBinding.instance.windowingOwner as WindowingOwnerLinux;
    final note = RegularWindowControllerLinux(
      owner: owner,
      delegate: RegularWindowControllerDelegate(),
      size: const Size(300, 300),
      title: 'Note ${_notes.length + 1}',
      decorated: false,
    );
    if (titlebarTrick) Gtk.setEmptyTitlebar(note.windowHandle);
    setState(() => _notes.add(note));
  }

  void _close(RegularWindowController note) {
    note.destroy();
    setState(() => _notes.remove(note));
  }

  @override
  Widget build(BuildContext context) {
    return ViewCollection(
      views: [
        RegularWindow(
          controller: _list,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            home: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FilledButton(
                      onPressed: () => _newNote(titlebarTrick: false),
                      child: const Text('New note'),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton(
                      onPressed: () => _newNote(titlebarTrick: true),
                      child: const Text('New note (empty titlebar after realize)'),
                    ),
                    const SizedBox(height: 16),
                    Text('${_notes.length} open'),
                  ],
                ),
              ),
            ),
          ),
        ),
        for (final note in _notes)
          RegularWindow(
            key: ObjectKey(note),
            controller: note,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              home: _NoteSpike(
                handle: (note as WindowControllerLinux).windowHandle,
                onClose: () => _close(note),
              ),
            ),
          ),
      ],
    );
  }
}

class _NoteSpike extends StatelessWidget {
  const _NoteSpike({required this.handle, required this.onClose});

  final ffi.Pointer<ffi.Void> handle;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFFFF7B1),
      child: Column(
        children: [
          // The compositor takes the pointer the moment it goes down, so this
          // is a raw Listener rather than a drag gesture that would wait.
          Listener(
            onPointerDown: (_) => Gtk.beginMove(handle),
            child: Container(
              height: 32,
              color: const Color(0xFFF4E37A),
              child: Row(
                children: [
                  const SizedBox(width: 8),
                  const Expanded(child: Text('drag me')),
                  IconButton(
                    iconSize: 16,
                    onPressed: onClose,
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
          ),
          const Expanded(
            child: Padding(
              padding: EdgeInsets.all(8),
              child: TextField(
                maxLines: null,
                expands: true,
                decoration: InputDecoration.collapsed(hintText: 'Take a note…'),
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomRight,
            child: Listener(
              onPointerDown: (_) => Gtk.beginResize(handle),
              child: const MouseRegion(
                cursor: SystemMouseCursors.resizeDownRight,
                child: SizedBox(width: 20, height: 20, child: Icon(Icons.south_east, size: 14)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The handful of GTK calls the windowing API does not make for us.
abstract final class Gtk {
  static final _lib = ffi.DynamicLibrary.process();

  static final _beginMoveDrag = _lib.lookupFunction<
      ffi.Void Function(ffi.Pointer<ffi.Void>, ffi.Int, ffi.Int, ffi.Int, ffi.Uint32),
      void Function(ffi.Pointer<ffi.Void>, int, int, int, int)>('gtk_window_begin_move_drag');

  static final _beginResizeDrag = _lib.lookupFunction<
      ffi.Void Function(ffi.Pointer<ffi.Void>, ffi.Int, ffi.Int, ffi.Int, ffi.Int, ffi.Uint32),
      void Function(ffi.Pointer<ffi.Void>, int, int, int, int, int)>('gtk_window_begin_resize_drag');

  static final _fixedNew =
      _lib.lookupFunction<ffi.Pointer<ffi.Void> Function(), ffi.Pointer<ffi.Void> Function()>(
          'gtk_fixed_new');
  static final _widgetShow = _lib.lookupFunction<ffi.Void Function(ffi.Pointer<ffi.Void>),
      void Function(ffi.Pointer<ffi.Void>)>('gtk_widget_show');
  static final _setTitlebar = _lib.lookupFunction<
      ffi.Void Function(ffi.Pointer<ffi.Void>, ffi.Pointer<ffi.Void>),
      void Function(ffi.Pointer<ffi.Void>, ffi.Pointer<ffi.Void>)>('gtk_window_set_titlebar');

  // GTK on Wayland finds the serial of the press itself, so the position and
  // timestamp only matter under X11, where 0 means "now".
  static const _primaryButton = 1;
  static const _southEast = 7; // GDK_WINDOW_EDGE_SOUTH_EAST

  static void beginMove(ffi.Pointer<ffi.Void> window) =>
      _beginMoveDrag(window, _primaryButton, 0, 0, 0);

  static void beginResize(ffi.Pointer<ffi.Void> window) =>
      _beginResizeDrag(window, _southEast, _primaryButton, 0, 0, 0);

  static void setEmptyTitlebar(ffi.Pointer<ffi.Void> window) {
    final fixed = _fixedNew();
    _widgetShow(fixed);
    _setTitlebar(window, fixed);
  }
}
