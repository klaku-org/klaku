import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_desktop/src/data/services/compositor_source.dart';

/// Parsing the compositor's report, in the format `compositor/src/channels.rs`
/// writes.
void main() {
  test('windows and popups are read as the compositor writes them', () {
    final clients = parseClients({
      'windows': [
        {
          'textureId': 3,
          'title': 'gedit',
          'appId': 'org.gnome.gedit',
          'width': 870,
          'height': 570,
          'serverDecorated': false,
          'cropX': 35,
          'cropY': 32,
          'cropWidth': 800,
          'cropHeight': 500,
        },
      ],
      'popups': [
        {
          'textureId': 4,
          'parentTextureId': 3,
          'x': 10,
          'y': 20,
          'width': 120,
          'height': 80,
          'cropX': 0,
          'cropY': 0,
          'cropWidth': 120,
          'cropHeight': 80,
        },
      ],
      'subsurfaces': [
        {'textureId': 5, 'parentTextureId': 3, 'x': 600, 'y': 60, 'width': 200, 'height': 300},
      ],
    });
    final window = clients.windows.single;
    expect(window.id, 3);
    expect(window.title, 'gedit');
    expect(window.buffer, const Size(870, 570));
    expect(window.crop, const Rect.fromLTWH(35, 32, 800, 500));
    expect(window.serverDecorated, isFalse);
    final popup = clients.popups.single;
    expect(popup.parent, 3);
    expect(popup.offset, const Offset(10, 20));
    final part = clients.subsurfaces.single;
    expect((part.id, part.parent, part.offset, part.buffer), (5, 3, const Offset(600, 60), const Size(200, 300)));
  });

  test('what is malformed is left out, not fallen over', () {
    final clients = parseClients({
      'windows': [
        {'title': 'no id'},
        'not a window',
      ],
      'popups': [
        {'textureId': 4},
      ],
    });
    expect(clients.windows, isEmpty);
    expect(clients.popups, isEmpty);
  });
}
