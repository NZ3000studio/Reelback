/// One life era shown in the Time Machine onboarding.
class TimeEra {
  const TimeEra({
    required this.index,
    required this.label,
    required this.startAge,
    required this.endAge,
    required this.startYear,
    required this.endYear,
    required this.midpointAge,
    required this.watchYear,
  });

  final int index;
  final String label;
  final int startAge;
  final int endAge;
  final int startYear;
  final int endYear;

  /// Approximate age stored as `watchAge` when the user taps a title here.
  final int midpointAge;

  /// Approximate `watchYear` corresponding to [midpointAge].
  final int watchYear;

  String get ageRange =>
      startAge == endAge ? 'Age $startAge' : 'Ages $startAge–$endAge';

  String get yearRange =>
      startYear == endYear ? '$startYear' : '$startYear–$endYear';

  String get subtitle => '$ageRange · $yearRange';

  String get key => '$label:$startYear-$endYear';
}

const Map<int, String> _decadeLabels = <int, String>{
  30: 'Thirties',
  40: 'Forties',
  50: 'Fifties',
  60: 'Sixties',
  70: 'Seventies',
  80: 'Eighties',
  90: 'Nineties',
  100: 'Hundreds',
};

/// Builds the eras from childhood through the user's current age.
///
/// Years are release years (when the title came out), so a title released
/// during an era was plausibly watched then. Later eras are clipped to the
/// current year; someone under 5 still gets a single early-childhood era.
List<TimeEra> buildTimeEras(int birthYear, {int? currentYear}) {
  final now = currentYear ?? DateTime.now().year;
  final age = now - birthYear;
  final effectiveAge = age < 0 ? 0 : age;

  final bounds = <({String label, int startAge, int endAge})>[];
  if (effectiveAge < 5) {
    bounds.add((label: 'Childhood', startAge: 0, endAge: effectiveAge));
  } else {
    bounds.add((
      label: 'Childhood',
      startAge: 5,
      endAge: effectiveAge < 12 ? effectiveAge : 12,
    ));
    if (effectiveAge >= 13) {
      bounds.add((
        label: 'Teens',
        startAge: 13,
        endAge: effectiveAge < 19 ? effectiveAge : 19,
      ));
    }
    if (effectiveAge >= 20) {
      final twentiesEnd = effectiveAge < 29 ? effectiveAge : 29;
      bounds.add((label: 'Twenties', startAge: 20, endAge: twentiesEnd));
    }
    var decadeStart = 30;
    while (decadeStart <= effectiveAge) {
      final decadeEnd = effectiveAge < decadeStart + 9
          ? effectiveAge
          : decadeStart + 9;
      final label = _decadeLabels[decadeStart] ?? '${decadeStart}s';
      bounds.add((label: label, startAge: decadeStart, endAge: decadeEnd));
      decadeStart += 10;
    }
  }

  final eras = <TimeEra>[];
  for (var i = 0; i < bounds.length; i++) {
    final b = bounds[i];
    final startYear = birthYear + b.startAge;
    final rawEndYear = birthYear + b.endAge;
    final endYear = rawEndYear > now ? now : rawEndYear;
    final midpointAge = ((b.startAge + b.endAge) / 2).round();
    final rawWatchYear = birthYear + midpointAge;
    final watchYear = rawWatchYear > now ? now : rawWatchYear;
    eras.add(
      TimeEra(
        index: i,
        label: b.label,
        startAge: b.startAge,
        endAge: b.endAge,
        startYear: startYear > endYear ? endYear : startYear,
        endYear: endYear,
        midpointAge: midpointAge,
        watchYear: watchYear,
      ),
    );
  }
  return eras;
}
