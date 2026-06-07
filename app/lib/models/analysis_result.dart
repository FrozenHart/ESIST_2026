class AnalysisResult {
  final List<AnalyzedPoint> points;
  final Measurements measurements;
  final List<int> imageSize;
  final String? error;

  AnalysisResult({
    required this.points,
    required this.measurements,
    required this.imageSize,
    this.error,
  });

  factory AnalysisResult.fromJson(Map<String, dynamic> json) {
    if (json.containsKey('error')) {
      return AnalysisResult(
        points: [],
        measurements: Measurements(a1Cm: 0, a2Cm: 0, b1Cm: 0),
        imageSize: [0, 0],
        error: json['error'] as String?,
      );
    }
    return AnalysisResult(
      points: (json['points'] as List)
          .map((p) => AnalyzedPoint.fromJson(p as Map<String, dynamic>))
          .toList(),
      measurements: Measurements.fromJson(
          json['measurements'] as Map<String, dynamic>),
      imageSize: (json['image_size'] as List).cast<int>(),
    );
  }
}

class AnalyzedPoint {
  final String id;
  final double x;
  final double y;

  AnalyzedPoint({
    required this.id,
    required this.x,
    required this.y,
  });

  factory AnalyzedPoint.fromJson(Map<String, dynamic> json) => AnalyzedPoint(
        id: json['id'] as String,
        x: (json['x'] as num).toDouble(),
        y: (json['y'] as num).toDouble(),
      );
}

class Measurements {
  final double a1Cm;
  final double a2Cm;
  final double b1Cm;

  const Measurements({
    required this.a1Cm,
    required this.a2Cm,
    required this.b1Cm,
  });

  factory Measurements.fromJson(Map<String, dynamic> json) => Measurements(
        a1Cm: (json['a1_cm'] as num).toDouble(),
        a2Cm: (json['a2_cm'] as num).toDouble(),
        b1Cm: (json['b1_cm'] as num).toDouble(),
      );
}
