class LandmarkPoint {
  final String id;
  double x;
  double y;
  final String? label;
  final String? color;

  LandmarkPoint({
    required this.id,
    required this.x,
    required this.y,
    this.label,
    this.color,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'x': x,
        'y': y,
        'label': label,
        'color': color,
      };

  factory LandmarkPoint.fromJson(Map<String, dynamic> json) => LandmarkPoint(
        id: json['id'] as String,
        x: (json['x'] as num).toDouble(),
        y: (json['y'] as num).toDouble(),
        label: json['label'] as String?,
        color: json['color'] as String?,
      );

  LandmarkPoint copyWith({double? x, double? y}) {
    return LandmarkPoint(
      id: id,
      x: x ?? this.x,
      y: y ?? this.y,
      label: label,
      color: color,
    );
  }
}
