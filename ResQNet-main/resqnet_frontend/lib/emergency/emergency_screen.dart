import 'package:flutter/material.dart';

class EmergencyScreen extends StatelessWidget {
  const EmergencyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        centerTitle: true,
        title: const Text("Emergency Services"),
        backgroundColor: const Color(0xFFD32F2F),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFD32F2F), Color(0xFFF44336)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              const SizedBox(height: 10),
              _buildEmergencyCard(
                context,
                icon: Icons.local_hospital,
                title: "Request Ambulance",
                subtitle: "Find nearest available ambulance",
                color: Colors.red,
                onTap: () {
                  // Navigate to ambulance screen
                },
              ),
              _buildEmergencyCard(
                context,
                icon: Icons.apartment,
                title: "Nearby Hospitals",
                subtitle: "Locate hospitals around you",
                color: Colors.blue,
                onTap: () {},
              ),
              _buildEmergencyCard(
                context,
                icon: Icons.medical_services,
                title: "ICU Availability",
                subtitle: "Check ICU bed availability",
                color: Colors.green,
                onTap: () {},
              ),
              _buildEmergencyCard(
                context,
                icon: Icons.local_pharmacy,
                title: "Medical Stores",
                subtitle: "Find nearby pharmacies",
                color: Colors.purple,
                onTap: () {},
              ),
              const SizedBox(height: 30),
              const Text(
                "Quick Help Saves Lives",
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                ),
              )
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmergencyCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Ink(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 12,
                  offset: const Offset(0, 6),
                )
              ],
            ),
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Container(
                  height: 54,
                  width: 54,
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: color, size: 28),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.arrow_forward_ios,
                    size: 16, color: Colors.grey)
              ],
            ),
          ),
        ),
      ),
    );
  }
}
