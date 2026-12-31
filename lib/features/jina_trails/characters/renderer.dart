part of 'characters.dart';

/// Working buffers belong to a single cursor. Only the renderer mutates them.
final class _Renderer {
  _Renderer(_Art art)
    : model = art.model,
      _texture = ui.Paint()
        ..shader = art.shader
        ..isAntiAlias = false {
    final idx = <int>[];
    var v = 0;
    for (final slot in model.slots) {
      if (slot.key == 'arm') _pawStart = idx.length;
      final shade = (255 * slot.shade).round();
      _colors.fillRange(v, v + slot.count, 0xff000000 | shade * 0x010101);
      for (int y = 0; y < slot.ny; y++) {
        for (int x = 0; x < slot.nx; x++) {
          final a = v + (slot.nx + 1) * y + x;
          final b = a + slot.nx + 1;
          idx.addAll([a, a + 1, b, b, a + 1, b + 1]);
        }
      }
      v += slot.count;
    }
    _indices = Uint16List.fromList(idx);
  }
  final _Model model;
  final ui.Paint _texture;
  final _shade = ui.Gradient.radial(
    ui.Offset.zero,
    1,
    const [ui.Color(0x583d281f), ui.Color(0x333e2a23), ui.Color(0x003e2a23)],
    const [0.0, 0.55, 1.0],
  );
  late final _shadow = ui.Paint()..shader = _shade;
  late final _colors = Int32List(model.vertexCount);
  late final _uv = Float32List(model.vertexCount * 2);
  late final _xy = Float32List(model.vertexCount * 2);
  late final _regions = [ui.Rect.zero, ...model.sheet.regions.values];
  late final _previous = Int32List(model.slots.length)
    ..fillRange(0, model.slots.length, -1);
  late final Uint16List _indices;
  int? _pawStart;
  late final int _armIndex = model.slots.indexWhere(
    (slot) => slot.key == 'arm',
  );
  bool get hasForegroundPaw => _armIndex >= 0 && _previous[_armIndex] > 0;
  late final int _pivotSlot = model.slots.indexWhere(
    (slot) => slot.key == 'pivot',
  );
  late final int _frontCel =
      model.sheet.regions.keys.toList().indexOf('front') + 1;
  bool get showingFront =>
      _pivotSlot >= 0 && _frontCel > 0 && _previous[_pivotSlot] == _frontCel;
  final _channels = Float32List(_slotOffset);
  Float32List? _blendXY, _blendChannels;
  ui.Vertices? _body, _foreground;
  bool _dirty = true;
  bool _split = false;

  ui.Offset get travel => ui.Offset(_channels[0], _channels[1]);
  int get contacts => _channels[5].round();
  ui.Offset socket(TrailSocket joint) {
    final i = _prefix + joint.index * 2;
    return ui.Offset(_channels[i], _channels[i + 1]);
  }

  void beginBlend() {
    (_blendXY ??= Float32List(_xy.length)).setAll(0, _xy);
    (_blendChannels ??= Float32List(_channels.length)).setAll(0, _channels);
  }

  void _uvFor(int vertex, _Grid grid, int id) {
    final rect = _regions[id];
    var i = vertex * 2;
    for (var y = 0; y <= grid.ny; y++) {
      for (var x = 0; x <= grid.nx; x++) {
        _uv[i++] = rect.left + rect.width * x / grid.nx;
        _uv[i++] = rect.top + rect.height * y / grid.ny;
      }
    }
  }

  void sample(MotionDefinition clip, double fraction, {double blend = 1}) {
    final data = model.data;
    final at = clip._steps * fraction;
    final a = (clip._start + at.floor()) * model.stride;
    final b = (clip._start + at.ceil()) * model.stride;
    final mix = at - at.floor();
    // Never present the reverse half of a turn before its facing signal.
    final beforeFace =
        clip.motion.turns && fraction < 0.5 && at.ceil() >= clip._steps / 2;
    final selected = mix < 0.5 || beforeFace ? a : b;
    for (var i = 0; i < _slotOffset; i++) {
      // The drawing reverses in x at the cue. Its vertical arc continues.
      final weight = beforeFace && i >= _prefix && i.isEven ? 0.0 : mix;
      final value = (data[a + i] + weight * (data[b + i] - data[a + i])) / 16;
      if (i == 5) {
        // Between keys only report support shared by the two frames.
        _channels[i] =
            (mix < 1e-6 || mix > 1 - 1e-6
                    ? data[selected + i]
                    : data[a + i] & data[b + i])
                .toDouble();
      } else if (blend < 1 && i >= 2) {
        // The old pose was sampled in the departing root's coordinates.
        // Convert to the new origin before blending so loaded feet stay put.
        final delta = i >= _prefix || i == 2 ? _channels[i % 2] : 0.0;
        _channels[i] =
            (_blendChannels![i] - delta) * (1 - blend) + value * blend;
      } else {
        _channels[i] = value;
      }
    }
    var vertex = 0;
    for (var i = 0; i < model.slots.length; i++) {
      final grid = model.slots[i];
      final cel = data[selected + _slotOffset + i];
      if (_previous[i] != cel) {
        _uvFor(vertex, grid, cel);
        _previous[i] = cel;
      }
      // A cel appearing out of an empty slot must never scale up from
      // (0,0). Turning drawings are held across the change of facing.
      final fromCel = data[a + _slotOffset + i];
      final toCel = data[b + _slotOffset + i];
      final hold =
          (grid.key == 'pivot' && fromCel != toCel) ||
          fromCel == 0 ||
          toCel == 0;
      final holdPivotX = beforeFace && grid.key == 'pivot';
      final start = model.vertexOffset + vertex * 2;
      final left = (hold ? selected : a) + start,
          right = (hold ? selected : b) + start;
      for (int j = 0, k = vertex * 2; j < grid.count * 2; j++, k++) {
        final weight = holdPivotX && j.isEven ? 0.0 : mix;
        final v =
            (data[left + j] + weight * (data[right + j] - data[left + j])) / 16;
        _xy[k] = blend < 1 && grid.key != 'eye' && grid.key != 'lip'
            ? (_blendXY![k] - _channels[k % 2]) * (1 - blend) + v * blend
            : v;
      }
      vertex += grid.count;
    }
    _dirty = true;
  }

  ui.Vertices _mesh(Uint16List indices) => ui.Vertices.raw(
    ui.VertexMode.triangles,
    _xy,
    textureCoordinates: _uv,
    colors: _colors,
    indices: indices,
  );

  void paint(
    ui.Canvas canvas, {
    required bool shadow,
    void Function()? betweenPaws,
  }) {
    if (shadow) {
      final clearance = math.max(0.0, _channels[4]) / model.height;
      final size = _channels[3] * (1 - math.min(0.4, clearance * 0.68));
      canvas.save();
      canvas.translate(_channels[2], -model.height * 0.009);
      canvas.scale(size / 2, size * 0.069);
      _shadow.color = ui.Color.fromARGB(
        (255 / (1 + clearance * 3)).round(),
        255,
        255,
        255,
      );
      canvas.drawCircle(ui.Offset.zero, 1, _shadow);
      canvas.restore();
    }
    final split = betweenPaws != null && _pawStart != null;
    if (_dirty || split != _split) {
      _body?.dispose();
      _foreground?.dispose();
      _body = _mesh(
        split ? Uint16List.sublistView(_indices, 0, _pawStart!) : _indices,
      );
      _foreground = split
          ? _mesh(Uint16List.sublistView(_indices, _pawStart!))
          : null;
      _split = split;
      _dirty = false;
    }
    canvas.drawVertices(_body!, ui.BlendMode.modulate, _texture);
    betweenPaws?.call();
    if (split) {
      canvas.drawVertices(_foreground!, ui.BlendMode.modulate, _texture);
    }
  }

  void dispose() {
    _shade.dispose();
    _body?.dispose();
    _foreground?.dispose();
  }
}
