import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:knect_mobile/features/attendance/domain/liveness.dart';
import 'package:knect_mobile/features/attendance/data/camera_frame.dart';
import 'package:knect_mobile/features/attendance/data/attendance_repository.dart';

void main() {
  test(
      'unsupported and duplicated server actions cannot create an empty challenge',
      () {
    for (final actions in [
      <String>[],
      ['UNKNOWN', 'SMILE'],
      ['BLINK', 'BLINK']
    ]) {
      expect(
          () => LivenessChallenge.fromJson({
                'id': 'challenge',
                'expiresAt': '2026-11-28T10:00:00Z',
                'actions': actions
              }),
          throwsFormatException);
    }
  });
  const neutral =
      FaceSample(leftEyeOpen: .9, rightEyeOpen: .9, smiling: .1, headEulerY: 0);
  test('blink requires open, closed, then open eyes', () {
    final evaluator = LivenessActionEvaluator(LivenessAction.blink);
    expect(evaluator.add(neutral), isFalse);
    expect(evaluator.add(const FaceSample(leftEyeOpen: .1, rightEyeOpen: .1)),
        isFalse);
    expect(evaluator.add(neutral), isTrue);
  });
  test('missing face resets an unfinished blink', () {
    final evaluator = LivenessActionEvaluator(LivenessAction.blink);
    evaluator.add(neutral);
    evaluator.add(const FaceSample(leftEyeOpen: .1, rightEyeOpen: .1));
    evaluator.add(null);
    expect(evaluator.add(neutral), isFalse);
  });
  for (final pair in [
    (LivenessAction.turnLeft, 30.0),
    (LivenessAction.turnRight, -30.0)
  ]) {
    test('${pair.$1} starts frontal and crosses the correct yaw threshold', () {
      final evaluator = LivenessActionEvaluator(pair.$1);
      expect(evaluator.add(FaceSample(headEulerY: pair.$2)), isFalse);
      expect(evaluator.add(neutral), isFalse);
      expect(evaluator.add(FaceSample(headEulerY: -pair.$2)), isFalse);
      expect(evaluator.add(FaceSample(headEulerY: pair.$2)), isTrue);
    });
  }
  test('smile transitions from neutral, not a held expression', () {
    final evaluator = LivenessActionEvaluator(LivenessAction.smile);
    expect(evaluator.add(const FaceSample(smiling: .95)), isFalse);
    expect(evaluator.add(neutral), isFalse);
    expect(evaluator.add(const FaceSample(smiling: .95)), isTrue);
  });
  test('sequence records distinct steps with minimum timing gap', () {
    var now = DateTime.utc(2026, 11, 28);
    final sequence = LivenessSequence(
        [LivenessAction.smile, LivenessAction.turnLeft],
        now: () => now);
    sequence.add(neutral);
    now = now.add(const Duration(milliseconds: 400));
    expect(sequence.add(const FaceSample(smiling: .95)), isTrue);
    sequence.add(neutral);
    expect(sequence.add(const FaceSample(headEulerY: 30)), isFalse);
    now = now.add(const Duration(milliseconds: 400));
    expect(sequence.add(const FaceSample(headEulerY: 30)), isTrue);
    expect(sequence.done, isTrue);
    expect(sequence.completed.map((step) => step.action),
        [LivenessAction.smile, LivenessAction.turnLeft]);
  });
  test('YUV420 conversion strips row padding and respects chroma pixel stride',
      () {
    final converted = yuv420ToNv21(
        width: 4,
        height: 2,
        y: Uint8List.fromList([1, 2, 3, 4, 99, 99, 5, 6, 7, 8]),
        yRowStride: 6,
        u: Uint8List.fromList([11, 99, 12]),
        v: Uint8List.fromList([21, 99, 22]),
        uRowStride: 4,
        vRowStride: 4,
        uPixelStride: 2,
        vPixelStride: 2);
    expect(converted, [1, 2, 3, 4, 5, 6, 7, 8, 21, 11, 22, 12]);
  });
}
