import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:medcheck/services/notification_service.dart';
import 'package:medcheck/services/sync_service.dart';
import 'package:medcheck/services/health_service.dart';
import 'package:medcheck/widgets/custom_app_bar.dart';

class MedDashboardV2 extends StatefulWidget {
  const MedDashboardV2({super.key});

  @override
  State<MedDashboardV2> createState() => _MedDashboardV2State();
}

class _MedDashboardV2State extends State<MedDashboardV2> {
  int _currentIndex = 0;
  Timer? _alertTimer;
  final SyncService _syncService = SyncService();
  final HealthService _healthService = HealthService();
  final NotificationService _notificationService = NotificationService();

  late Stream<List<Map<String, dynamic>>> _medicationStream;
  late Stream<List<Map<String, dynamic>>> _connectionStream;

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _dosageController = TextEditingController();
  final TextEditingController _strengthController = TextEditingController();
  final TextEditingController _dailyFreqController = TextEditingController();
  final TextEditingController _guardianController = TextEditingController();

  String _userName = "User";
  String _userEmail = "";
  String _guardianEmail = "";
  bool _isLinked = false;
  bool _isPendingVerification = false;
  TimeOfDay _selectedTime = TimeOfDay.now();

  @override
  void initState() {
    super.initState();
    _initializeUser();
    _setupStreams();
    _startAlertTimer();
  }

  void _initializeUser() {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      setState(() {
        _userName = user.displayName ?? user.email?.split('@')[0] ?? "User";
        _userEmail = user.email ?? "";
      });
    }
  }

  void _setupStreams() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    _medicationStream = _syncService.listenToMedicationLogs(user.uid);
    _connectionStream = _syncService.listenToConnections(user.uid, 'patient');
  }

  void _startAlertTimer() {
    _alertTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      _checkForAlerts();
    });
  }

  Future<void> _checkForAlerts() async {
    try {
      // This will be called to check and trigger alerts
      final now = DateTime.now();
      final currentTimeString = DateFormat('hh:mm a').format(now);
      // Check if any medication is due at current time
    } catch (e) {
      debugPrint('Error checking alerts: $e');
    }
  }

  Future<void> _saveMedication() async {
    final user = FirebaseAuth.instance.currentUser;
    if (_nameController.text.isEmpty || user == null) return;

    try {
      final now = DateTime.now();
      final scheduled = DateTime(
        now.year,
        now.month,
        now.day,
        _selectedTime.hour,
        _selectedTime.minute,
      );

      final medication = {
        'name': _nameController.text,
        'dosage': _dosageController.text,
        'strength': _strengthController.text,
        'dailyFreq': _dailyFreqController.text.isEmpty
            ? "1"
            : _dailyFreqController.text,
        'status': 'due',
        'time': DateFormat('hh:mm a').format(scheduled),
        'rawTime': scheduled,
        'patientId': user.uid,
        'patientName': _userName,
        'guardianEmail': _guardianEmail,
      };

      // TODO: Implement actual Firestore save
      _clearInputs();
      setState(() => _currentIndex = 0);
      _showSnack('Medication added successfully', kPrimaryTeal);
    } catch (e) {
      _showSnack('Error saving medication', kSoftRed);
    }
  }

  void _clearInputs() {
    _nameController.clear();
    _dosageController.clear();
    _strengthController.clear();
    _dailyFreqController.clear();
  }

  void _showSnack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  void dispose() {
    _alertTimer?.cancel();
    _syncService.dispose();
    _nameController.dispose();
    _dosageController.dispose();
    _strengthController.dispose();
    _dailyFreqController.dispose();
    _guardianController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBgGrey,
      body: SafeArea(
        child: IndexedStack(
          index: _currentIndex,
          children: [
            _buildTodayPage(),
            _buildHistoryPage(),
            _buildAddMedPage(),
            _buildProfilePage(),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildTodayPage() {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _medicationStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        final meds = snapshot.data ?? [];
        final dueMeds = meds.where((m) => m['status'] == 'due').toList();
        final dosesTaken = meds.where((m) => m['status'] == 'taken').length;
        final progress = meds.isEmpty ? 0.0 : dosesTaken / meds.length;

        return Column(
          children: [
            CustomAppBar(title: 'MED CHECK', showBackButton: false),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildProgressCard(progress, dosesTaken, meds.length),
                    const SizedBox(height: 24),
                    const Text(
                      'Today\'s Schedule',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: kNavy,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (dueMeds.isEmpty)
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 40),
                          child: Column(
                            children: [
                              Icon(
                                Icons.check_circle,
                                size: 60,
                                color: kPrimaryTeal.withOpacity(0.3),
                              ),
                              const SizedBox(height: 12),
                              const Text(
                                'All medications taken!',
                                style: TextStyle(
                                  color: Colors.grey,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      ...dueMeds.map((med) => MedicationCard(
                        time: med['time'] ?? '--:--',
                        name: med['name'] ?? 'Unknown',
                        strength: med['strength'] ?? '',
                        dosage: med['dosage'] ?? '',
                        status: med['status'] ?? 'due',
                        onConfirm: () => _handleConfirmMedication(med),
                        onSnooze: () => _handleSnoozeMedication(med),
                      )),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildHistoryPage() {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _medicationStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final meds = snapshot.data ?? [];
        final takenCount = meds.where((m) => m['status'] == 'taken').length;
        final missedCount = meds.where((m) => m['status'] == 'missed').length;

        return Column(
          children: [
            CustomAppBar(title: 'HISTORY'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: kNavy,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildStatColumn('Taken', takenCount.toString()),
                        _buildStatColumn('Missed', missedCount.toString()),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  ...meds.reversed.map((med) => _buildHistoryTile(med)),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildAddMedPage() {
    return Column(
      children: [
        CustomAppBar(title: 'ADD MEDICATION'),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildInputSection('Medication Name', _nameController,
                    'e.g. Paracetamol'),
                _buildInputSection('Dosage', _dosageController, '1 pill'),
                _buildInputSection(
                    'Strength', _strengthController, '500mg'),
                _buildInputSection('Times per day', _dailyFreqController,
                    'e.g. 3',
                    isNumeric: true),
                _buildTimeSelectorTile(),
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: _saveMedication,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: kNavy,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'Save Medication',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProfilePage() {
    return Column(
      children: [
        CustomAppBar(title: 'PROFILE'),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                const CircleAvatar(
                  radius: 50,
                  backgroundColor: kAccentBlue,
                  child: Icon(
                    Icons.person,
                    size: 50,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  _userName,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: kNavy,
                  ),
                ),
                Text(
                  _userEmail,
                  style: const TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 32),
                _buildHealthMetricsSection(),
                const SizedBox(height: 32),
                _buildGuardianLinkSection(),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHealthMetricsSection() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Health Metrics',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: kNavy,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildMetricCard(
                  'Heart Rate',
                  '72',
                  'BPM',
                  Icons.favorite,
                  Colors.red,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildMetricCard(
                  'Hydration',
                  '1.8',
                  'L',
                  Icons.water_drop,
                  Colors.blue,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildGuardianLinkSection() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Guardian Connection',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: kNavy,
            ),
          ),
          const SizedBox(height: 12),
          if (_isLinked)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: kPrimaryTeal.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: kPrimaryTeal.withOpacity(0.3),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.verified_user,
                    color: kPrimaryTeal,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'LINKED',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: kPrimaryTeal,
                          ),
                        ),
                        Text(
                          _guardianEmail,
                          style: const TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            )
          else
            TextField(
              controller: _guardianController,
              decoration: InputDecoration(
                hintText: 'Guardian email',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildInputSection(
    String label,
    TextEditingController controller,
    String hint, {
    bool isNumeric = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: kNavy,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          keyboardType: isNumeric ? TextInputType.number : TextInputType.text,
          decoration: InputDecoration(
            hintText: hint,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: kAccentBlue),
            ),
            filled: true,
            fillColor: Colors.white,
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildTimeSelectorTile() {
    return GestureDetector(
      onTap: () async {
        final time = await showTimePicker(
          context: context,
          initialTime: _selectedTime,
        );
        if (time != null) {
          setState(() => _selectedTime = time);
        }
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Reminder Time',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: kNavy,
              ),
            ),
            Text(
              _selectedTime.format(context),
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: kAccentBlue,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressCard(
    double progress,
    int taken,
    int total,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: kNavy,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 80,
            height: 80,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CircularProgressIndicator(
                  value: progress,
                  strokeWidth: 8,
                  backgroundColor: Colors.white10,
                  valueColor: const AlwaysStoppedAnimation(kPrimaryTeal),
                ),
                Text(
                  '${(progress * 100).toStringAsFixed(0)}%',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Daily Goal',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$taken / $total completed',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatColumn(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withOpacity(0.7),
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _buildHistoryTile(Map<String, dynamic> med) {
    final status = med['status'] ?? 'due';
    final statusColor = status == 'taken'
        ? kPrimaryTeal
        : status == 'missed'
            ? kSoftRed
            : Colors.grey;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 8,
          )
        ],
      ),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: statusColor.withOpacity(0.1),
          child: Icon(
            status == 'taken' ? Icons.check : Icons.close,
            color: statusColor,
          ),
        ),
        title: Text(
          med['name'] ?? 'Medication',
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: kNavy,
          ),
        ),
        subtitle: Text(
          '${med['strength'] ?? ''} • ${med['dosage'] ?? ''}',
          style: const TextStyle(fontSize: 12),
        ),
        trailing: Text(
          status.toUpperCase(),
          style: TextStyle(
            fontSize: 10,
            color: statusColor,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildMetricCard(
    String label,
    String value,
    String unit,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            unit,
            style: TextStyle(
              fontSize: 10,
              color: Colors.grey,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNav() {
    return BottomNavigationBar(
      currentIndex: _currentIndex,
      onTap: (index) => setState(() => _currentIndex = index),
      selectedItemColor: kNavy,
      unselectedItemColor: Colors.grey,
      showSelectedLabels: true,
      items: const [
        BottomNavigationBarItem(
          icon: Icon(Icons.home_filled),
          label: 'Today',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.history_rounded),
          label: 'History',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.add_circle_outline),
          label: 'Add Med',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.person_outline),
          label: 'Profile',
        ),
      ],
    );
  }

  Future<void> _handleConfirmMedication(Map<String, dynamic> med) async {
    try {
      await _notificationService.stopNotification();
      // TODO: Update medication status to 'taken'
      _showSnack('Medication marked as taken', kPrimaryTeal);
    } catch (e) {
      _showSnack('Error updating medication', kSoftRed);
    }
  }

  Future<void> _handleSnoozeMedication(Map<String, dynamic> med) async {
    try {
      await _notificationService.remindVibration();
      // TODO: Update medication time to 5 minutes later
      _showSnack('Reminder snoozed for 5 minutes', Colors.orange);
    } catch (e) {
      _showSnack('Error snoozing medication', kSoftRed);
    }
  }
}
