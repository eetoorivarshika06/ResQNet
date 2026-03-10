import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:google_fonts/google_fonts.dart';

class CompletedRequestsScreen extends StatefulWidget {
  final String hospitalId;

  const CompletedRequestsScreen({
    super.key,
    required this.hospitalId,
  });

  @override
  State<CompletedRequestsScreen> createState() =>
      _CompletedRequestsScreenState();
}

class _CompletedRequestsScreenState extends State<CompletedRequestsScreen>
    with TickerProviderStateMixin {
  final String baseUrl = "http://192.168.1.56:5000";

  bool isLoading = true;

  List<Map<String, dynamic>> completedRequests = [];
  List<Map<String, dynamic>> filteredRequests = [];

  final TextEditingController searchController = TextEditingController();

  late AnimationController listController;
  late AnimationController headerController;

  @override
  void initState() {
    super.initState();
    listController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900));

    headerController =
        AnimationController(vsync: this, duration: const Duration(seconds: 3))
          ..repeat(reverse: true);

    fetchCompleted();
  }

  @override
  void dispose() {
    listController.dispose();
    headerController.dispose();
    searchController.dispose();
    super.dispose();
  }

  String formatToIndianTime(String utcTime) {
    DateTime utcDate = DateTime.parse(utcTime);
    DateTime localDate = utcDate.toLocal();

    return "${localDate.day}/${localDate.month}/${localDate.year} "
        "${localDate.hour}:${localDate.minute.toString().padLeft(2, '0')}";
  }

  Future<void> fetchCompleted() async {
    try {
      final response = await http.get(
        Uri.parse("$baseUrl/api/auth/hospital/${widget.hospitalId}/completed"),
      );

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);

        List<Map<String, dynamic>> data = [];

        if (decoded is List) {
          data = List<Map<String, dynamic>>.from(decoded);
        } else if (decoded is Map && decoded["data"] is List) {
          data = List<Map<String, dynamic>>.from(decoded["data"]);
        } else {
          debugPrint("Unexpected API response format");
        }

        data.sort((a, b) {
          DateTime dateA = DateTime.parse(a["updatedAt"]);
          DateTime dateB = DateTime.parse(b["updatedAt"]);
          return dateB.compareTo(dateA);
        });

        setState(() {
          completedRequests = data;
          filteredRequests = data;
          isLoading = false;
        });

        listController.forward();
      } else {
        debugPrint("Server error: ${response.statusCode}");
      }
    } catch (e) {
      debugPrint("Error: $e");
    }
  }

  void filterCases(String query) {
    setState(() {
      filteredRequests = completedRequests.where((req) {
        final name = (req["patientName"] ?? "").toString().toLowerCase();
        return name.contains(query.toLowerCase());
      }).toList();
    });
  }

  Widget animatedItem(Widget child, int index) {
    final animation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: listController,
        curve: Interval(index * 0.08, 1, curve: Curves.easeOutBack),
      ),
    );

    return ScaleTransition(
      scale: animation,
      child: FadeTransition(
        opacity: animation,
        child: child,
      ),
    );
  }

  Widget info(String title, String? value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Text(
            "$title: ",
            style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
          ),
          Expanded(
            child: Text(
              value ?? "",
              style: GoogleFonts.poppins(color: Colors.grey[700]),
            ),
          ),
        ],
      ),
    );
  }

  Widget premiumCard(Map<String, dynamic> req) {
    final ambulance = req["ambulanceId"];

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, 10),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF43A047), Color(0xFF81C784)],
              ),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(24),
                bottomRight: Radius.circular(24),
              ),
            ),
            child: Text(
              "COMPLETED",
              style: GoogleFonts.poppins(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                letterSpacing: 1,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  req["patientName"] ?? "",
                  style: GoogleFonts.poppins(
                    fontSize: 21,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 12),
                info("Emergency", req["emergencyType"]?.toString()),
                info("Ambulance", ambulance?["fullName"]?.toString()),
                info("Vehicle", ambulance?["vehicleNumber"]?.toString()),
                info("Phone", ambulance?["phone"]?.toString()),
                const SizedBox(height: 12),
                Text(
                  "Completed At: ${formatToIndianTime(req["updatedAt"])}",
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    color: Colors.grey,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget shimmerLoader() {
    return const Center(child: CircularProgressIndicator());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5FB),
      appBar: AppBar(
        title: Text(
          "Completed Cases",
          style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
        ),
        centerTitle: true,
      ),
      body: isLoading
          ? shimmerLoader()
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween<double>(begin: 0.7, end: 1.0),
                    duration: const Duration(milliseconds: 700),
                    curve: Curves.elasticOut,
                    builder: (_, double v, child) =>
                        Transform.scale(scale: v, child: child),
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(22),
                        color: Colors.green,
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.check_circle,
                              color: Colors.white, size: 34),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              "Total Completed Cases\n${filteredRequests.length}",
                              style: GoogleFonts.poppins(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: filteredRequests.isEmpty
                      ? Center(
                          child: Text(
                            "No Completed Cases Found",
                            style: GoogleFonts.poppins(fontSize: 16),
                          ),
                        )
                      : ListView.builder(
                          itemCount: filteredRequests.length,
                          itemBuilder: (_, index) {
                            return animatedItem(
                              premiumCard(filteredRequests[index]),
                              index,
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }
}
