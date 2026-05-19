import 'landmark.dart';

class Capture {
  final String id;
  final String animalId;
  final String imageData; // file path or base64
  final List<LandmarkPoint> landmarks;
  final bool synced;
  final int timestamp;

  Capture({
    required this.id,
    required this.animalId,
    required this.imageData,
    required this.landmarks,
    required this.synced,
    required this.timestamp,
  });

  Capture copyWith({bool? synced}) {
    return Capture(
      id: id,
      animalId: animalId,
      imageData: imageData,
      landmarks: landmarks,
      synced: synced ?? this.synced,
      timestamp: timestamp,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'animalId': animalId,
        'imageData': imageData,
        'landmarks': landmarks.map((l) => l.toJson()).toList(),
        'synced': synced,
        'timestamp': timestamp,
      };

  factory Capture.fromJson(Map<String, dynamic> json) => Capture(
        id: json['id'] as String,
        animalId: json['animalId'] as String,
        imageData: json['imageData'] as String,
        landmarks: (json['landmarks'] as List)
            .map((l) => LandmarkPoint.fromJson(l as Map<String, dynamic>))
            .toList(),
        synced: json['synced'] as bool,
        timestamp: json['timestamp'] as int,
      );
}
