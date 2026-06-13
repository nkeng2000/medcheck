import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'dart:async';

class SyncService {
  static final SyncService _instance = SyncService._internal();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final Map<String, StreamSubscription> _subscriptions = {};
  final Map<String, dynamic> _cachedData = {};
  static const Duration _debounceTime = Duration(milliseconds: 500);
  Timer? _debounceTimer;

  SyncService._internal();

  factory SyncService() {
    return _instance;
  }

  /// Listen to medication logs with proper error handling and debouncing
  Stream<List<Map<String, dynamic>>> listenToMedicationLogs(
    String patientId,
  ) {
    return _firestore
        .collection('medication_logs')
        .where('patientId', isEqualTo: patientId)
        .orderBy('rawTime')
        .snapshots()
        .handleError((error) {
          debugPrint('Error listening to medication logs: $error');
        })
        .map((snapshot) {
          return snapshot.docs.map((doc) {
            var data = doc.data();
            data['docId'] = doc.id;
            // Ensure rawTime is DateTime
            if (data['rawTime'] is Timestamp) {
              data['rawTime'] = (data['rawTime'] as Timestamp).toDate();
            }
            return data;
          }).toList();
        });
  }

  /// Listen to guardian-specific medication logs
  Stream<List<Map<String, dynamic>>> listenToGuardianMedications(
    String guardianEmail,
  ) {
    return _firestore
        .collection('medication_logs')
        .where('guardianEmail', isEqualTo: guardianEmail)
        .orderBy('lastUpdated', descending: true)
        .snapshots()
        .handleError((error) {
          debugPrint('Error listening to guardian medications: $error');
        })
        .map((snapshot) {
          return snapshot.docs.map((doc) {
            var data = doc.data();
            data['docId'] = doc.id;
            if (data['rawTime'] is Timestamp) {
              data['rawTime'] = (data['rawTime'] as Timestamp).toDate();
            }
            return data;
          }).toList();
        });
  }

  /// Listen to connections with debouncing
  Stream<List<Map<String, dynamic>>> listenToConnections(
    String userId,
    String role, // 'patient' or 'guardian'
  ) {
    final field = role == 'patient' ? 'patientId' : 'guardianEmail';
    final value = role == 'patient' ? userId : userId;

    return _firestore
        .collection('connections')
        .where(field, isEqualTo: value)
        .snapshots()
        .handleError((error) {
          debugPrint('Error listening to connections: $error');
        })
        .map((snapshot) {
          return snapshot.docs.map((doc) {
            var data = doc.data();
            data['id'] = doc.id;
            return data;
          }).toList();
        });
  }

  /// Sync medication status with retry logic
  Future<void> syncMedicationStatus(
    String docId,
    String status,
  ) async {
    try {
      await _firestore.collection('medication_logs').doc(docId).update({
        'status': status,
        'lastUpdated': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('Error syncing medication status: $e');
      // Retry once after delay
      await Future.delayed(const Duration(seconds: 1));
      try {
        await _firestore.collection('medication_logs').doc(docId).update({
          'status': status,
          'lastUpdated': FieldValue.serverTimestamp(),
        });
      } catch (retryError) {
        debugPrint('Retry failed: $retryError');
        rethrow;
      }
    }
  }

  /// Batch sync multiple medications
  Future<void> batchSyncMedications(
    List<Map<String, dynamic>> medications,
  ) async {
    try {
      WriteBatch batch = _firestore.batch();
      for (var med in medications) {
        final docRef = _firestore.collection('medication_logs').doc(med['docId']);
        batch.update(docRef, {
          'status': med['status'],
          'lastUpdated': FieldValue.serverTimestamp(),
        });
      }
      await batch.commit();
    } catch (e) {
      debugPrint('Error in batch sync: $e');
      rethrow;
    }
  }

  /// Clean up subscriptions
  void dispose() {
    for (var subscription in _subscriptions.values) {
      subscription.cancel();
    }
    _subscriptions.clear();
    _debounceTimer?.cancel();
  }
}
