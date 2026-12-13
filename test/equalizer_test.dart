import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kawaii_songs/services/audio_backend.dart';
import 'package:kawaii_songs/services/equalizer_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late SharedPreferences prefs;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    _prefs = prefs;
  });
  group('Android', nativeTests);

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

void nativeTests() {
  const channel = MethodChannel('app.kawaiisongs/equalizer');
  late List<MethodCall> calls;
  late bool refuse;

  setUp(() {
    calls = [];
    refuse = false;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          if (refuse) {
            throw PlatformException(code: 'equalizer', message: 'Error -3');
          }
          if (call.method == 'attach') {
            return {
              'bands': [60.0, 230.0, 910.0, 3600.0, 14000.0],
              'minDb': -15.0,
              'maxDb': 15.0,
            };
          }
          return null;
        });
  });
  tearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null),
  );

  test('equalizador do Android espera a sessão de áudio e aplica', () async {
    final sessions = StreamController<int?>();
    final eq = EqualizerService(prefs(), NativeEqualizer(sessions.stream));
    eq.usePreset('bass');
    await Future<void>.delayed(Duration.zero);
    expect(calls, isEmpty, reason: 'ainda sem sessão de áudio');

    sessions
      ..add(null)
      ..add(42);
    for (var i = 0; i < 5; i++) {
      await Future<void>.delayed(Duration.zero);
    }
    expect(eq.ready, isTrue);
    expect(calls.first.method, 'attach');
    expect(calls.first.arguments, {'session': 42});
    expect(calls.where((c) => c.method == 'setGain').first.arguments, {
      'band': 0,
      'db': 6.0,
    });
    expect(calls.where((c) => c.method == 'setEnabled').last.arguments, {
      'enabled': true,
    });

    // Sessão nova: liga de novo nela.
    sessions.add(77);
    await Future<void>.delayed(Duration.zero);
    expect(calls.last.method, 'attach');
    expect(calls.last.arguments, {'session': 77});
    await sessions.close();
  });

  test('celular que não deixa: mostra que não tem e não quebra', () async {
    refuse = true;
    final eq = EqualizerService(prefs(), NativeEqualizer(Stream.value(42)));
    for (var i = 0; i < 5; i++) {
      await Future<void>.delayed(Duration.zero);
    }
    expect(eq.failed, isTrue);
    expect(eq.supported, isFalse);
    eq.usePreset('pop'); // não quebra
  });
}

late SharedPreferences _prefs;
SharedPreferences prefs() => _prefs;

double sqrtOf(double x) {
  var r = x;
  for (var i = 0; i < 40; i++) {
    r = (r + x / r) / 2;
  }
  return r;
}
