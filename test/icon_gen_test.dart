// Uygulama ikonunu üretir: maskot Pıtır balonların arasında (1.20.0).
// Çalıştırma: flutter test test/icon_gen_test.dart --dart-define=ICON=1
// Çıktı: build/icon/{full,foreground,background,play_store_512}.png
// Android mipmap'lerine dağıtmak: python tool/icon_mipmaps.py
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:balon_patlat/story.dart';
import 'package:balon_patlat/theme.dart';
import 'package:balon_patlat/wardrobe.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const S = 1024.0;
const _ruby = Color(0xFFFF2E63);
const _cyan = Color(0xFF00D8F5);
const _gold = Color(0xFFFFB800);
const _green = Color(0xFF10E56A);

Path star(Offset c, double r1, double r2, int n, [double rot = 0]) {
  final p = Path();
  for (var i = 0; i < n * 2; i++) {
    final r = i.isEven ? r1 : r2;
    final a = rot + i * pi / n - pi / 2;
    final o = c + Offset(cos(a), sin(a)) * r;
    i == 0 ? p.moveTo(o.dx, o.dy) : p.lineTo(o.dx, o.dy);
  }
  return p..close();
}

void sparkle(Canvas c, Offset o, double r, [double a = 1]) {
  c.drawPath(
    star(o, r, r * 0.22, 4),
    Paint()..color = Colors.white.withValues(alpha: a),
  );
}

/// Gerçek balon (oval, düğüm, ip) — parlak.
void balloon(
  Canvas c,
  Offset ctr,
  double w,
  Color col, {
  double tilt = 0,
  bool string = true,
}) {
  c.save();
  c.translate(ctr.dx, ctr.dy);
  c.rotate(tilt);
  final h = w * 1.18;
  final p =
      Path()
        ..moveTo(0, -h / 2)
        ..cubicTo(w * 0.56, -h / 2, w * 0.6, h * 0.12, 0, h / 2)
        ..cubicTo(-w * 0.6, h * 0.12, -w * 0.56, -h / 2, 0, -h / 2)
        ..close();
  final rect = Rect.fromCenter(center: Offset.zero, width: w, height: h);
  c.drawPath(
    p,
    Paint()
      ..color = col.withValues(alpha: 0.5)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * 0.12),
  );
  if (string) {
    final s = Path()..moveTo(0, h / 2 + w * 0.06);
    s.cubicTo(w * 0.18, h * 0.7, -w * 0.18, h * 0.85, w * 0.05, h * 1.05);
    c.drawPath(
      s,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.025
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: 0.7),
    );
  }
  c.drawPath(
    p,
    Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.35, -0.45),
        radius: 1.0,
        colors: [
          Color.lerp(col, Colors.white, 0.55)!,
          col,
          Color.lerp(col, Colors.black, 0.45)!,
        ],
        stops: const [0, 0.45, 1],
      ).createShader(rect),
  );
  // düğüm
  final k =
      Path()
        ..moveTo(-w * 0.07, h / 2 + w * 0.07)
        ..lineTo(w * 0.07, h / 2 + w * 0.07)
        ..lineTo(0, h / 2 - w * 0.02)
        ..close();
  c.drawPath(k, Paint()..color = Color.lerp(col, Colors.black, 0.3)!);
  // parlamalar
  c.save();
  c.rotate(-0.5);
  c.drawOval(
    Rect.fromCenter(
      center: Offset(-w * 0.05, -h * 0.3),
      width: w * 0.16,
      height: w * 0.32,
    ),
    Paint()..color = Colors.white.withValues(alpha: 0.8),
  );
  c.restore();
  c.drawCircle(
    Offset(-w * 0.27, -h * 0.05),
    w * 0.035,
    Paint()..color = Colors.white.withValues(alpha: 0.6),
  );
  // kenar ışığı
  c.drawPath(
    p,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.012
      ..color = Colors.white.withValues(alpha: 0.18),
  );
  c.restore();
}

/// Arka plan: mor ışıltılı gradyan ve yumuşak renkli ışık lekeleri.
void _background(Canvas c) {
  const rect = Rect.fromLTWH(0, 0, S, S);
  c.drawRect(
    rect,
    Paint()
      ..shader = const RadialGradient(
        center: Alignment(0, -0.15),
        radius: 0.95,
        colors: [Color(0xFF7A35E8), Color(0xFF2A1270), Color(0xFF0E0628)],
        stops: [0, 0.6, 1],
      ).createShader(rect),
  );
  for (final (x, y, r, col) in [
    (0.15, 0.25, 0.07, _cyan),
    (0.86, 0.78, 0.09, _gold),
    (0.12, 0.85, 0.06, _green),
  ]) {
    c.drawCircle(
      Offset(S * x, S * y),
      S * r,
      Paint()
        ..color = col.withValues(alpha: 0.22)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, S * r * 0.5),
    );
  }
}

/// Ön plan: kırmızı balon, iki küçük oyun balonu, neşeli Pıtır, parıltılar.
/// [k] ölçek (uyarlanabilir ikonun güvenli alanı için küçültülür).
void _scene(Canvas c, {double k = 1}) {
  c.save();
  c.translate(S / 2, S / 2);
  c.scale(k);
  c.translate(-S / 2, -S / 2);
  balloon(
    c,
    const Offset(S * 0.64, S * 0.34),
    S * 0.4,
    _ruby,
    tilt: 0.18,
    string: false,
  );
  drawBubble(c, const Offset(S * 0.26, S * 0.3), S * 0.085, _cyan);
  drawBubble(c, const Offset(S * 0.82, S * 0.66), S * 0.06, _gold);
  drawPitir(
    c,
    const Offset(S * 0.43, S * 0.66),
    S * 0.24,
    Mood.cheer,
    0.17,
    look: const PitirLook(),
  );
  sparkle(c, const Offset(S * 0.85, S * 0.14), S * 0.035);
  sparkle(c, const Offset(S * 0.15, S * 0.55), S * 0.025, 0.8);
  c.restore();
}

Future<void> _save(
  String path,
  void Function(Canvas) draw, [
  int px = 1024,
]) async {
  final rec = ui.PictureRecorder();
  final canvas = Canvas(rec);
  canvas.scale(px / S);
  draw(canvas);
  final img = await rec.endRecording().toImage(px, px);
  final data = await img.toByteData(format: ui.ImageByteFormat.png);
  File(path)
    ..createSync(recursive: true)
    ..writeAsBytesSync(data!.buffer.asUint8List());
}

void main() {
  test('ikon üret', () async {
    if (const String.fromEnvironment('ICON').isEmpty) return;
    void full(Canvas c) {
      _background(c);
      _scene(c);
    }

    await _save('build/icon/full.png', full);
    await _save('build/icon/play_store_512.png', full, 512);
    // uyarlanabilir ikon: 108dp'nin ortadaki 66dp çaplı dairesi güvenli alan;
    // en dıştaki parça (balonun tepesi) bu dairenin içinde kalsın
    await _save('build/icon/foreground.png', (c) => _scene(c, k: 0.74));
    await _save('build/icon/background.png', _background);
  });
}
