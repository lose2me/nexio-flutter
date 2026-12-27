part of 'soft_glass.dart';

/// Three views of the same static wallpaper, shared by every card. The two
/// adjacent levels preserve continuous blur. The last drives the broad tint.
class _GlassPyramid {
  _GlassPyramid(this.program, this.images, this.aspect, this.blend);
  final ui.FragmentProgram program;
  final List<ui.Image> images;
  final double aspect, blend;
  static const maxEdge = 1024;
  static const _last = 6;

  static final programs = _load();
  static Future<({ui.FragmentProgram step, ui.FragmentProgram card})?>
  _load() async {
    try {
      final (step, card) = await (
        _programFromAsset('downsample.frag'),
        _programFromAsset('card.frag'),
      ).wait;
      return (step: step, card: card);
    } catch (error) {
      debugPrint('SoftGlass: using single-layer blur ($error)');
      return null;
    }
  }

  static double _level(double radius) {
    if (radius <= 1) return 0;
    // The first octave has an effective sigma of three base texels.
    if (radius < 3) return radius / 3;
    return math.min(_last.toDouble(), 1 + math.log(radius / 3) / math.ln2);
  }

  factory _GlassPyramid.build(
    ui.Image source,
    double radius,
    ({ui.FragmentProgram step, ui.FragmentProgram card}) programs,
  ) {
    final level = _level(radius);
    final chain = [source];
    try {
      while (chain.length <= _last) {
        chain.add(_halve(chain.last, programs.step));
      }
      // Clones share the GPU image. Each slot owns a handle even when the
      // requested radius falls exactly on a level or reaches the coarsest.
      return _GlassPyramid(
        programs.card,
        [
          for (final i in [level.floor(), level.ceil(), _last])
            chain[i].clone(),
        ],
        source.width / source.height,
        level % 1,
      );
    } finally {
      for (final image in chain.skip(1)) {
        image.dispose();
      }
    }
  }

  static ui.Image _halve(ui.Image input, ui.FragmentProgram program) {
    final w = math.max(1, input.width ~/ 2);
    final h = math.max(1, input.height ~/ 2);
    final shader = program.fragmentShader()
      ..setFloat(0, input.width.toDouble())
      ..setFloat(1, input.height.toDouble())
      ..setImageSampler(0, input, filterQuality: FilterQuality.low);
    final recorder = ui.PictureRecorder();
    Canvas(recorder).drawRect(
      Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
      Paint()..shader = shader,
    );
    final picture = recorder.endRecording();
    try {
      // Keep the chain on the raster thread without a CPU readback between levels.
      return picture.toImageSync(w, h);
    } finally {
      picture.dispose();
      shader.dispose();
    }
  }

  void bind(ui.FragmentShader shader) {
    for (var i = 0; i < images.length; i++) {
      final image = images[i];
      // SoftGlass uses the level's width scale for both axes. Odd bitmap
      // dimensions lose a row or column when halved.
      shader
        ..setImageSampler(i, image, filterQuality: FilterQuality.low)
        ..setFloat(16 + i, image.width / image.height / aspect);
    }
  }

  void dispose() {
    for (final image in images) {
      image.dispose();
    }
  }
}
