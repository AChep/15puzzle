import 'package:meta/meta.dart';

@immutable
class Result {
  final int steps;
  final int time;
  final int size;
  final bool eligibleForRanking;

  const Result({
    required this.steps,
    required this.time,
    required this.size,
    required this.eligibleForRanking,
  });
}
