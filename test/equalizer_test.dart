import 'package:flutter_test/flutter_test.dart';
import 'package:kawaii_songs/services/audio_backend.dart';
import 'package:kawaii_songs/services/equalizer_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes.dart';

void main() {
  late SharedPreferences prefs;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  test('curvas prontas ligam os pontos em escala log', () {
    final bass = EqPreset.all.firstWhere((p) => p.id == 'bass');
    expect(bass.gainAt(60), 6);
    expect(bass.gainAt(20), 6); // antes do primeiro ponto
    expect(bass.gainAt(230), 4);
    final mid = bass.gainAt(sqrtOf(60 * 230));
    expect(mid, closeTo(5, 0.01));
  });

  test('sem equalizador (Windows) avisa que não tem', () {
    final eq = EqualizerService(prefs, null);
    expect(eq.supported, isFalse);
    eq.usePreset('bass'); // não quebra
    expect(eq.preset, 'bass');
  });

  test('aplica no tocador quando ele fica pronto e guarda a escolha', () async {
    final control = FakeEqualizer();
    final eq = EqualizerService(prefs, control);
    eq.usePreset('bass');
    await settle();
    expect(control.gains, isEmpty, reason: 'ainda não estava pronto');

    control.ready.complete();
    await settle();
    await settle();
    expect(eq.ready, isTrue);
    expect(control.enabled, isTrue);
    expect(control.gains[0], 6);

    eq.setGain(4, 40); // passa do limite
    await settle();
    expect(eq.preset, EqPreset.custom);
    expect(eq.gains[4], 15);
    expect(control.gains[4], 15);

    eq.setEnabled(false);
    await settle();
    expect(control.enabled, isFalse);
    expect(control.gains.values, everyElement(0));

    final again = EqualizerService(prefs, null);
    expect(again.enabled, isFalse);
    expect(again.preset, EqPreset.custom);
    expect(again.gains[4], 15);
  });

  test('aparelho com outras faixas recebe a curva certa', () async {
    final control = FakeEqualizer(const [
      EqBand(100),
      EqBand(1000),
      EqBand(10000),
    ]);
    final eq = EqualizerService(prefs, control);
    eq.usePreset('vocal');
    control.ready.complete();
    await settle();
    await settle();
    expect(eq.bands.length, 3);
    expect(eq.gains.length, 3);
    expect(eq.gains[1], greaterThan(2.5));
  });
}

double sqrtOf(double x) {
  var r = x;
  for (var i = 0; i < 40; i++) {
    r = (r + x / r) / 2;
  }
  return r;
}
