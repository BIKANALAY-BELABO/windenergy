import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:windenergy/features/data/services/db_service.dart';
import 'package:windenergy/features/data/services/firebase/firebase_schema.dart';
import 'package:windenergy/features/data/services/firebase/models/pairing_code_firebase_model.dart';
import 'package:windenergy/features/data/services/firebase/models/profile_firebase_model.dart';
import 'package:windenergy/features/data/services/firebase/models/turbine_firebase_model.dart';
import 'package:windenergy/features/domain/entities/pairing_code.dart';
import 'package:windenergy/features/domain/entities/position.dart';
import 'package:windenergy/features/domain/entities/profile.dart';
import 'package:windenergy/features/domain/entities/turbine.dart';
import 'package:windenergy/utils/exceptions.dart';
import 'package:windenergy/utils/result.dart';


class FirebaseService extends DbService{
  final FirebaseFirestore firestore;
  final FirebaseAuth auth;

  FirebaseService({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : firestore = firestore ?? FirebaseFirestore.instance,
        auth = auth ?? FirebaseAuth.instance;

  @override
  FutureResult<int> createTurbine({String userId = "", String serialNumber = "", String customName ="", Position position = const Position()}) async {
    try{
      
      final duplicate = await firestore.collection(FirebaseSchema.turbines)
          .where(TurbineFields.serialNumber, isEqualTo: serialNumber)
          .limit(1)
          .get();
      if(duplicate.docs.isNotEmpty){
        throw ServerException(reason: "an error occurred on the server");
      }

      
      final turbineId = FirebaseSchema.generateTurbineId();
      final now = Timestamp.now();
      final batch = firestore.batch();

      batch.set(FirebaseSchema.turbineDoc(firestore, turbineId), {
        TurbineFields.turbineId: turbineId,
        TurbineFields.profileId: userId,
        TurbineFields.serialNumber: serialNumber,
        TurbineFields.customName: customName,
        TurbineFields.secHashCode: null,
        TurbineFields.latitude: position.latitude,
        TurbineFields.longitude: position.longitude,
        TurbineFields.activated: false,
        TurbineFields.lastSeenAt: now,
        TurbineFields.createdAt: now,
      });

      batch.set(
        FirebaseSchema.pairingCodesOf(firestore, turbineId).doc(now.millisecondsSinceEpoch.toString()),
        {
          PairingCodeFields.turbineId: turbineId,
          PairingCodeFields.codeHash: FirebaseSchema.generatePairingCode(),
          PairingCodeFields.createdAt: now,
          PairingCodeFields.expiresAt: Timestamp.fromDate(now.toDate().add(FirebaseSchema.pairingCodeLifetime)),
          PairingCodeFields.validatedAt: null,
        },
      );

      await batch.commit();
      return Success<int>(value: turbineId);
    } catch(e){
      throw ServerException(reason: "an error occurred on the server");
    }
  }

  @override
  FutureResult<dynamic> deleteTurbine({int turbineId = 0}) async {
    try{
     
      await _deleteCollection(FirebaseSchema.pairingCodesOf(firestore, turbineId));
      await _deleteCollection(FirebaseSchema.telemetriesOf(firestore, turbineId));
      await _deleteCollection(FirebaseSchema.telemetriesHourlyOf(firestore, turbineId));
      await FirebaseSchema.turbineDoc(firestore, turbineId).delete();
      return Success();
    } catch(e){
      throw ServerException(reason: "an error occurred on the server");
    }
  }

  @override
  FutureResult<int> readCount({String userId = ""}) async {
    try{
      
      final response = await firestore.collection(FirebaseSchema.turbines)
          .where(TurbineFields.profileId, isEqualTo: userId)
          .where(TurbineFields.activated, isEqualTo: true)
          .count()
          .get();
      return Success<int>(value: response.count ?? 0);
    } catch(e){
      throw ServerException(reason: "an error occurred on the server");
    }
  }

  @override
  FutureResult<PairingCode> readPairingCode({int turbineId = 0}) async {
    try{
    
      final response = await FirebaseSchema.pairingCodesOf(firestore, turbineId)
          .orderBy(PairingCodeFields.createdAt, descending: true)
          .limit(1)
          .get();
      if(response.docs.isEmpty){
        throw ServerException(reason: "an error occurred on the server");
      }
      final pairingCode = PairingCodeFirebaseModel.fromMap(map: response.docs.first.data());
      return Success(value: pairingCode);
    } catch(e){
      throw ServerException(reason: "an error occurred on the server");
    }
  }

  @override
  FutureResult<Profile> readProfile({String userId = ""}) async {
    try{
      final doc = await FirebaseSchema.profileDoc(firestore, userId).get();
      if(!doc.exists){
        throw ServerException(reason: "an error occurred on the server");
      }
      // L'identifiant est celui du document : on l'ajoute au map.
      final profile = ProfileFirebaseModel.fromMap(map: {...doc.data()!, ProfileFields.id: doc.id});
      return Success(value: profile);
    } catch(e){
      throw ServerException(reason: "an error occurred on the server");
    }
  }

  @override
  FutureResult<double> readTotalPowerW({String userId = ""}) async {
    try{
      
      final turbinesSnapshot = await firestore.collection(FirebaseSchema.turbines)
          .where(TurbineFields.profileId, isEqualTo: userId)
          .where(TurbineFields.activated, isEqualTo: true)
          .get();

      final powers = await Future.wait(turbinesSnapshot.docs.map((doc) async {
        final last = await doc.reference
            .collection(FirebaseSchema.telemetries)
            .orderBy(TelemetryFields.recordedAt, descending: true)
            .limit(1)
            .get();
        if(last.docs.isEmpty) return 0.0;
        return ((last.docs.first.data()[TelemetryFields.powerW] as num?) ?? 0).toDouble();
      }));

      final totalPowerW = powers.fold<double>(0.0, (sum, power) => sum + power);
      return Success(value: totalPowerW);
    } catch(e){
      throw ServerException(reason: "an error occurred on the server");
    }
  }

  @override
  FutureResult<dynamic> readTurbineActivation() async {
    try{
      return Success();
    } catch(e){
      throw ServerException(reason: "an error occurred on the server");
    }
  }

  @override
  FutureResult<List<Turbine>> readTurbines({String userId = ""})async {
    try{
     
      final snapshot = await firestore.collection(FirebaseSchema.turbines)
          .where(TurbineFields.profileId, isEqualTo: userId)
          .where(TurbineFields.activated, isEqualTo: true)
          .get();
      final ret = <Turbine>[];
      for(final doc in snapshot.docs){
        ret.add(TurbineFirebaseModel.fromMap(map: doc.data()));
      }
      return Success(value: ret);
    } catch(e){
      throw ServerException(reason: "an error occurred on the server");
    }
  }

  @override
  FutureResult<String> signIn({String email = "", String password = ""}) async {
    try{
      final response = await auth.signInWithEmailAndPassword(
        email: email,
        password: password
      );
      return Success<String>(value: response.user!.uid);
    } on FirebaseAuthException catch(e){
      String reason = "";
      switch(e.code){
        case "invalid-credential":
        case "wrong-password":
        case "user-not-found":
        case "invalid-email":
          reason = "invalid credentials";
      }

      throw ServerException(reason: reason);
    }
  }

  @override
  FutureResult<dynamic> signOut() async {
    try{
      await auth.signOut();
      return Success();
    } catch(e){
      throw ServerException(reason: "");
    }
  }

  @override
  FutureResult<String> signUp({String fullName = "", String email ="", String password = ""}) async {
    try{
      final response = await auth.createUserWithEmailAndPassword(
        email: email,
        password: password
      );
      final uid = response.user!.uid;

      try{
        await FirebaseSchema.profileDoc(firestore, uid).set({
          ProfileFields.email: email,
          ProfileFields.fullName: fullName,
          ProfileFields.createdAt: Timestamp.now(),
        });
      } catch(e){
        throw ServerException(reason: "an error occurred on the server");
      }
      return Success<String>(value: uid);
    } on FirebaseAuthException catch(e){
      String reason = "";
      switch(e.code){
        case "email-already-in-use": reason = "email address already exists in the system";
      }
      throw ServerException(reason: reason);
    }
  }

  @override
  FutureResult<dynamic> updateTurbine({int turbineId = 0, String customName = "", Position position = const Position()}) async {
    try{
      await FirebaseSchema.turbineDoc(firestore, turbineId).update({
        TurbineFields.customName: customName,
        TurbineFields.latitude: position.latitude,
        TurbineFields.longitude: position.longitude,
      });
      return Success();
    } catch(e){
      throw ServerException(reason: "an error occurred on the server");
    }
  }

  Future<void> _deleteCollection(CollectionReference<Map<String, dynamic>> collection) async {
    while(true){
      final snapshot = await collection.limit(400).get();
      if(snapshot.docs.isEmpty) break;
      final batch = firestore.batch();
      for(final doc in snapshot.docs){
        batch.delete(doc.reference);
      }
      await batch.commit();
    }
  }
}