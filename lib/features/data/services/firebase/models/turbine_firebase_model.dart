import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:windenergy/features/data/services/firebase/models/position_firebase_model.dart';
import 'package:windenergy/features/domain/entities/turbine.dart';

class TurbineFirebaseModel extends Turbine{
  const TurbineFirebaseModel({
    super.id,
    super.customName,
    super.position,
    super.serialNumber,
    super.createdAt,
    super.status,
  });

  factory TurbineFirebaseModel.fromMap({required Map<String, dynamic> map}){
    
    final lastSeenAt = _toDateTime(map["last_seen_at"]);
    final isActive = lastSeenAt != null &&
        DateTime.now().difference(lastSeenAt).inSeconds < 30;

    final turbine = TurbineFirebaseModel(
      
      id: (map["turbine_id"] as num).toInt(),
      customName: map["custom_name"] as String,
     
      position: PositionFirebaseModel.fromMap(map: map),
      serialNumber: map["serial_number"] as String,
      
      createdAt: _toDateTime(map["created_at"])!,
      status: isActive ? TurbineStatus.active : TurbineStatus.inactive
    
    );




    return turbine;
  }

  static DateTime? _toDateTime(dynamic value){
    if(value == null) return null;
    if(value is Timestamp) return value.toDate();
    if(value is DateTime) return value;
    return DateTime.parse(value.toString());
  }
}