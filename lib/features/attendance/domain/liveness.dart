/// Pure liveness logic: action names, face samples and per-action evaluators.
///
/// The API issues the challenge and validates the report; this code only
/// decides on the device when a requested gesture was seen. It is a guided
/// camera check, not strong anti-spoofing (see the API's docs/LIVENESS.md).
library;

enum LivenessAction {
  blink('BLINK', 'Blink your eyes'),
  turnLeft('TURN_LEFT', 'Turn your head to the left'),
  turnRight('TURN_RIGHT', 'Turn your head to the right'),
  smile('SMILE', 'Smile');

  const LivenessAction(this.apiName, this.instruction);

  final String apiName;
  final String instruction;

  static LivenessAction? fromApi(String value) {
    for (final action in values) {
      if (action.apiName == value) return action;
    }
    return null;
  }
}

/// The values the evaluators read from one detected face (ML Kit
/// classification + head Euler angle Y). Missing classifications are null.
class FaceSample {
  const FaceSample({
    this.leftEyeOpen,
    this.rightEyeOpen,
    this.smiling,
    this.headEulerY,
  });

  final double? leftEyeOpen;
  final double? rightEyeOpen;
  final double? smiling;

  /// Degrees. With the front camera, ML Kit reports a positive value when the
  /// user turns their head to their own left.
  final double? headEulerY;

  double? get eyesOpen => leftEyeOpen == null || rightEyeOpen == null
      ? null
      : (leftEyeOpen! + rightEyeOpen!) / 2;
}

/// Thresholds shared by the evaluators.
abstract final class LivenessThresholds {
  static const eyesOpen = 0.7;
  static const eyesClosed = 0.3;
  static const frontalYaw = 12.0;
  static const turnedYaw = 25.0;
  static const smiling = 0.8;
  static const neutralSmile = 0.4;
}

/// Watches face samples for one [action]. [add] returns true once the action
/// is complete; later samples are ignored.
class LivenessActionEvaluator {
  LivenessActionEvaluator(this.action);

  final LivenessAction action;
  bool _done = false;
  bool _armed = false;
  bool _closed = false;

  bool get done => _done;

  bool add(FaceSample? face) {
    if (face == null) {
      _armed = false;
      _closed = false;
      _done = false;
      return false;
    }
    if (_done) return true;
    switch (action) {
      case LivenessAction.blink:
        // Eyes open, then closed, then open again.
        final eyes = face.eyesOpen;
        if (eyes == null) break;
        if (!_armed) {
          _armed = eyes >= LivenessThresholds.eyesOpen;
        } else if (!_closed) {
          _closed = eyes <= LivenessThresholds.eyesClosed;
        } else if (eyes >= LivenessThresholds.eyesOpen) {
          _done = true;
        }
      case LivenessAction.turnLeft:
      case LivenessAction.turnRight:
        // Start facing the camera, then cross the yaw threshold.
        final yaw = face.headEulerY;
        if (yaw == null) break;
        final signed = action == LivenessAction.turnLeft ? yaw : -yaw;
        if (!_armed) {
          _armed = yaw.abs() <= LivenessThresholds.frontalYaw;
        } else if (signed >= LivenessThresholds.turnedYaw) {
          _done = true;
        }
      case LivenessAction.smile:
        // A neutral face, then a smile.
        final smile = face.smiling;
        if (smile == null) break;
        if (!_armed) {
          _armed = smile <= LivenessThresholds.neutralSmile;
        } else if (smile >= LivenessThresholds.smiling) {
          _done = true;
        }
    }
    return _done;
  }
}

class CompletedLivenessAction {
  const CompletedLivenessAction(this.action, this.at);

  final LivenessAction action;
  final DateTime at;
}

/// Runs a challenge's actions in order and records when each one completed.
class LivenessSequence {
  LivenessSequence(List<LivenessAction> actions, {DateTime Function()? now})
      : _evaluators = [for (final a in actions) LivenessActionEvaluator(a)],
        _now = now ?? DateTime.now;

  /// The API rejects completions closer together than 250 ms.
  static const minGap = Duration(milliseconds: 300);

  final List<LivenessActionEvaluator> _evaluators;
  final DateTime Function() _now;
  final List<CompletedLivenessAction> completed = [];
  DateTime? _startedAt;

  int get index => completed.length;
  bool get done => completed.length == _evaluators.length;
  int get length => _evaluators.length;
  LivenessAction? get current => done ? null : _evaluators[index].action;

  /// Feeds one sample to the current action. Returns true when it advanced.
  bool add(FaceSample? face) {
    if (done) return false;
    final now = _now();
    _startedAt ??= now;
    final previous = completed.isEmpty ? _startedAt! : completed.last.at;
    final evaluator = _evaluators[index];
    if (!evaluator.add(face)) return false;
    // Hold the completion until the minimum gap has passed.
    if (now.difference(previous) < minGap) return false;
    completed.add(CompletedLivenessAction(evaluator.action, now.toUtc()));
    return true;
  }
}
