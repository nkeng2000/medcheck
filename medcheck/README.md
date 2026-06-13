# MedCheck - Patient Medication Monitoring System

A comprehensive Flutter application for tracking medication adherence between patients and their guardians.

## Features

### Patient Features
- 📅 **Medication Management**: Add, edit, and delete medications
- 🔔 **Smart Reminders**: Customizable medication reminders with vibration and ringtone alerts
- 📊 **Daily Progress**: Track medication adherence with visual progress indicators
- 🏥 **Guardian Connection**: Link with guardians to share medication status
- 💓 **Health Metrics**: Monitor heart rate and hydration levels
- 📱 **Real-time Sync**: Firestore-based real-time data synchronization

### Guardian Features
- 👥 **Patient Circle**: Monitor multiple patients' medication adherence
- 🚨 **Activity Center**: Real-time alerts for due and missed medications
- 📈 **Compliance Reports**: View adherence statistics and trends
- ☎️ **Quick Contact**: Call patients directly from the app
- 🔗 **Patient Requests**: Accept or decline patient connection requests

### Technical Highlights
- ✅ **Robust Sync Service**: Debounced Firestore listeners for optimized performance
- ✅ **Notification System**: Vibration patterns and audio alerts
- ✅ **Real-time Updates**: Stream-based data synchronization
- ✅ **Error Handling**: Automatic retry logic for failed operations
- ✅ **Firebase Authentication**: Secure user authentication

## Installation

1. Clone the repository:
```bash
git clone https://github.com/nkeng2000/medcheck.git
cd medcheck/medcheck
```

2. Install dependencies:
```bash
flutter pub get
```

3. Configure Firebase:
   - Set up Firebase project at [Firebase Console](https://console.firebase.google.com)
   - Download `google-services.json` (Android) and `GoogleService-Info.plist` (iOS)
   - Place them in the appropriate directories

4. Run the app:
```bash
flutter run
```

## Project Structure

```
medcheck/
├── lib/
│   ├── main.dart                 # App entry point
│   ├── services/
│   │   ├── sync_service.dart     # Firestore sync with debouncing
│   │   ├── notification_service.dart  # Audio and vibration alerts
│   │   └── health_service.dart   # Health metrics tracking
│   ├── widgets/
│   │   └── custom_app_bar.dart   # Reusable UI components
│   └── screen/
│       ├── patient/
│       │   ├── dasboard.dart     # Original patient dashboard
│       │   └── dasboard_v2.dart  # Improved patient dashboard
│       └── guardian/
│           └── guardian.dart     # Guardian dashboard
├── pubspec.yaml                  # Dependencies
└── README.md
```

## Key Improvements

### 1. Sync Issues Fixed
- **Debounced Listeners**: Implemented debouncing in `SyncService` to prevent rapid updates
- **Batch Operations**: Group multiple updates into single batch writes
- **Error Handling**: Automatic retry logic for failed sync operations
- **Stream Management**: Proper cleanup of subscriptions in `dispose()`

### 2. Enhanced UI
- **Modern Design**: Custom app bars, medication cards, and progress indicators
- **Better Typography**: Consistent fonts and spacing
- **Responsive Layout**: Proper handling of different screen sizes
- **Visual Feedback**: Loading states and smooth transitions

### 3. Notification System
- **Audio Alerts**: Ringtone plays when medication is due
- **Vibration Patterns**: Custom vibration sequences for alerts
- **Fallback Support**: Vibration when audio is unavailable
- **Cancellable**: Alerts can be dismissed on confirmation

### 4. New Features
- **Health Metrics**: Track heart rate and hydration
- **Compliance Charts**: Visual representation of adherence
- **Emergency Contacts**: Quick call feature for guardians
- **Activity Timeline**: Detailed medication event history

## Configuration

### Firebase Rules
```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /users/{userId} {
      allow read, write: if request.auth.uid == userId;
    }
    match /medication_logs/{document=**} {
      allow read, write: if request.auth != null;
    }
    match /connections/{document=**} {
      allow read, write: if request.auth != null;
    }
  }
}
```

## Dependencies

- `firebase_core`: Firebase initialization
- `firebase_auth`: User authentication
- `cloud_firestore`: Real-time database
- `vibration`: Haptic feedback
- `audioplayers`: Audio playback
- `intl`: Date and time formatting
- `geolocator`: Location services
- `fl_chart`: Data visualization

## Contributing

Contributions are welcome! Please submit pull requests with:
- Clear commit messages
- Tests for new features
- Updated documentation

## License

MIT License - See LICENSE file for details

## Support

For issues and questions, please create a GitHub issue or contact the development team.
