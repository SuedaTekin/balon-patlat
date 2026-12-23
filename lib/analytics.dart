import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'progress.dart';
import 'settings.dart' show appVersion;

/// Bir olayı sunucuya gönderen işlev (testlerde değiştirilir).
typedef EventSender = Future<void> Function(List<Map<String, dynamic>> rows);

/// Oyun içi ölçüm: oturum ve bölüm olayları.
///
/// Olaylar önce telefonda biriktirilir (internet yoksa kaybolmaz), sonra
/// toplu olarak Supabase'deki `analytics_events` tablosuna yazılır.
/// Kişisel bilgi gönderilmez: yalnızca misafir/hesap kimliği, olay adı,
/// bölüm numarası ve birkaç sayı.
///
/// Raporlar `supabase/schema.sql` içindeki `analytics_*` görünümlerindedir
/// (ertesi gün dönüş oranı, bölüm bazında bırakma).
class Analytics {
  /// Gönderilmeyi bekleyen en çok olay; fazlası en eskiden atılır.
  static const maxQueue = 500;

  /// Bir seferde gönderilen olay sayısı.
  static const batchSize = 100;

  /// Uygulama bu kadar arka planda kalırsa dönüşte yeni oturum sayılır.
  static const sessionGap = Duration(minutes: 30);

  static const _key = 'analytics_queue';
  static const _installKey = 'analytics_install_day';

  static SharedPreferences? _prefs;
  static final List<Map<String, dynamic>> _queue = [];
  static EventSender? _send;
  static bool _flushing = false;
  static Timer? _timer;
  static DateTime? _pausedAt;
  static String? installDay;

  /// Testler için: bekleyen olaylar.
  @visibleForTesting
  static List<Map<String, dynamic>> get pending => List.unmodifiable(_queue);

  /// Telefondaki kuyruğu yükler ve oturumu başlatır.
  static Future<void> init({EventSender? sender}) async {
    _send = sender;
    final p = _prefs = await SharedPreferences.getInstance();
    _queue.clear();
    final raw = p.getString(_key);
    if (raw != null) {
      try {
        for (final e in jsonDecode(raw) as List) {
          _queue.add(Map<String, dynamic>.from(e as Map));
        }
      } catch (_) {
        // bozuk kuyruk: at, yeniden başla
      }
    }
    installDay = p.getString(_installKey);
    if (installDay == null) {
      installDay = dayKey(DateTime.now());
      await p.setString(_installKey, installDay!);
    }
    _sessionStart();
    WidgetsBinding.instance.addObserver(_Lifecycle());
  }

  /// Sunucu bağlanınca çağrılır; bekleyenleri gönderir.
  static void setSender(EventSender sender) {
    _send = sender;
    unawaited(flush());
  }

  /// Cihazın yerel günü, ör. 2026-12-23.
  static String dayKey(DateTime t) =>
      '${t.year.toString().padLeft(4, '0')}-'
      '${t.month.toString().padLeft(2, '0')}-'
      '${t.day.toString().padLeft(2, '0')}';

  static void _sessionStart() {
    log(
      'session_start',
      props: {
        'version': appVersion,
        'install_day': installDay,
        'unlocked': Progress.unlocked,
        'days_since_install':
            DateTime.now()
                .difference(DateTime.parse(installDay ?? dayKey(DateTime.now())))
                .inDays,
      },
    );
  }

  /// Bir olay kaydeder. [level] bölüm numarası (bölüm dışı olaylarda yok).
  static void log(String name, {int? level, Map<String, Object?>? props}) {
    final now = DateTime.now();
    _queue.add({
      'name': name,
      if (level != null) 'level': level,
      'props': {...?props},
      'day': dayKey(now),
      'client_ts': now.toUtc().toIso8601String(),
    });
    if (_queue.length > maxQueue) {
      _queue.removeRange(0, _queue.length - maxQueue);
    }
    _persist();
    // olaylar birkaç saniye biriktirilip birlikte gönderilir; sunucu yoksa
    // bağlanınca (setSender) gönderilir
    if (_send == null) return;
    _timer ??= Timer(const Duration(seconds: 10), () {
      _timer = null;
      unawaited(flush());
    });
  }

  static void _persist() {
    _prefs?.setString(_key, jsonEncode(_queue));
  }

  /// Bekleyen olayları gönderir; hata olursa kuyrukta kalır.
  static Future<void> flush() async {
    final send = _send;
    if (send == null || _flushing || _queue.isEmpty) return;
    _flushing = true;
    try {
      while (_queue.isNotEmpty) {
        final n = _queue.length < batchSize ? _queue.length : batchSize;
        final batch = _queue.sublist(0, n);
        await send(batch);
        _queue.removeRange(0, n);
        _persist();
      }
    } catch (e) {
      debugPrint('Ölçüm gönderilemedi: $e');
    } finally {
      _flushing = false;
    }
  }

  static void _onPause() {
    _pausedAt = DateTime.now();
    unawaited(flush());
  }

  static void _onResume() {
    final at = _pausedAt;
    _pausedAt = null;
    if (at != null && DateTime.now().difference(at) >= sessionGap) {
      _sessionStart();
    }
  }

  /// Testler için: durumu sıfırlar.
  @visibleForTesting
  static void reset() {
    _queue.clear();
    _send = null;
    _timer?.cancel();
    _timer = null;
    _flushing = false;
    _pausedAt = null;
  }

  @visibleForTesting
  static void simulateBackground(Duration d) {
    _pausedAt = DateTime.now().subtract(d);
    _onResume();
  }
}

class _Lifecycle extends WidgetsBindingObserver {
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) Analytics._onPause();
    if (state == AppLifecycleState.resumed) Analytics._onResume();
  }
}

/// Bir bölüm denemesinin ölçümü: başla, sonra tek bir sonuç
/// (kazandı / kaybetti / bıraktı).
class LevelRun {
  LevelRun(this.level, this.mode);

  /// Bölüm numarası (sonsuz modda 0).
  final int level;

  /// 'level', 'daily' ya da 'endless'.
  final String mode;

  final _watch = Stopwatch();
  bool _open = false;
  int _losses = 0;

  bool get open => _open;

  void start() {
    _open = true;
    _losses = 0;
    _watch
      ..reset()
      ..start();
    Analytics.log('level_start', level: level, props: {'mode': mode});
  }

  Map<String, Object?> _base(int movesUsed, int score) => {
    'mode': mode,
    'moves_used': movesUsed,
    'score': score,
    'secs': _watch.elapsed.inSeconds,
    'losses': _losses,
  };

  void win({required int movesUsed, required int score, required int stars}) {
    if (!_open) return;
    _open = false;
    Analytics.log(
      'level_win',
      level: level,
      props: {..._base(movesUsed, score), 'stars': stars},
    );
  }

  /// Hamle bitti ya da balonlar çizgiye indi. Reklamla devam edilebilir,
  /// bu yüzden deneme açık kalır.
  void lose({
    required int movesUsed,
    required int score,
    required String reason,
  }) {
    if (!_open) return;
    _losses++;
    Analytics.log(
      'level_lose',
      level: level,
      props: {..._base(movesUsed, score), 'reason': reason},
    );
  }

  /// Oyuncu reklam izleyip devam etti.
  void continued(String how) {
    if (!_open) return;
    Analytics.log('level_continue', level: level, props: {'mode': mode, 'how': how});
  }

  /// Deneme kazanılmadan bitti (çıkış, yeniden başlama).
  void quit({required int movesUsed, required int score}) {
    if (!_open) return;
    _open = false;
    Analytics.log(
      'level_quit',
      level: level,
      props: _base(movesUsed, score),
    );
  }
}
