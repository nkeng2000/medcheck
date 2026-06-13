import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class HealthService {
  static final HealthService _instance = HealthService._internal();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  HealthService._internal();

  factory HealthService() {
    return _instance;
  }

  /// Save daily health metrics
  Future<void> saveHealthMetrics({
    required int heartRate,
    required double hydration,
    required String mood,
  }) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      await _firestore
          .collection('health_metrics')
          .doc(user.uid)
          .collection('daily')
          .doc(DateTime.now().toString().split(' ')[0])
          .set({
            'heartRate': heartRate,
            'hydration': hydration,
            'mood': mood,
            'timestamp': FieldValue.serverTimestamp(),
          });
    } catch (e) {
      debugPrint('Error saving health metrics: $e');
    }
  }

  /// Get monthly health summary
  Future<Map<String, dynamic>> getMonthlyHealthSummary() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return {};

      final now = DateTime.now();
      final startOfMonth = DateTime(now.year, now.month, 1);
      final endOfMonth = DateTime(now.year, now.month + 1, 0);

      final snapshot = await _firestore
          .collection('health_metrics')
          .doc(user.uid)
          .collection('daily')
          .where('timestamp',
              isGreaterThanOrEqualTo:
                  Timestamp.fromDate(startOfMonth))
          .where('timestamp',
              isLessThanOrEqualTo: Timestamp.fromDate(endOfMonth))
          .get();

      if (snapshot.docs.isEmpty) {
        return {
          'avgHeartRate': 0,
          'avgHydration': 0,
          'dataPoints': 0,
        };
      }

      double totalHeartRate = 0;
      double totalHydration = 0;

      for (var doc in snapshot.docs) {
        final data = doc.data();
        totalHeartRate += (data['heartRate'] as int?)?.toDouble() ?? 0;
        totalHydration += (data['hydration'] as double?) ?? 0;
      }

      return {
        'avgHeartRate': (totalHeartRate / snapshot.docs.length).toStringAsFixed(1),
        'avgHydration': (totalHydration / snapshot.docs.length).toStringAsFixed(2),
        'dataPoints': snapshot.docs.length,
      };
    } catch (e) {
      debugPrint('Error fetching health summary: $e');
      return {};
    }
  }
}
