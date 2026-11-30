import 'package:windenergy/features/domain/entities/position.dart';

class PositionFirebaseModel extends Position{
  const PositionFirebaseModel({super.latitude, super.longitude});

  factory PositionFirebaseModel.fromMap({required Map<String, dynamic> map}){
    final position = PositionFirebaseModel(
     
      latitude: (map["latitude"] as num).toDouble(),
      longitude: (map["longitude"] as num).toDouble()
    );
    return position;
  }
}