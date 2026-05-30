import 'dart:async';
import 'package:flutter/material.dart';
import 'package:vibration/vibration.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// --- Theme Colors ---
const Color kPrimaryTeal = Color(0xFF2EC4B6);
const Color kNavy = Color(0xFF1A1C5D);
const Color kBgGrey = Color(0xFFF8F9FA);
const Color kAccentBlue = Color(0xFF5A9CF0);
const Color kSoftRed = Color(0xFFFF6B6B);
const Color kLightTeal = Color(0xFFE6F7F6);

class MedDashboard extends StatefulWidget {
  const MedDashboard({super.key});

  @override
  State<MedDashboard> createState() => _MedDashboardState();
}

class _MedDashboardState extends State<MedDashboard> {
  int _currentIndex = 0;
  Timer? _bgLogicTimer;
  StreamSubscription? _connectionSubscription;
  StreamSubscription? _medsSubscription;

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _dosageController = TextEditingController();
  final TextEditingController _strengthController = TextEditingController();
  final TextEditingController _dailyFreqController = TextEditingController();
  final TextEditingController _weeklyFreqController = TextEditingController();
  final TextEditingController _guardianController = TextEditingController();

  // Dynamic User Info
  String _userName = "User";
  String _userEmail = "";
  
  String _guardianEmail = "";
  bool _isLinked = false;
  bool _isPendingVerification = false;
  TimeOfDay _selectedTime = TimeOfDay.now();

  List<Map<String, dynamic>> _meds = [];

  @override
  void initState() {
    super.initState();
    _initializeUserData();
    _startBackgroundLogic();
    _listenToConnectionStatus();
    _listenToMedsFromFirestore();
  }

  @override
  void dispose() {
    _bgLogicTimer?.cancel();
    _connectionSubscription?.cancel();
    _medsSubscription?.cancel();
    _nameController.dispose();
    _dosageController.dispose();
    _strengthController.dispose();
    _dailyFreqController.dispose();
    _weeklyFreqController.dispose();
    _guardianController.dispose();
    super.dispose();
  }

  // --- Logic: Initialization & Listeners ---

  void _initializeUserData() {
    final User? user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      setState(() {
        _userName = user.displayName ?? user.email?.split('@')[0] ?? "User";
        _userEmail = user.email ?? "";
      });
    }
  }

  void _listenToConnectionStatus() {
    final User? user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    _connectionSubscription = FirebaseFirestore.instance
        .collection('connections')
        .where('patientId', isEqualTo: user.uid)
        .snapshots()
        .listen((snapshot) {
      if (snapshot.docs.isNotEmpty) {
        final data = snapshot.docs.first.data();
        setState(() {
          _guardianEmail = data['guardianEmail'] ?? "";
          _isLinked = data['status'] == 'linked';
          _isPendingVerification = data['status'] == 'pending';
        });
      } else {
        setState(() {
          _guardianEmail = "";
          _isLinked = false;
          _isPendingVerification = false;
        });
      }
    });
  }

  void _listenToMedsFromFirestore() {
    final User? user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    _medsSubscription = FirebaseFirestore.instance
        .collection('medication_logs')
        .where('patientId', isEqualTo: user.uid)
        .snapshots()
        .listen((snapshot) {
      if (mounted) {
        setState(() {
          _meds = snapshot.docs.map((doc) {
            var data = doc.data();
            data['docId'] = doc.id;
            if (data['rawTime'] != null && data['rawTime'] is Timestamp) {
              data['rawTime'] = (data['rawTime'] as Timestamp).toDate();
            }
            return data;
          }).toList();
          
          _meds.sort((a, b) {
             DateTime da = a['rawTime'] is DateTime ? a['rawTime'] : DateTime.now();
             DateTime db = b['rawTime'] is DateTime ? b['rawTime'] : DateTime.now();
             return da.compareTo(db);
          });
        });
      }
    });
  }

  // --- LOGIC: Sync & State Actions ---

  Future<void> _syncMedicationToCloud(Map<String, dynamic> med) async {
    final User? user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      String docId = med['docId'] ?? FirebaseFirestore.instance.collection('medication_logs').doc().id;
      String description = "${med['strength'] ?? ''} • ${med['dosage'] ?? ''} • ${med['dailyFreq'] ?? '1'}x daily";

      await FirebaseFirestore.instance.collection('medication_logs').doc(docId).set({
        ...med,
        'docId': docId,
        'description': description,
        'patientId': user.uid,
        'patientName': _userName,
        'guardianEmail': _guardianEmail,
        'lastUpdated': FieldValue.serverTimestamp(),
        'rawTime': med['rawTime'] is DateTime ? Timestamp.fromDate(med['rawTime']) : med['rawTime'],
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint("Sync Error: $e");
    }
  }

  Future<void> _deleteMedication(String? docId) async {
    if (docId == null) return;
    try {
      await FirebaseFirestore.instance.collection('medication_logs').doc(docId).delete();
      _showSnack("Medication log removed", kSoftRed);
    } catch (e) {
      _showSnack("Error deleting log", kSoftRed);
    }
  }

  Future<void> _requestGuardianLink() async {
    final String email = _guardianController.text.trim();
    final User? user = FirebaseAuth.instance.currentUser;

    if (email.isEmpty || !email.contains('@')) {
      _showSnack("Please enter a valid email", Colors.orange);
      return;
    }

    if (user != null) {
      try {
        await FirebaseFirestore.instance.collection('connections').add({
          'patientId': user.uid,
          'patientEmail': user.email,
          'patientName': _userName,
          'guardianEmail': email,
          'status': 'pending',
          'createdAt': FieldValue.serverTimestamp(),
        });
        _guardianController.clear();
        _showSnack("Link request sent to $email", kPrimaryTeal);
      } catch (e) {
        _showSnack("Failed to send request", kSoftRed);
      }
    }
  }

  void _startBackgroundLogic() {
    _bgLogicTimer = Timer.periodic(const Duration(seconds: 10), (timer) async {
      final now = DateTime.now();
      final currentTimeString = DateFormat('hh:mm a').format(now);

      for (int i = 0; i < _meds.length; i++) {
        if (_meds[i]['status'] == 'due') {
          if (_meds[i]['rawTime'] != null && _meds[i]['rawTime'] is DateTime) {
            if (now.difference(_meds[i]['rawTime']).inMinutes >= 60) {
              _meds[i]['status'] = 'missed';
              _syncMedicationToCloud(_meds[i]);
              Vibration.cancel();
              continue;
            }
          }

          if (_meds[i]['time'] == currentTimeString) {
              if (await Vibration.hasVibrator() ?? false) {
                Vibration.vibrate(pattern: [0, 500, 200, 500]);
              }
          }
        }
      }
    });
  }

  void _saveMedication() async {
    final User? user = FirebaseAuth.instance.currentUser;
    if (_nameController.text.isNotEmpty && user != null) {
      final now = DateTime.now();
      final scheduled = DateTime(now.year, now.month, now.day, _selectedTime.hour, _selectedTime.minute);
      
      final newMed = {
        'patientId': user.uid,
        'time': _formatTimeOfDay(_selectedTime),
        'name': _nameController.text,
        'dosage': _dosageController.text,
        'strength': _strengthController.text,
        'dailyFreq': _dailyFreqController.text.isEmpty ? "1" : _dailyFreqController.text,
        'weeklyFreq': _weeklyFreqController.text.isEmpty ? "7" : _weeklyFreqController.text,
        'status': 'due',
        'date': DateFormat('MMM dd').format(now),
        'rawTime': scheduled,
      };

      await _syncMedicationToCloud(newMed);
      
      setState(() {
        _currentIndex = 0;
      });
      _clearInputs();
    }
  }

  void _snoozeMedication(int index) {
    Vibration.cancel();
    final snoozedTime = DateTime.now().add(const Duration(minutes: 5));
    
    Map<String, dynamic> updatedMed = Map.from(_meds[index]);
    updatedMed['time'] = DateFormat('hh:mm a').format(snoozedTime);
    updatedMed['rawTime'] = snoozedTime;
    updatedMed['status'] = 'due';

    _syncMedicationToCloud(updatedMed);
  }

  Future<void> _handleLogout() async {
    await FirebaseAuth.instance.signOut();
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
  }

  // --- UI Helpers ---

  void _clearInputs() {
    _nameController.clear();
    _dosageController.clear();
    _strengthController.clear();
    _dailyFreqController.clear();
    _weeklyFreqController.clear();
  }

  String _formatTimeOfDay(TimeOfDay tod) {
    final now = DateTime.now();
    final dt = DateTime(now.year, now.month, now.day, tod.hour, tod.minute);
    return DateFormat('hh:mm a').format(dt);
  }

  void _showSnack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: color, behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> pages = [
      _buildTodayPage(),
      _buildHistoryPage(),
      _buildAddMedPage(),
      _buildProfilePage(),
    ];

    return Scaffold(
      backgroundColor: kBgGrey,
      body: SafeArea(
        child: IndexedStack(index: _currentIndex, children: pages),
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  // --- UI SECTIONS ---

  Widget _buildTodayPage() {
    int dosesTaken = _meds.where((m) => m['status'] == 'taken').length;
    double progress = _meds.isEmpty ? 0 : dosesTaken / _meds.length;

    return Column(
      children: [
        _buildCommonAppBar('MED CHECK'),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildProgressCard(progress, dosesTaken, _meds.length),
                const SizedBox(height: 32),
                const Text('Your Schedule', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: kNavy)),
                const SizedBox(height: 16),
                if (_meds.isEmpty) 
                   const Center(child: Padding(padding: EdgeInsets.only(top: 40), child: Text("No medication reminders yet.", style: TextStyle(color: Colors.grey)))),
                ..._meds.where((m) => m['status'] == 'due').map((med) => _buildMedCard(med, _meds.indexOf(med))),
                const SizedBox(height: 80),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHistoryPage() {
    return Column(
      children: [
        _buildCommonAppBar('HISTORY'),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(color: kNavy, borderRadius: BorderRadius.circular(24)),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildStatColumn("Taken", _meds.where((m) => m['status'] == 'taken').length.toString()),
                    _buildStatColumn("Missed", _meds.where((m) => m['status'] == 'missed').length.toString()),
                  ],
                ),
              ),
              const SizedBox(height: 32),
              const Text("Swipe left to delete logs", style: TextStyle(fontSize: 12, color: Colors.grey, fontStyle: FontStyle.italic)),
              const SizedBox(height: 8),
              ..._meds.reversed.map((med) => _buildHistoryItem(med)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAddMedPage() {
    return Column(
      children: [
        _buildCommonAppBar('NEW MEDICATION'),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildInputLabel("Medication Name"),
                TextField(controller: _nameController, decoration: _fieldDecoration("e.g. Paracetamol")),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      _buildInputLabel("Dosage"),
                      TextField(controller: _dosageController, decoration: _fieldDecoration("1 pill")),
                    ])),
                    const SizedBox(width: 16),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      _buildInputLabel("Strength"),
                      TextField(controller: _strengthController, decoration: _fieldDecoration("500mg")),
                    ])),
                  ],
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      _buildInputLabel("Times per day"),
                      TextField(controller: _dailyFreqController, keyboardType: TextInputType.number, decoration: _fieldDecoration("e.g. 3")),
                    ])),
                    const SizedBox(width: 16),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      _buildInputLabel("Times per week"),
                      TextField(controller: _weeklyFreqController, keyboardType: TextInputType.number, decoration: _fieldDecoration("e.g. 7")),
                    ])),
                  ],
                ),
                const SizedBox(height: 24),
                _buildTimePicker(),
                const SizedBox(height: 40),
                SizedBox(width: double.infinity, height: 60, child: ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: kNavy, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))), onPressed: _saveMedication, child: const Text("Save Reminder", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)))),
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
        _buildCommonAppBar('MY PROFILE'),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const CircleAvatar(radius: 40, backgroundColor: Color(0xFFE5B08D), child: Icon(Icons.person, size: 40, color: Colors.white)),
                const SizedBox(height: 12),
                Text(_userName, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: kNavy)),
                Text(_userEmail, style: const TextStyle(color: Colors.grey)),
                const SizedBox(height: 32),
                Row(children: [
                  _buildMetricCard("HEART RATE", "72", "BPM", Icons.favorite, Colors.redAccent),
                  const SizedBox(width: 16),
                  _buildMetricCard("HYDRATION", "1.8", "L", Icons.water_drop, Colors.blue),
                ]),
                const SizedBox(height: 40),
                const Align(alignment: Alignment.centerLeft, child: Text("Guardian Link", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: kNavy))),
                const SizedBox(height: 16),
                if (_isLinked) _buildGuardianStatusTile("LINKED", kPrimaryTeal) else if (_isPendingVerification) _buildGuardianStatusTile("PENDING CONFIRMATION", Colors.orangeAccent) else _buildLinkEntryField(),
                const SizedBox(height: 40),
                SizedBox(width: double.infinity, height: 55, child: OutlinedButton.icon(style: OutlinedButton.styleFrom(side: const BorderSide(color: kSoftRed), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))), onPressed: _handleLogout, icon: const Icon(Icons.logout, color: kSoftRed), label: const Text("Logout", style: TextStyle(color: kSoftRed, fontWeight: FontWeight.bold)))),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLinkEntryField() {
    return Column(children: [
      TextField(controller: _guardianController, decoration: _fieldDecoration("Guardian Email").copyWith(prefixIcon: const Icon(Icons.alternate_email))),
      const SizedBox(height: 16),
      SizedBox(width: double.infinity, height: 55, child: ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: kNavy, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))), onPressed: _requestGuardianLink, child: const Text("Link via Email", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))))
    ]);
  }

  Widget _buildGuardianStatusTile(String status, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(20), border: Border.all(color: color.withOpacity(0.3))),
      child: Row(children: [
        Icon(Icons.verified_user_outlined, color: color),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(status, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: color)), Text(_guardianEmail, style: const TextStyle(fontWeight: FontWeight.bold, color: kNavy))])),
        IconButton(onPressed: () async {
          final user = FirebaseAuth.instance.currentUser;
          if (user != null) {
            var snapshot = await FirebaseFirestore.instance.collection('connections').where('patientId', isEqualTo: user.uid).get();
            for (var doc in snapshot.docs) { await doc.reference.delete(); }
          }
        }, icon: const Icon(Icons.link_off, color: Colors.grey))
      ]),
    );
  }

  Widget _buildMedCard(Map<String, dynamic> med, int index) {
    bool isDue = med['status'] == 'due';
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white, 
        borderRadius: BorderRadius.circular(24), 
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4))],
        border: isDue ? Border.all(color: kAccentBlue.withOpacity(0.5), width: 1.5) : null
      ),
      child: Column(children: [
        Row(children: [
          Text(med['time'], style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
          const SizedBox(width: 15),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(med['name'] ?? "Unknown", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: kNavy)), Text("${med['strength'] ?? ''} • ${med['dosage'] ?? ''} • ${med['dailyFreq'] ?? ''}x daily", style: const TextStyle(color: Colors.grey, fontSize: 13))])),
          if (med['status'] == 'taken') const Icon(Icons.check_circle, color: kPrimaryTeal),
          if (med['status'] == 'missed') const Icon(Icons.error, color: kSoftRed),
        ]),
        if (isDue) ...[
          const Divider(height: 30),
          Row(children: [
            Expanded(child: ElevatedButton(
              onPressed: () async { 
                Vibration.cancel(); 
                
                // FIX: Update local data directly before syncing to prevent stream overwrite flicker
                setState(() {
                  med['status'] = 'taken';
                });

                Map<String, dynamic> updated = Map.from(med); 
                updated['status'] = 'taken'; 

                await _syncMedicationToCloud(updated); 
              }, 
              style: ElevatedButton.styleFrom(backgroundColor: kPrimaryTeal.withOpacity(0.1), elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))), 
              child: const Text("Confirm", style: TextStyle(color: kPrimaryTeal, fontWeight: FontWeight.bold)))),
            const SizedBox(width: 10),
            Expanded(child: OutlinedButton(onPressed: () => _snoozeMedication(index), style: OutlinedButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))), child: const Text("Snooze"))),
          ])
        ]
      ]),
    );
  }

  Widget _buildHistoryItem(Map<String, dynamic> med) {
    Color statusColor = med['status'] == 'taken' ? kPrimaryTeal : (med['status'] == 'missed' ? kSoftRed : Colors.grey);
    
    return Dismissible(
      key: Key(med['docId'] ?? med['rawTime'].toString()),
      direction: DismissDirection.endToStart,
      onDismissed: (direction) => _deleteMedication(med['docId']),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        margin: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(color: kSoftRed, borderRadius: BorderRadius.circular(16)),
        child: const Icon(Icons.delete_forever, color: Colors.white),
      ),
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          leading: CircleAvatar(
            backgroundColor: statusColor.withOpacity(0.1), 
            child: Icon(med['status'] == 'taken' ? Icons.check : Icons.close, color: statusColor, size: 18)
          ),
          title: Text(med['name'] ?? "Medication", style: const TextStyle(fontWeight: FontWeight.bold, color: kNavy)),
          subtitle: Text("${med['strength'] ?? ''} • ${med['dosage'] ?? ''}\n${med['date'] ?? ''}"),
          trailing: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(med['time'] ?? "--:--", style: const TextStyle(fontWeight: FontWeight.bold, color: kNavy)),
              Text(med['status'].toString().toUpperCase(), style: TextStyle(fontSize: 10, color: statusColor, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomNav() => BottomNavigationBar(currentIndex: _currentIndex, onTap: (i) => setState(() => _currentIndex = i), selectedItemColor: kNavy, unselectedItemColor: Colors.grey, showSelectedLabels: true, showUnselectedLabels: true, type: BottomNavigationBarType.fixed, items: const [
    BottomNavigationBarItem(icon: Icon(Icons.home_filled), label: "Today"),
    BottomNavigationBarItem(icon: Icon(Icons.history_rounded), label: "History"),
    BottomNavigationBarItem(icon: Icon(Icons.add_circle_outline), label: "Add Med"),
    BottomNavigationBarItem(icon: Icon(Icons.person_outline), label: "Profile"),
  ]);

  Widget _buildInputLabel(String text) => Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(text, style: const TextStyle(fontWeight: FontWeight.bold, color: kNavy)));
  
  InputDecoration _fieldDecoration(String hint) => InputDecoration(
    hintText: hint, 
    filled: true, 
    fillColor: Colors.white, 
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade200)), 
    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade200)),
    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: kAccentBlue)),
  );

  Widget _buildStatColumn(String label, String val) => Column(children: [Text(val, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.white)), Text(label, style: const TextStyle(color: Colors.white60))]);
  
  Widget _buildTimePicker() => ListTile(
  tileColor: Colors.white, 
  shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(12), 
    side: BorderSide(color: Colors.grey.shade200),
  ), 
  title: const Text("Reminder Time"), 
  trailing: Text(
    _selectedTime.format(context), 
    style: const TextStyle(fontWeight: FontWeight.bold, color: kAccentBlue),
  ), 
  onTap: () async {
    final t = await showTimePicker(context: context, initialTime: _selectedTime);
    if (t != null) setState(() => _selectedTime = t);
  });
  
  Widget _buildProgressCard(double prog, int taken, int total) => Container(padding: const EdgeInsets.all(24), decoration: BoxDecoration(color: kNavy, borderRadius: BorderRadius.circular(28)), child: Row(children: [
    Stack(alignment: Alignment.center, children: [SizedBox(height: 65, width: 65, child: CircularProgressIndicator(value: prog, color: kPrimaryTeal, backgroundColor: Colors.white10, strokeWidth: 7)), Text("$taken/$total", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))]),
    const SizedBox(width: 20),
    const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text("Daily Goal", style: TextStyle(color: Colors.white70)), Text("Keep it up!", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold))]))
  ]));
  
  Widget _buildMetricCard(String label, String val, String unit, IconData icon, Color color) => Expanded(child: Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: Colors.white, border: Border.all(color: Colors.grey.shade100), borderRadius: BorderRadius.circular(24)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Row(children: [Icon(icon, color: color, size: 14), const SizedBox(width: 4), Text(label, style: const TextStyle(fontSize: 10, color: Colors.grey, fontWeight: FontWeight.bold))]), const SizedBox(height: 8), Row(children: [Text(val, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: kNavy)), Text(unit, style: const TextStyle(color: Colors.grey, fontSize: 12))])])));
  
  Widget _buildCommonAppBar(String title) => Container(padding: const EdgeInsets.symmetric(vertical: 16), child: Center(child: Text(title, style: const TextStyle(color: kNavy, fontWeight: FontWeight.bold, fontSize: 13, letterSpacing: 1.5))));
}