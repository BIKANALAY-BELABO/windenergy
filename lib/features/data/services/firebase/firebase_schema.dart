import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';

class FirebaseSchema {
  FirebaseSchema._();

  static const String profiles = "profiles";
  static const String turbines = "turbines";
  static const String pairingCodes = "pairing_codes";
  static const String telemetries = "telemetries";
  static const String telemetriesHourly = "telemetries_hourly";

  
  static const Duration turbineInactiveAfter = Duration(seconds: 30);

  /// Un code d'appairage expire 15 minutes après sa création.
  static const Duration pairingCodeLifetime = Duration(minutes: 15);

  static DocumentReference<Map<String, dynamic>> profileDoc(
      FirebaseFirestore db, String userId) =>
      db.collection(profiles).doc(userId);

  
  static DocumentReference<Map<String, dynamic>> turbineDoc(
      FirebaseFirestore db, int turbineId) =>
      db.collection(turbines).doc(turbineId.toString());

  static CollectionReference<Map<String, dynamic>> pairingCodesOf(
      FirebaseFirestore db, int turbineId) =>
      turbineDoc(db, turbineId).collection(pairingCodes);

  
  static CollectionReference<Map<String, dynamic>> telemetriesOf(
      FirebaseFirestore db, int turbineId) =>
      turbineDoc(db, turbineId).collection(telemetries);

  static CollectionReference<Map<String, dynamic>> telemetriesHourlyOf(
      FirebaseFirestore db, int turbineId) =>
      turbineDoc(db, turbineId).collection(telemetriesHourly);

  static DateTime? toDateTime(dynamic value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return DateTime.parse(value.toString());
  }

  /// Remplace la vue turbines_with_status.
  static bool isTurbineActive(DateTime? lastSeenAt) =>
      lastSeenAt != null &&
          DateTime.now().difference(lastSeenAt) < turbineInactiveAfter;

  /// Remplace la vue pairing_codes_with_status.
  /// VALID = pas encore validé ET pas encore expiré.
  static bool isPairingCodeValid(DateTime? validatedAt, DateTime expiresAt) =>
      validatedAt == null && expiresAt.isAfter(DateTime.now());

  /// Remplace serial (identifiant auto-incrémenté) : Firestore n'en a pas.
  /// On utilise l'heure en millisecondes, unique pour l'usage d'une app.
  static int generateTurbineId() => DateTime.now().millisecondsSinceEpoch;

  /// Remplace random_alphanumeric_10() : 10 caractères alphanumériques aléatoires.
  static String generatePairingCode() {
    const chars =
        "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789";
    final random = Random.secure();
    return List.generate(10, (_) => chars[random.nextInt(chars.length)]).join();
  }
}

// ---------- Noms des champs, identiques aux colonnes SQL ----------
class ProfileFields {
  static const String id = "id";
  static const String email = "email";
  static const String fullName = "full_name";
  static const String createdAt = "created_at";
}

class TurbineFields {
  static const String turbineId = "turbine_id";
  static const String profileId = "profile_id";
  static const String serialNumber = "serial_number";
  static const String customName = "custom_name";
  static const String secHashCode = "sec_hash_code";
  static const String latitude = "latitude";
  static const String longitude = "longitude";
  static const String activated = "activated";
  static const String lastSeenAt = "last_seen_at";
  static const String createdAt = "created_at";
}

class PairingCodeFields {
  static const String turbineId = "turbine_id";
  static const String codeHash = "code_hash";
  static const String createdAt = "created_at";
  static const String expiresAt = "expires_at";
  static const String validatedAt = "validated_at";
}

class TelemetryFields {
  static const String turbineId = "turbine_id";
  static const String powerW = "power_w";
  static const String rotationRpm = "rotation_rpm";
  static const String orientationDeg = "orientation_deg";
  static const String recordedAt = "recorded_at";
  static const String receivedAt = "received_at";
}

class TelemetryHourlyFields {
  static const String turbineId = "turbine_id";
  static const String avgPowerW = "avg_power_w";
  static const String maxPowerW = "max_power_w";
  static const String energyWh = "energy_wh";
  static const String avgRpm = "avg_rpm";
  static const String bucketStart = "bucket_start";
}