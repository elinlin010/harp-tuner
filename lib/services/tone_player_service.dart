import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// Plays a plucked-harp reference tone for a given frequency.
///
/// The tone is synthesised (see [_generateTone]) and cached per frequency.
class TonePlayerService {
  AudioPlayer? _player;

  // Cache of precomputed WAV bytes keyed by frequency.
  // Avoids re-running the expensive synthesis isolate on every tap.
  final Map<double, Uint8List> _cache = {};

  // Track in-flight compute futures so duplicate requests don't double-compute.
  final Map<double, Future<Uint8List>> _pending = {};

  // Limit concurrent isolate launches during precompute. Each synthesis call
  // allocates ~9 MB peak (jitter tables + PCM buffers). Launching all 47 pedal-
  // harp strings simultaneously would spike to ~420 MB — enough to OOM on
  // constrained Android devices. Process at most 4 strings in parallel.
  static const _maxConcurrent = 4;
  int _runningComputes = 0;
  final _precomputeQueue = <double>[];

  /// Kick off background computation for a set of frequencies so they are
  /// cached before the user taps them.  Safe to call multiple times.
  void precompute(List<double> frequencies) {
    for (final hz in frequencies) {
      if (!_cache.containsKey(hz) && !_pending.containsKey(hz)) {
        _precomputeQueue.add(hz);
      }
    }
    _drainPrecomputeQueue();
  }

  void _drainPrecomputeQueue() {
    while (_runningComputes < _maxConcurrent && _precomputeQueue.isNotEmpty) {
      final hz = _precomputeQueue.removeAt(0);
      if (_cache.containsKey(hz) || _pending.containsKey(hz)) {
        continue; // already handled — pick next
      }
      _runningComputes++;
      _getBytes(hz).whenComplete(() {
        _runningComputes--;
        _drainPrecomputeQueue();
      }).ignore();
    }
  }

  Future<Uint8List> _getBytes(double hz) {
    if (_cache.containsKey(hz)) return Future.value(_cache[hz]!);
    // Join an in-flight compute if one exists, otherwise start a new one.
    return _pending[hz] ??= compute(_generateTone, hz).then((bytes) {
      _cache[hz] = bytes;
      _pending.remove(hz);
      return bytes;
    }).catchError((e) {
      _pending.remove(hz);
      throw e;
    });
  }

  // ── Playback source ─────────────────────────────────────────────────────────

  static const _wavMime = 'audio/wav';

  /// iOS and macOS play each tone from a `.wav` file this service writes.
  ///
  /// audioplayers has no in-memory source on Apple platforms: it turns a
  /// [BytesSource] into a temp file named by a hash, with no extension.
  /// AVPlayer can't tell what that file is, the item fails to load, and the
  /// tone is silent (the error only reaches a debugPrint). A `.wav` name plus
  /// the MIME type lets AVPlayer open it. Android plays bytes directly.
  @visibleForTesting
  static bool playFromFile = !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS);

  /// Where tone files go. Replaced in tests (no path_provider there).
  @visibleForTesting
  Future<Directory> Function() tempDirectory = getTemporaryDirectory;

  // Written tone files keyed by frequency (a Future, so two taps on one
  // string while it is being written share one write).
  final Map<double, Future<String>> _files = {};

  Future<Source> _sourceFor(double hz) async {
    final bytes = await _getBytes(hz);
    if (!playFromFile) return BytesSource(bytes, mimeType: _wavMime);
    var path = await _fileFor(hz, bytes);
    // iOS may clear tmp/ while the app runs; write the file again if so.
    if (!await File(path).exists()) {
      _files.remove(hz);
      path = await _fileFor(hz, bytes);
    }
    return DeviceFileSource(path, mimeType: _wavMime);
  }

  Future<String> _fileFor(double hz, Uint8List bytes) =>
      _files[hz] ??= _writeFile(hz, bytes);

  Future<String> _writeFile(double hz, Uint8List bytes) async {
    try {
      final dir = Directory('${(await tempDirectory()).path}/harpie_tones');
      await dir.create(recursive: true);
      // Hz to 0.001: a different A4 or string never reuses another's file.
      final file = File('${dir.path}/tone_${hz.toStringAsFixed(3)}.wav');
      await file.writeAsBytes(bytes, flush: true);
      return file.path;
    } catch (_) {
      _files.remove(hz); // let the next tap try again
      rethrow;
    }
  }

  /// Play a harp-like reference tone at [hz] for ~2 seconds.
  /// Stops any currently playing tone first. Throws if the tone can't be
  /// loaded or played.
  Future<void> play(double hz) async {
    _player ??= AudioPlayer();
    // Capture player locally so a concurrent dispose() can't null it between
    // the await and the final play() call.
    final player = _player!;
    _fadeGeneration++; // a fade still running must not touch this tone
    await player.stop();
    final source = await _sourceFor(hz);
    if (_player == null) return; // disposed while computing
    await player.setVolume(1);
    await player.play(source);
  }

  Future<void> stop() async {
    _fadeGeneration++;
    await _player?.stop();
  }

  int _fadeGeneration = 0;

  /// Fades the tone out over ~60 ms, then stops it. Cutting a ringing tone
  /// off mid-wave clicks and sounds unlike a harp, so the timed stops while
  /// the tuner listens use this. A [play] or [stop] meanwhile wins.
  /// Never throws: a failed fade falls back to a plain stop, so a caller
  /// that doesn't await it can't leak an uncaught error.
  Future<void> fadeOutAndStop() async {
    final player = _player;
    if (player == null) return;
    final generation = ++_fadeGeneration;
    try {
      for (final v in const [0.6, 0.35, 0.15, 0.05]) {
        await player.setVolume(v);
        await Future<void>.delayed(const Duration(milliseconds: 15));
        if (generation != _fadeGeneration) return;
      }
      await player.stop();
      await player.setVolume(1);
    } catch (e) {
      debugPrint('TonePlayerService: fade failed, stopping: $e');
      if (generation != _fadeGeneration || _player == null) return;
      try {
        await player.stop();
      } catch (_) {}
    }
  }

  void dispose() {
    _fadeGeneration++;
    _player?.dispose();
    _player = null;
  }

  // ── Synthesis ───────────────────────────────────────────────────────────────

  static const _sampleRate = 44100;
  static const _numSamples = _sampleRate * 2; // 2 seconds

  /// Synthesises a plucked harp string at [hz] as 16-bit mono WAV.
  ///
  /// A modal model of the string, its pluck and the harp's body:
  ///
  /// 1. **Harmonic partials, exact pitch.** Partial n sits at n × [hz] with
  ///    only a trace of stiffness (nylon and gut are far less stiff than
  ///    piano wire), normalised so the fundamental is exactly [hz]. No
  ///    vibrato, jitter or detuned copies: this is a tuning reference.
  /// 2. **Pluck spectrum.** A string released from a fingertip about 38 % of
  ///    the way along drives partial n by |sin(nπβ)| / n, so the even
  ///    partials are weaker (the harp's round, hollow colour). The soft
  ///    finger pad rolls off the highest partials.
  /// 3. **Frequency-dependent decay.** Each partial dies according to its own
  ///    frequency (bass rings for seconds, treble and high overtones fade
  ///    fast), in two stages: a quicker initial drop as energy flows into
  ///    the soundboard, then a slower tail.
  /// 4. **Body.** The soundbox (Helmholtz ~95 Hz) and soundboard modes shape
  ///    the partials; the pluck also gives the body a soft knock.
  /// 5. **Finger release.** A few milliseconds of filtered noise.
  /// 6. **Room.** A short, quiet reverb (Freeverb-style combs and all-passes)
  ///    instead of discrete echoes, which sounded metallic.
  ///
  /// Every tone is normalised to the same peak level and ends with a short
  /// fade, so no string is quieter than the others and none ends in a click.
  static Uint8List _generateTone(double hz) {
    const sr = _sampleRate;
    const n = _numSamples;
    final rng = Random((hz * 1000).round()); // deterministic per pitch
    final out = Float64List(n);

    // ── 1–4. Partials ──────────────────────────────────────────────────────
    const stiffness = 1.5e-5;
    final norm = sqrt(1 + stiffness);
    const pluckPos = 0.38;
    final partials = max(1, min(40, (16000 / hz).floor()));

    // Harp body response at frequency f: soundbox + soundboard resonances
    // over a flat floor, with a gentle top-end roll-off.
    double body(double f) {
      double peak(double fc, double q, double g) {
        final x = f / fc - fc / f;
        return g / (1 + q * q * x * x);
      }

      final g = 0.6 +
          peak(95, 3.0, 0.55) +
          peak(190, 2.5, 0.45) +
          peak(330, 2.0, 0.40) +
          peak(540, 1.8, 0.30) +
          peak(1100, 1.2, 0.15);
      return g / (1 + pow(f / 6000, 2));
    }

    // Seconds for a partial at f to fall 60 dB.
    double t60(double f) => 12.0 / (1 + f / 300) + 0.1;

    final attackLen = (130 - hz * 0.04).clamp(50.0, 130.0).round();

    for (var k = 1; k <= partials; k++) {
      final f = hz * k * sqrt(1 + stiffness * k * k) / norm;
      if (f > 18000) break;
      final finger = 1 / (1 + pow(f / 3200, 2));
      final amp = (sin(k * pi * pluckPos).abs() / k) * finger * body(f);
      if (amp < 1e-4) continue;

      final slow = 6.91 / t60(f); // per second
      final fast = slow * 4.0;
      final dSlow = exp(-slow / sr), dFast = exp(-fast / sr);
      var eSlow = 0.45 * amp, eFast = 0.55 * amp;

      // Phasor rotation: exact frequency, no per-sample sin().
      final w = 2 * pi * f / sr;
      final cr = cos(w), sr1 = sin(w);
      var c = 1.0, s = 0.0;
      for (var i = 0; i < n; i++) {
        out[i] += (eSlow + eFast) * s;
        final c2 = c * cr - s * sr1;
        s = c * sr1 + s * cr;
        c = c2;
        eSlow *= dSlow;
        eFast *= dFast;
        if (eSlow + eFast < 1e-7) break;
      }
    }

    // Soft attack: the finger pad doesn't release the string instantly.
    for (var i = 0; i < attackLen && i < n; i++) {
      out[i] *= 0.5 * (1 - cos(pi * i / attackLen));
    }

    // ── 4b. Body knock from the pluck ──────────────────────────────────────
    var peakPartials = 0.0;
    for (var i = 0; i < n; i++) {
      peakPartials = max(peakPartials, out[i].abs());
    }
    final knockAmp = 0.05 * peakPartials;
    for (var i = 0; i < sr ~/ 10; i++) {
      final t = i / sr;
      final env = exp(-t * 60) * (1 - exp(-t * 900));
      out[i] += knockAmp *
          env *
          (sin(2 * pi * 95 * t) + 0.6 * sin(2 * pi * 190 * t));
    }

    // ── 5. Finger release noise ────────────────────────────────────────────
    // Band-limited (two one-pole low-passes minus a high one), ~4 ms.
    var lp1 = 0.0, lp2 = 0.0, hpState = 0.0;
    final noiseAmp = 0.035 * peakPartials;
    for (var i = 0; i < sr ~/ 25; i++) {
      final t = i / sr;
      final raw = rng.nextDouble() * 2 - 1;
      lp1 += 0.35 * (raw - lp1);
      lp2 += 0.35 * (lp1 - lp2);
      hpState += 0.04 * (lp2 - hpState);
      out[i] += noiseAmp * (lp2 - hpState) * exp(-t * 250);
    }

    // ── 6. Room ────────────────────────────────────────────────────────────
    const combDelays = [1116, 1188, 1277, 1356];
    const allpassDelays = [556, 441];
    final combs = [for (final d in combDelays) Float64List(d)];
    final combPos = List.filled(combDelays.length, 0);
    final combLp = List.filled(combDelays.length, 0.0);
    final aps = [for (final d in allpassDelays) Float64List(d)];
    final apPos = List.filled(allpassDelays.length, 0);
    const feedback = 0.76, damp = 0.35, wet = 0.10;
    for (var i = 0; i < n; i++) {
      final x = out[i];
      var y = 0.0;
      for (var j = 0; j < combs.length; j++) {
        final buf = combs[j];
        final o = buf[combPos[j]];
        combLp[j] = o * (1 - damp) + combLp[j] * damp;
        buf[combPos[j]] = x + combLp[j] * feedback;
        combPos[j] = (combPos[j] + 1) % buf.length;
        y += o;
      }
      y *= 0.25;
      for (var j = 0; j < aps.length; j++) {
        final buf = aps[j];
        final o = buf[apPos[j]];
        buf[apPos[j]] = y + o * 0.5;
        y = o - y * 0.5;
        apPos[j] = (apPos[j] + 1) % buf.length;
      }
      out[i] = x + wet * y;
    }

    // ── Level and end ──────────────────────────────────────────────────────
    const fadeLen = sr * 120 ~/ 1000; // 120 ms
    for (var i = 0; i < fadeLen; i++) {
      out[n - fadeLen + i] *= 0.5 * (1 + cos(pi * i / fadeLen));
    }
    var peak = 0.0;
    for (final v in out) {
      peak = max(peak, v.abs());
    }
    final gain = peak > 0 ? 0.89 * 32767 / peak : 0.0; // −1 dBFS
    final pcm = Int16List(n);
    for (var i = 0; i < n; i++) {
      pcm[i] = (out[i] * gain).round().clamp(-32768, 32767);
    }
    return _toWav(pcm.buffer.asUint8List(), sr);
  }

  // ── Test hooks ─────────────────────────────────────────────────────────────

  @visibleForTesting
  static Uint8List generateToneForTest(double hz) => _generateTone(hz);

  /// The source [play] would hand to the player for [hz].
  @visibleForTesting
  Future<Source> sourceForTest(double hz) => _sourceFor(hz);

  /// Seeds the tone cache so a test needn't run the synthesis isolate.
  @visibleForTesting
  void cacheForTest(double hz, Uint8List wav) => _cache[hz] = wav;

  @visibleForTesting
  static Uint8List toWavForTest(Uint8List pcm, int sampleRate) =>
      _toWav(pcm, sampleRate);

  /// Wraps raw 16-bit mono PCM bytes in a standard WAV/RIFF header.
  static Uint8List _toWav(Uint8List pcm, int sampleRate) {
    final dataLen = pcm.length;
    final header  = ByteData(44);
    int p = 0;

    void str(String s) { for (final c in s.codeUnits) { header.setUint8(p++, c); } }
    void u32(int v)    { header.setUint32(p, v, Endian.little); p += 4; }
    void u16(int v)    { header.setUint16(p, v, Endian.little); p += 2; }

    str('RIFF'); u32(36 + dataLen);
    str('WAVE');
    str('fmt '); u32(16); u16(1); u16(1);          // PCM, mono
    u32(sampleRate); u32(sampleRate * 2); u16(2); u16(16);
    str('data'); u32(dataLen);

    final out = Uint8List(44 + dataLen);
    out.setAll(0, header.buffer.asUint8List());
    out.setAll(44, pcm);
    return out;
  }
}
