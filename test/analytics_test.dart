import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:balon_patlat/analytics.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    Analytics.reset();
    SharedPreferences.setMockInitialValues({});
  });

  List<String> names() => [for (final e in Analytics.pending) e['name'] as String];

  test('açılışta oturum olayı kuyruğa girer', () async {
    await Analytics.init();
    expect(names(), ['session_start']);
    final e = Analytics.pending.first;
    expect(e['day'], Analytics.dayKey(DateTime.now()));
    expect((e['props'] as Map)['days_since_install'], 0);
  });

  test('gönderici yokken olaylar telefonda saklanır, açılışta geri gelir', () async {
    await Analytics.init();
    Analytics.log('level_start', level: 3);
    Analytics.reset();
    await Analytics.init();
    expect(names(), ['session_start', 'level_start', 'session_start']);
  });

  test('gönderilince kuyruk boşalır; hata olursa olaylar kalır', () async {
    await Analytics.init();
    Analytics.log('level_start', level: 1);
    var fail = true;
    final sent = <Map<String, dynamic>>[];
    Future<void> sender(List<Map<String, dynamic>> rows) async {
      if (fail) throw Exception('çevrimdışı');
      sent.addAll(rows);
    }

    Analytics.setSender(sender);
    await Analytics.flush();
    expect(Analytics.pending, hasLength(2));
    fail = false;
    await Analytics.flush();
    expect(Analytics.pending, isEmpty);
    expect(sent.map((e) => e['name']), ['session_start', 'level_start']);
  });

  test('kuyruk sınırı aşılınca en eskiler atılır', () async {
    await Analytics.init();
    for (var i = 0; i < Analytics.maxQueue + 20; i++) {
      Analytics.log('level_start', level: i);
    }
    expect(Analytics.pending, hasLength(Analytics.maxQueue));
    expect(Analytics.pending.last['level'], Analytics.maxQueue + 19);
  });

  test('uzun arka plandan dönüş yeni oturumdur, kısası değil', () async {
    await Analytics.init();
    Analytics.simulateBackground(const Duration(minutes: 5));
    expect(names(), ['session_start']);
    Analytics.simulateBackground(const Duration(minutes: 45));
    expect(names(), ['session_start', 'session_start']);
  });

  test('bölüm denemesi tek sonuçla kapanır', () async {
    await Analytics.init();
    final run = LevelRun(7, 'level')..start();
    run.lose(movesUsed: 20, score: 900, reason: 'moves');
    run.continued('ad');
    run.win(movesUsed: 24, score: 1500, stars: 2);
    run.quit(movesUsed: 24, score: 1500); // kazandıktan sonra çıkış sayılmaz
    expect(names(), [
      'session_start',
      'level_start',
      'level_lose',
      'level_continue',
      'level_win',
    ]);
    final win = Analytics.pending.last;
    expect(win['level'], 7);
    expect((win['props'] as Map)['losses'], 1);
    expect((win['props'] as Map)['stars'], 2);
  });

  test('kazanmadan çıkış "bıraktı" sayılır', () async {
    await Analytics.init();
    LevelRun(12, 'level')
      ..start()
      ..quit(movesUsed: 4, score: 200);
    expect(names().last, 'level_quit');
  });
}
