part of 'characters.dart';

enum TrailItem { plum, basket, twig, pouch }

/// A level may supply another local illustration without adding a new clip.
abstract interface class TrailAttachment {
  TrailSocket get socket;
  void draw(ui.Canvas canvas, ui.Offset at, double height, TrailAnimal animal);
}

final class TrailItems {
  TrailItems._(this._image, this._sheet);
  final ui.Image _image;
  final _Sheet _sheet;
  bool _disposed = false;
  final _paint = ui.Paint()..filterQuality = ui.FilterQuality.low;

  static Future<TrailItems> load({AssetBundle? bundle}) async {
    final assets = bundle ?? rootBundle;
    try {
      final data = await assets.loadString('${_base}forage.json', cache: false);
      final meta = _Sheet(jsonDecode(data));
      _checked(TrailItem.values.every((v) => meta.regions.containsKey(v.name)));
      return TrailItems._(await meta.decode(assets, 'forage'), meta);
    } catch (error) {
      throw CharacterAssetException('forage', error);
    }
  }

  TrailAttachment attach(TrailItem item, {TrailSocket? socket}) => _HeldItem(
    this,
    item,
    socket ?? (item == TrailItem.pouch ? TrailSocket.back : TrailSocket.grip),
  );

  /// World and attached items use identical sizes and anchor points.
  ui.Rect bounds(
    TrailItem item,
    ui.Offset at,
    double height,
    TrailAnimal animal,
  ) {
    final rect = _sheet.regions[item.name]!;
    final (fraction, x, y) = switch (item) {
      TrailItem.plum =>
        animal == TrailAnimal.chintu
            ? (0.178, 0.45, 0.65)
            : (0.14, 0.335, 0.13),
      TrailItem.basket => (0.224, 0.50, 0.049),
      TrailItem.twig => (0.38, 0.45, 0.68),
      TrailItem.pouch => (0.184, 0.50, 0.41),
    };
    final w = height * fraction, h = w * rect.height / rect.width;
    return ui.Rect.fromLTWH(at.dx - w * x, at.dy - h * y, w, h);
  }

  void draw(
    ui.Canvas canvas,
    TrailItem item,
    ui.Offset at,
    double height,
    TrailAnimal animal,
  ) {
    if (_disposed) throw StateError('Item atlas has been disposed');
    canvas.drawImageRect(
      _image,
      _sheet.regions[item.name]!,
      bounds(item, at, height, animal),
      _paint,
    );
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _image.dispose();
  }
}

final class _HeldItem implements TrailAttachment {
  _HeldItem(this.items, this.item, this.socket);
  final TrailItems items;
  final TrailItem item;
  @override
  final TrailSocket socket;
  @override
  void draw(ui.Canvas canvas, ui.Offset at, double height, TrailAnimal animal) {
    items.draw(canvas, item, at, height, animal);
  }
}
