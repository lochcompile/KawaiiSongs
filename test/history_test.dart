import 'package:flutter_test/flutter_test.dart';
import 'package:kawaii_songs/models/song.dart';
import 'package:kawaii_songs/services/history_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

Song yt(String id, String title, String artist) =>
    Song.online(videoId: id, title: title, artist: artist);

void main() {
  late SharedPreferences prefs;
  var now = DateTime(2026, 12, 1, 12);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    now = DateTime(2026, 12, 1, 12);
  });

  HistoryService make() => HistoryService(prefs, clock: () => now);

  test('conta tocadas, ouvidas até o fim e puladas', () {
    final h = make();
    final s = yt('a', 'Fofura', 'Banda');
    const total = Duration(minutes: 3);

    h.recordStart(s);
    h.recordEnd(s, const Duration(minutes: 2), total); // 66%: até o fim
    h.recordStart(s);
    h.recordEnd(s, const Duration(seconds: 10), total); // pulou
    h.recordStart(s);
    h.recordEnd(s, const Duration(seconds: 60), total); // meio: nada

    final st = h.statFor(s)!;
    expect(st.plays, 3);
    expect(st.completes, 1);
    expect(st.skips, 1);
  });

  test('buscas juntam repetidas, guardam o que tocou e sobrevivem', () {
    final h = make();
    final s = yt('a', 'Fofura', 'Banda');
    h.recordSearch('Lo-fi');
    now = now.add(const Duration(hours: 1));
    h.recordSearch('lo-fi', picked: s);
    h.recordSearch('   ');
    now = now.add(const Duration(hours: 1));
    h.recordSearch('anime');

    expect(h.searches.map((e) => e.query), ['anime', 'Lo-fi']);
    final lofi = h.searches.last;
    expect(lofi.count, 2);
    expect(lofi.picks, [s.id]);

    final again = make();
    expect(again.searches.length, 2);
    again.removeSearch('anime');
    expect(again.searches.map((e) => e.query), ['Lo-fi']);
  });

  test('recentes, "não curti" e apagar tudo', () {
    final h = make();
    final a = yt('a', 'Um', 'X');
    final b = yt('b', 'Dois', 'Y');
    h.recordStart(a);
    now = now.add(const Duration(minutes: 5));
    h.recordStart(b);
    expect(h.recent.map((e) => e.song), [b, a]);

    h.dismiss(a, 'x');
    h.dismiss(b, 'x');
    expect(h.dismissed, {a.id, b.id});
    expect(h.dislikedArtists, {'x': 2});

    h.markShown([a, a]);
    expect(h.timesShown(a), 2);
    h.recordStart(a); // tocou: não conta mais como "só mostrada"
    expect(h.timesShown(a), 0);

    final v = h.version;
    h.clear();
    expect(h.isEmpty, isTrue);
    expect(h.dismissed, isEmpty);
    expect(h.version, greaterThan(v));
    expect(make().isEmpty, isTrue);
  });
}
