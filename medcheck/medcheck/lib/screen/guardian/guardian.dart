import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:vibration/vibration.dart';

// --- Theme Colors ---
const Color kPrimaryTeal = Color(0xFF2EC4B6);
const Color kNavy = Color(0xFF1A1C5D);
const Color kBgGrey = Color(0xFFF8F9FA);
const Color kSoftRed = Color(0xFFFF6B6B);
const Color kAccentBlue = Color(0xFF5A9CF0);

class GuardianDashboard extends StatefulWidget {
  const GuardianDashboard({super.key});

  @override
  State<GuardianDashboard> createState() => _GuardianDashboardState();
}

class _GuardianDashboardState extends State<GuardianDashboard> {
  int _currentIndex = 0;
  StreamSubscription? _requestSubscription;
  StreamSubscription? _logsSubscription;
  Timer? _scheduleCheckTimer;
  String _lastBuzzedMinute = "";

  final List<Map<String, dynamic>> _pendingRequests = [];
  final List<Map<String, dynamic>> _patients = [];
  List<Map<String, dynamic>> _allLogs = [];

  @override
  void initState() {
    super.initState();
    _listenForRequests();
    _listenToMedLogs();
    _startScheduleVibrationTimer();
  }

  @override
  void dispose() {
    _requestSubscription?.cancel();
    _logsSubscription?.cancel();
    _scheduleCheckTimer?.cancel();
    super.dispose();
  }

  // --- Listeners & Data Sync ---

  void _listenToMedLogs() {
    final user = FirebaseAuth.instance.currentUser;
    if (user?.email == null) return;

    _logsSubscription = FirebaseFirestore.instance
        .collection('medication_logs')
        .where('guardianEmail', isEqualTo: user!.email)
        .snapshots()
        .listen((snapshot) {
      if (mounted) {
        setState(() {
          _allLogs = snapshot.docs.map((doc) {
            var data = doc.data();
            data['docId'] = doc.id;
            return data;
          }).toList();
          _updatePatientDataWithLogs();
        });
      }
    });
  }

  void _listenForRequests() {
    final user = FirebaseAuth.instance.currentUser;
    if (user?.email == null) return;

    _requestSubscription = FirebaseFirestore.instance
        .collection('connections')
        .where('guardianEmail', isEqualTo: user!.email)
        .snapshots()
        .listen((snapshot) {
      if (mounted) {
        setState(() {
          _pendingRequests.clear();
          _patients.clear();
          for (var doc in snapshot.docs) {
            final data = doc.data();
            data['id'] = doc.id;
            if (data['status'] == 'pending') {
              _pendingRequests.add(data);
            } else if (data['status'] == 'linked') {
              _patients.add(data);
            }
          }
          _updatePatientDataWithLogs();
        });
      }
    });
  }

  void _updatePatientDataWithLogs() {
    for (var patient in _patients) {
      String pId = patient['patientId'] ?? "";
      // Filter logs belonging to this specific patient
      var pLogs = _allLogs.where((log) => log['patientId'] == pId).toList();
      
      patient['meds'] = pLogs.map((l) => {
        'name': l['name'] ?? 'Unknown', 
        'status': l['status'] ?? 'due', 
        'time': l['time'] ?? '--:--',
        'description': l['description'] ?? '' // Using the composite string we created in Patient side
      }).toList();
      
      if (pLogs.isNotEmpty) {
        int taken = pLogs.where((l) => l['status'] == 'taken').length;
        patient['compliance'] = "${((taken / pLogs.length) * 100).round()}%";
      } else {
        patient['compliance'] = "0%";
      }
    }
  }

  // --- Actions ---

  Future<void> _updateLogStatus(String docId, String status) async {
    try {
      await FirebaseFirestore.instance
          .collection('medication_logs')
          .doc(docId)
          .update({'status': status, 'lastUpdated': FieldValue.serverTimestamp()});
    } catch (e) {
      debugPrint("Update error: $e");
    }
  }

  Future<void> _snoozeLog(String docId, String currentTime) async {
    try {
      DateFormat format = DateFormat('hh:mm a');
      DateTime now = format.parse(currentTime);
      DateTime snoozedTime = now.add(const Duration(minutes: 10));
      String formattedSnooze = format.format(snoozedTime);
      
      await FirebaseFirestore.instance.collection('medication_logs').doc(docId).update({
        'time': formattedSnooze,
        'status': 'due',
        'lastUpdated': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint("Snooze error: $e");
    }
  }

  Future<void> _acceptRequest(String docId) async {
    await FirebaseFirestore.instance.collection('connections').doc(docId).update({'status': 'linked'});
  }

  Future<void> _deleteRequest(String docId) async {
    await FirebaseFirestore.instance.collection('connections').doc(docId).delete();
  }

  Future<void> _deleteLog(String? docId) async {
    if (docId == null) return;
    await FirebaseFirestore.instance.collection('medication_logs').doc(docId).delete();
  }

  Future<void> _unlinkPatient(String connectionId, String patientId) async {
    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(child: CircularProgressIndicator(color: kPrimaryTeal)),
      );

      WriteBatch batch = FirebaseFirestore.instance.batch();
      batch.delete(FirebaseFirestore.instance.collection('connections').doc(connectionId));

      // Also clean up local logs associated with this patient
      final logsToDelete = _allLogs.where((l) => l['patientId'] == patientId);
      for (var doc in logsToDelete) {
        batch.delete(FirebaseFirestore.instance.collection('medication_logs').doc(doc['docId']));
      }

      await batch.commit();
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) Navigator.pop(context);
      debugPrint("Unlink error: $e");
    }
  }

  void _startScheduleVibrationTimer() {
    _scheduleCheckTimer = Timer.periodic(const Duration(seconds: 15), (timer) async {
      final nowStr = DateFormat('hh:mm a').format(DateTime.now());
      bool hasAlert = _allLogs.any((log) => log['status'] == 'due' && log['time'] == nowStr);

      if (hasAlert && _lastBuzzedMinute != nowStr) {
        if (await Vibration.hasVibrator() ?? false) {
          Vibration.vibrate(duration: 1000);
          _lastBuzzedMinute = nowStr;
        }
      }
    });
  }

  void _callPatient(String? phone) async {
    if (phone == null || phone.isEmpty) {
       ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("No phone number registered for this patient")));
       return;
    }
    final Uri url = Uri.parse("tel:$phone");
    if (await canLaunchUrl(url)) await launchUrl(url);
  }

  Future<void> _handleLogout() async {
    await FirebaseAuth.instance.signOut();
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
  }

  // --- UI Builders ---

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBgGrey,
      body: SafeArea(
        child: IndexedStack(
          index: _currentIndex,
          children: [
            _buildCirclePage(),
            _buildAlertsPage(),
            _buildReportsPage(),
            _buildSettingsPage(),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildCirclePage() {
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        _buildPageHeader("Your Circle", "Monitoring ${_patients.length} patient(s)"),
        Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_pendingRequests.isNotEmpty) ...[
                const Text("Pending Invites", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.orange)),
                const SizedBox(height: 12),
                ..._pendingRequests.map((req) => _buildRequestCard(req)),
                const SizedBox(height: 20),
              ],
              const Text("Linked Accounts", style: TextStyle(fontWeight: FontWeight.bold, color: kNavy, fontSize: 18)),
              const SizedBox(height: 16),
              if (_patients.isEmpty)
                _buildEmptyState(Icons.people_outline, "No patients linked", "Wait for an invite to track others.")
              else
                ..._patients.map((p) => _buildPatientCard(p)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAlertsPage() {
    final missed = _allLogs.where((log) => log['status'] == 'missed').toList();
    final upcoming = _allLogs.where((log) => log['status'] == 'due').toList();

    return Column(
      children: [
        _buildPageHeader("Activity Center", "Manage real-time medication alerts"),
        Expanded(
          child: (missed.isEmpty && upcoming.isEmpty)
              ? _buildEmptyState(Icons.notifications_none, "All caught up!", "No alerts currently.")
              : ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    if (missed.isNotEmpty) ...[
                      const Text("CRITICAL MISSED", style: TextStyle(color: kSoftRed, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 10),
                      ...missed.map((m) => _buildAlertTile(m, isCritical: true)),
                    ],
                    if (upcoming.isNotEmpty) ...[
                      const SizedBox(height: 20),
                      const Text("DUE NOW / UPCOMING", style: TextStyle(color: kNavy, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 10),
                      ...upcoming.map((u) => _buildAlertTile(u, isCritical: false)),
                    ],
                  ],
                ),
        ),
      ],
    );
  }

  Widget _buildAlertTile(Map<String, dynamic> log, {required bool isCritical}) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15), side: BorderSide(color: Colors.grey.withOpacity(0.1))),
      child: Column(
        children: [
          ListTile(
            leading: Icon(isCritical ? Icons.warning : Icons.alarm_on, 
                color: isCritical ? kSoftRed : kPrimaryTeal),
            title: Text(log['name'] ?? 'Medication', style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text("${log['patientName']} • ${log['time']}"),
            trailing: IconButton(icon: const Icon(Icons.phone, color: kNavy), onPressed: () => _callPatient(log['phone'])),
          ),
          if (!isCritical && log['status'] == 'due') 
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _snoozeLog(log['docId'], log['time']),
                      icon: const Icon(Icons.snooze, size: 18),
                      label: const Text("Snooze"),
                      style: OutlinedButton.styleFrom(foregroundColor: Colors.orange, side: const BorderSide(color: Colors.orange)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _updateLogStatus(log['docId'], 'taken'),
                      icon: const Icon(Icons.check, size: 18),
                      label: const Text("Confirm"),
                      style: ElevatedButton.styleFrom(backgroundColor: kPrimaryTeal, foregroundColor: Colors.white, elevation: 0),
                    ),
                  ),
                ],
              ),
            ),
          if (isCritical)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => _deleteLog(log['docId']),
                icon: const Icon(Icons.delete_outline, size: 16, color: kSoftRed),
                label: const Text("Dismiss", style: TextStyle(color: kSoftRed, fontSize: 12)),
              ),
            )
        ],
      ),
    );
  }

  Widget _buildPatientCard(Map<String, dynamic> p) {
    List meds = p['meds'] ?? [];
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 15),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              const CircleAvatar(backgroundColor: kAccentBlue, child: Icon(Icons.person, color: Colors.white)),
              const SizedBox(width: 12),
              Expanded(child: Text(p['patientName'] ?? 'Unknown', style: const TextStyle(fontWeight: FontWeight.bold))),
              Text(p['compliance'] ?? '0%', style: const TextStyle(color: kPrimaryTeal, fontWeight: FontWeight.bold)),
            ]),
            const Divider(height: 25),
            const Text("DAILY SUMMARY", style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey)),
            const SizedBox(height: 8),
            if (meds.isEmpty)
              const Text("No medications added yet.", style: TextStyle(fontSize: 12, color: Colors.grey))
            else
              Wrap(
                spacing: 8,
                children: meds.map<Widget>((m) {
                  Color statusColor = m['status'] == 'taken' ? kPrimaryTeal : (m['status'] == 'missed' ? kSoftRed : kNavy);
                  return Chip(
                    visualDensity: VisualDensity.compact,
                    backgroundColor: statusColor.withOpacity(0.05),
                    side: BorderSide(color: statusColor.withOpacity(0.2)),
                    label: Text("${m['name']} (${m['time']})", style: TextStyle(fontSize: 11, color: statusColor)),
                  );
                }).toList(),
              ),
            const SizedBox(height: 16),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: kNavy, foregroundColor: Colors.white, minimumSize: const Size(double.infinity, 45), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              onPressed: () => _callPatient(p['phone']),
              child: const Text("Call Patient"),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildPageHeader(String title, String subtitle) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(25, 20, 25, 40),
      decoration: const BoxDecoration(
        color: kNavy,
        borderRadius: BorderRadius.only(bottomLeft: Radius.circular(40), bottomRight: Radius.circular(40)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text(subtitle, style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 14)),
        ],
      ),
    );
  }

  Widget _buildReportsPage() {
    return Column(
      children: [
        _buildPageHeader("Compliance Reports", "Adherence overview"),
        Expanded(
          child: _patients.isEmpty
              ? _buildEmptyState(Icons.bar_chart, "No data available", "Connect a patient to see reports.")
              : ListView(
                  padding: const EdgeInsets.all(20),
                  children: _patients.map((p) => _buildReportListItem(p)).toList(),
                ),
        ),
      ],
    );
  }

  Widget _buildReportListItem(Map<String, dynamic> p) {
    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(p['patientName'] ?? 'Unknown', style: const TextStyle(fontWeight: FontWeight.bold)),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(color: kPrimaryTeal.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
            child: Text(p['compliance'] ?? '0%', style: const TextStyle(color: kPrimaryTeal, fontWeight: FontWeight.bold)),
          )
        ],
      ),
    );
  }

  Widget _buildSettingsPage() {
    final user = FirebaseAuth.instance.currentUser;
    return Column(
      children: [
        _buildPageHeader("Settings", "Account and connections"),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(25),
            children: [
              ListTile(
                leading: const CircleAvatar(backgroundColor: kNavy, child: Icon(Icons.person, color: Colors.white)),
                title: Text(user?.displayName ?? "Guardian"),
                subtitle: Text(user?.email ?? ""),
              ),
              const Divider(height: 40),
              const Text("ACTIVE CONNECTIONS", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.grey)),
              const SizedBox(height: 10),
              if (_patients.isEmpty) const Text("No linked patients.", style: TextStyle(color: Colors.grey, fontSize: 13)),
              ..._patients.map((p) => ListTile(
                title: Text(p['patientName'] ?? 'Unknown'),
                trailing: TextButton(
                  onPressed: () => _showUnlinkDialog(p['id'], p['patientId'], p['patientName']),
                  child: const Text("Unlink", style: TextStyle(color: kSoftRed)),
                ),
              )),
              const SizedBox(height: 30),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: kSoftRed, foregroundColor: Colors.white, minimumSize: const Size(double.infinity, 50), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                onPressed: _handleLogout,
                icon: const Icon(Icons.logout),
                label: const Text("Logout"),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRequestCard(Map<String, dynamic> req) {
    return Card(
      color: Colors.orange.withOpacity(0.05),
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15), side: const BorderSide(color: Colors.orange, width: 0.5)),
      child: ListTile(
        title: Text(req['patientName'] ?? 'Invite'),
        subtitle: const Text("Wants to link with you"),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(onPressed: () => _acceptRequest(req['id']), icon: const Icon(Icons.check_circle, color: kPrimaryTeal)),
            IconButton(onPressed: () => _deleteRequest(req['id']), icon: const Icon(Icons.cancel, color: kSoftRed)),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(IconData icon, String title, String sub) => Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(icon, size: 50, color: Colors.grey[300]), const SizedBox(height: 10), Text(title, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)), Text(sub, style: const TextStyle(color: Colors.grey, fontSize: 12))]));

  Widget _buildBottomNav() => BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (i) => setState(() => _currentIndex = i),
        selectedItemColor: kNavy,
        unselectedItemColor: Colors.grey,
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.group_rounded), label: "Circle"),
          BottomNavigationBarItem(icon: Icon(Icons.notifications_rounded), label: "Alerts"),
          BottomNavigationBarItem(icon: Icon(Icons.analytics_rounded), label: "Reports"),
          BottomNavigationBarItem(icon: Icon(Icons.settings_rounded), label: "Settings"),
        ],
      );

  void _showUnlinkDialog(String connectionId, String patientId, String name) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text("Unlink $name?"),
        content: const Text("This removes the connection and clears the log history from your dashboard."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: kSoftRed),
            onPressed: () {
              Navigator.pop(ctx);
              _unlinkPatient(connectionId, patientId);
            },
            child: const Text("Unlink Now", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}