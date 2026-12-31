part of 'characters.dart';

const _base = 'assets/jina_trails/characters/';
const _prefix = 6; // Root dx/dy, shadow centre, width, clearance and foot mask.
final _slotOffset = _prefix + TrailSocket.values.length * 2;

void _checked(bool condition) {
  if (!condition) {
    throw const FormatException('Malformed Jina Trails character asset');
  }
}

final class CharacterAssetException implements Exception {
  const CharacterAssetException(this.id, this.cause);
  final String id;
  final Object cause;
  @override
  String toString() =>
      'Could not load bundled Jina Trails art for $id ($cause)';
}

final class _Grid {
  _Grid(List values)
    : key = values[0] as String,
      nx = values[1] as int,
      ny = values[2] as int,
      shade = values.length == 4 ? (values[3] as num).toDouble() : 1 {
    _checked(
      nx > 0 && nx <= 64 && ny > 0 && ny <= 64 && shade > 0 && shade <= 1,
    );
  }
  final String key;
  final int nx, ny;
  final double shade;
  int get count => (nx + 1) * (ny + 1);
}

final class _Sheet {
  _Sheet(Map<String, dynamic> json)
    : width = json['width'] as int,
      height = json['height'] as int,
      regions = (json['rects'] as Map<String, dynamic>).map((key, value) {
        final r = (value as List).cast<int>();
        return MapEntry(
          key,
          ui.Rect.fromLTWH(
            r[0].toDouble(),
            r[1].toDouble(),
            r[2].toDouble(),
            r[3].toDouble(),
          ),
        );
      }) {
    _checked(
      width > 0 &&
          width <= 2048 &&
          height > 0 &&
          height <= 2048 &&
          regions.isNotEmpty,
    );
    for (final rect in regions.values) {
      _checked(
        !rect.isEmpty &&
            rect.left > 0 &&
            rect.top > 0 &&
            rect.right < width &&
            rect.bottom < height,
      );
    }
  }
  final int width, height;
  final Map<String, ui.Rect> regions;

  Future<ui.Image> decode(AssetBundle bundle, String id) async {
    final bytes = await bundle.load('$_base$id.webp');
    final codec = await ui.instantiateImageCodec(Uint8List.sublistView(bytes));
    try {
      _checked(codec.frameCount == 1);
      final image = (await codec.getNextFrame()).image;
      if (image.width != width || image.height != height) {
        image.dispose();
        throw const FormatException(
          'Character atlas and motion pack do not match',
        );
      }
      return image;
    } finally {
      codec.dispose();
    }
  }
}

final class _Model {
  _Model(TrailAnimal id, Map<String, dynamic> header, this.data)
    : sheet = _Sheet(header['sheet']),
      height = (header['height'] as num).toDouble(),
      width = (header['width'] as num).toDouble(),
      scale = (header['scale'] as num).toDouble(),
      slots = List<_Grid>.unmodifiable(
        (header['slots'] as List).map((v) => _Grid(v)),
      ),
      stride = header['stride'] as int,
      motions = Map.unmodifiable(
        (header['clips'] as Map<String, dynamic>).map((name, json) {
          final key = TrailMotion.values.byName(name);
          return MapEntry(key, MotionDefinition._(key, json));
        }),
      ) {
    _checked(header['id'] == id.name && header['format'] == 'JTA1');
    _checked(
      (header['sockets'] as List).join('/') ==
          TrailSocket.values.map((v) => v.name).join('/'),
    );
    _checked(
      width > 0 &&
          height > 0 &&
          scale > 0 &&
          slots.isNotEmpty &&
          vertexCount < 65536,
    );
    _checked(
      stride == vertexOffset + vertexCount * 2 && data.length % stride == 0,
    );
    _checked(motions[TrailMotion.idle]?.repeats == true);
    var next = 0;
    for (final clip in motions.values) {
      _checked(clip._start == next);
      next += clip.sampleCount;
    }
    _checked(next * stride == data.length);
    for (var at = 0; at < data.length; at += stride) {
      for (var j = 0; j < slots.length; j++) {
        final index = data[at + _slotOffset + j];
        _checked(index >= 0 && index <= sheet.regions.length);
      }
    }
  }

  factory _Model.read(TrailAnimal id, ByteData bytes) {
    final length = bytes.getUint32(0, Endian.little);
    final start = length + 4;
    _checked(length > 0 && length.isEven && start < bytes.lengthInBytes);
    final json = jsonDecode(
      utf8.decode(Uint8List.sublistView(bytes, 4, start)),
    );
    // Flutter targets are little-endian. Keep an aligned view into the
    // asset bundle instead of expanding thousands of poses into objects.
    final Int16List samples;
    if (Endian.host == Endian.little && bytes.offsetInBytes.isEven) {
      samples = Int16List.sublistView(bytes, start);
    } else {
      _checked(bytes.lengthInBytes.isEven);
      samples = Int16List((bytes.lengthInBytes - start) ~/ 2);
      for (var i = 0; i < samples.length; i++) {
        samples[i] = bytes.getInt16(start + 2 * i, Endian.little);
      }
    }
    return _Model(id, json, samples);
  }

  final _Sheet sheet;
  final double height, width, scale;
  final List<_Grid> slots;
  final int stride;
  final Int16List data;
  final Map<TrailMotion, MotionDefinition> motions;
  late final int vertexCount = slots.fold<int>(0, (n, grid) => n + grid.count);
  late final int vertexOffset = _slotOffset + slots.length;
}

final class _Art {
  _Art(this.model, this.image)
    : shader = ui.ImageShader(
        image,
        ui.TileMode.clamp,
        ui.TileMode.clamp,
        Float64List.fromList([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]),
        filterQuality: ui.FilterQuality.low,
      );
  final _Model model;
  final ui.Image image;
  final ui.ImageShader shader;

  static Future<_Art> load(AssetBundle bundle, TrailAnimal id) async {
    try {
      final data = await bundle.load('$_base${id.name}.jta');
      final model = _Model.read(id, data);
      final image = await model.sheet.decode(bundle, id.name);
      try {
        return _Art(model, image);
      } catch (_) {
        image.dispose();
        rethrow;
      }
    } catch (error) {
      throw CharacterAssetException(id.name, error);
    }
  }

  void dispose() {
    shader.dispose();
    image.dispose();
  }
}

final class _Entry {
  _Entry(this.pending);
  final Future<_Art> pending;
  _Art? art;
  int users = 0;
}

/// One per adventure session. Concurrent loads of the same animal share the
/// same atlas and motion pack. The last release frees both immediately.
final class CharacterLibrary {
  CharacterLibrary({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;
  final AssetBundle _bundle;
  final Map<TrailAnimal, _Entry> _entries = {};
  bool _closed = false;
  int get residentCount => _entries.length;
  int get decodedTextureBytes => _entries.values.fold(0, (sum, e) {
    final image = e.art?.image;
    return sum + (image == null ? 0 : image.width * image.height * 4);
  });
  int get motionBytes => _entries.values.fold(
    0,
    (sum, e) => sum + (e.art?.model.data.lengthInBytes ?? 0),
  );

  Future<_Art> _acquire(TrailAnimal id) async {
    if (_closed) throw StateError('Character library is closed');
    final entry = _entries.putIfAbsent(
      id,
      () => _Entry(_Art.load(_bundle, id)),
    );
    entry.users++;
    try {
      final art = entry.art = await entry.pending;
      if (_closed) throw StateError('Character library closed while loading');
      return art;
    } catch (_) {
      _release(id);
      rethrow;
    }
  }

  void _release(TrailAnimal id) {
    final entry = _entries[id]!;
    if (--entry.users == 0) {
      _entries.remove(id);
      entry.art?.dispose();
    }
  }

  /// Reject new work, including outstanding loads. Mounted actors retain
  /// their lease until onRemove, so an in-flight frame stays valid.
  void close() {
    _closed = true;
  }
}
