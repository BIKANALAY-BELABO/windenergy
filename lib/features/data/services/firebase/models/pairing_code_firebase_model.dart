import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:windenergy/features/domain/entities/pairing_code.dart';

class PairingCodeFirebaseModel extends PairingCode{
  const PairingCodeFirebaseModel({
    super.turbineId,
    super.codeHash,
    super.createdAt,
    super.expiresAt,
    super.status,
    super.validatedAt
  });

  factory PairingCodeFirebaseModel.fromMap({required Map<String, dynamic> map}){
    // Firestore renvoie des Timestamp (et non du texte comme Supabase),
    // on les convertit donc en DateTime.
    final createdAt = _toDateTime(map["created_at"])!;
    final expiresAt = _toDateTime(map["expires_at"])!;
    // validated_at reste null tant que le code n'a pas été validé.
    final validatedAt = _toDateTime(map["validated_at"]);

    final isValid = validatedAt == null && expiresAt.isAfter(DateTime.now());

    final pairingCode = PairingCodeFirebaseModel(
      turbineId: (map["turbine_id"] as num).toInt(),
      codeHash: map["code_hash"],
      createdAt: createdAt,
      expiresAt: expiresAt,
      status: isValid ? PairingStatus.valid : PairingStatus.invalid,
      validatedAt: validatedAt
    );
    return pairingCode;
  }

 
  static DateTime? _toDateTime(dynamic value){
    if(value == null) return null;
    if(value is Timestamp) return value.toDate();
    if(value is DateTime) return value;
    return DateTime.parse(value.toString());
  }
}