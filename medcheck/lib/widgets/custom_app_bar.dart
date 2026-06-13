import 'package:flutter/material.dart';

const Color kPrimaryTeal = Color(0xFF2EC4B6);
const Color kNavy = Color(0xFF1A1C5D);
const Color kBgGrey = Color(0xFFF8F9FA);
const Color kAccentBlue = Color(0xFF5A9CF0);
const Color kSoftRed = Color(0xFFFF6B6B);
const Color kLightTeal = Color(0xFFE6F7F6);

class CustomAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final String? subtitle;
  final List<Widget>? actions;
  final VoidCallback? onBackPressed;
  final bool showBackButton;

  const CustomAppBar({
    required this.title,
    this.subtitle,
    this.actions,
    this.onBackPressed,
    this.showBackButton = true,
    Key? key,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      leading: showBackButton
          ? IconButton(
              icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
              onPressed: onBackPressed ?? () => Navigator.pop(context),
            )
          : null,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          if (subtitle != null)
            Text(
              subtitle!,
              style: TextStyle(
                fontSize: 12,
                color: Colors.white.withOpacity(0.7),
              ),
            ),
        ],
      ),
      actions: actions,
      backgroundColor: kNavy,
      elevation: 0,
      centerTitle: false,
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(70);
}

class MedicationCard extends StatelessWidget {
  final String time;
  final String name;
  final String strength;
  final String dosage;
  final String status;
  final VoidCallback? onConfirm;
  final VoidCallback? onSnooze;
  final VoidCallback? onDelete;

  const MedicationCard({
    required this.time,
    required this.name,
    required this.strength,
    required this.dosage,
    required this.status,
    this.onConfirm,
    this.onSnooze,
    this.onDelete,
    Key? key,
  }) : super(key: key);

  Color get _statusColor {
    switch (status) {
      case 'taken':
        return kPrimaryTeal;
      case 'missed':
        return kSoftRed;
      default:
        return kAccentBlue;
    }
  }

  IconData get _statusIcon {
    switch (status) {
      case 'taken':
        return Icons.check_circle;
      case 'missed':
        return Icons.error;
      default:
        return Icons.schedule;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDue = status == 'due';

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 12,
            offset: const Offset(0, 6),
          )
        ],
        border: isDue
            ? Border.all(color: kAccentBlue.withOpacity(0.3), width: 2)
            : null,
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: _statusColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    time,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: _statusColor,
                      fontSize: 14,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: kNavy,
                        ),
                      ),
                      Text(
                        '$strength • $dosage',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(_statusIcon, color: _statusColor, size: 24),
              ],
            ),
            if (isDue) ...[const SizedBox(height: 12)]
            else
              const SizedBox(height: 8),
            if (isDue)
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: onConfirm,
                      icon: const Icon(Icons.check),
                      label: const Text('Taken'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: kPrimaryTeal,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onSnooze,
                      icon: const Icon(Icons.snooze),
                      label: const Text('Snooze'),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.orange),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
