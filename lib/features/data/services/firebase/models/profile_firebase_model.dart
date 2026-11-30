import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:windenergy/features/domain/entities/profile.dart';


class ProfileFirebaseModel extends Profile{

  const ProfileFirebaseModel({super.id, super.email, super.fullName, super.createdAt});

  factory ProfileFirebaseModel.fromMap({required Map<String, dynamic> map}){
    final profile = ProfileFirebaseModel(
        email: map["email"],
        fullName: map["full_name"],
       
        createdAt: _toDateTime(map["created_at"])!,
        
        id: map["id"]
    );

    return profile;
  }

 
  static DateTime? _toDateTime(dynamic value){
    if(value == null) return null;
    if(value is Timestamp) return value.toDate();
    if(value is DateTime) return value;
    return DateTime.parse(value.toString());
  }
}