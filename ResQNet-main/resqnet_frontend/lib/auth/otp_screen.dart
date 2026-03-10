import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../hospital/hospital_home_screen.dart';

class OtpScreen extends StatefulWidget {
  final String phone;
  final bool isRegisterFlow;

  const OtpScreen({
    super.key,
    required this.phone,
    this.isRegisterFlow = true,
  });

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen>
    with SingleTickerProviderStateMixin {
  final List<TextEditingController> _controllers =
      List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _focusNodes = List.generate(6, (_) => FocusNode());

  bool _isLoading = false;
  int _secondsRemaining = 120;
  Timer? _timer;

  final String baseUrl = "http://192.168.1.56:5000";

  late AnimationController _animController;
  late Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _startTimer();

    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _fade = CurvedAnimation(parent: _animController, curve: Curves.easeIn);
    _animController.forward();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _animController.dispose();
    for (var node in _focusNodes) {
      node.dispose();
    }
    super.dispose();
  }

  /* ================= TIMER ================= */

  void _startTimer() {
    _secondsRemaining = 120;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsRemaining == 0) {
        timer.cancel();
      } else {
        setState(() => _secondsRemaining--);
      }
    });
  }

  String get _otp => _controllers.map((c) => c.text).join();

  /* ================= VERIFY ================= */

  Future<void> _verifyOtp() async {
    if (_otp.length != 6) {
      _showDialog("Invalid OTP", "Enter complete 6 digit OTP");
      return;
    }

    if (_secondsRemaining == 0) {
      _showDialog("Expired", "Request new OTP");
      return;
    }

    setState(() => _isLoading = true);

    try {
      final response = await http.post(
        Uri.parse("$baseUrl/api/auth/verify-otp"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "phone": widget.phone,
          "otp": _otp,
        }),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        final role = data["account"]?["role"];
        final hospitalName = data["account"]?["hospitalName"] ?? "Hospital";
        final hospitalId = data["account"]?["_id"];

        if (role == "hospital") {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => HospitalHomeScreen(
                hospitalName: hospitalName,
                hospitalId: hospitalId,
              ),
            ),
          );
        } else {
          Navigator.popUntil(context, (route) => route.isFirst);
        }
      } else {
        _showDialog("Error", data["message"] ?? "Invalid OTP");
      }
    } catch (e) {
      _showDialog("Error", "Server connection failed");
    }

    setState(() => _isLoading = false);
  }

  /* ================= RESEND ================= */

  Future<void> _resendOtp() async {
    try {
      final endpoint = widget.isRegisterFlow
          ? "$baseUrl/api/auth/resend-register-otp"
          : "$baseUrl/api/auth/send-otp";

      final response = await http.post(
        Uri.parse(endpoint),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"phone": widget.phone}),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        _startTimer();
        _showDialog("OTP Sent", data["message"] ?? "New OTP sent");
      } else {
        _showDialog("Error", data["message"] ?? "Failed");
      }
    } catch (e) {
      _showDialog("Error", "Server connection failed");
    }
  }

  /* ================= DIALOG ================= */

  void _showDialog(String title, String msg) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(title),
        content: Text(msg),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("OK"),
          )
        ],
      ),
    );
  }

  /* ================= OTP BOX ================= */

  Widget _buildOtpBox(int index) {
    return Expanded(
      child: Container(
        height: 65,
        margin: const EdgeInsets.symmetric(horizontal: 6),
        child: TextField(
          controller: _controllers[index],
          focusNode: _focusNodes[index],
          keyboardType: TextInputType.number,
          textAlign: TextAlign.center,
          maxLength: 1,
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          decoration: InputDecoration(
            counterText: "",
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18),
              borderSide: const BorderSide(color: Colors.blue, width: 2),
            ),
          ),
          onChanged: (value) {
            if (value.isNotEmpty && index < 5) {
              FocusScope.of(context).requestFocus(_focusNodes[index + 1]);
            } else if (value.isEmpty && index > 0) {
              FocusScope.of(context).requestFocus(_focusNodes[index - 1]);
            }
          },
        ),
      ),
    );
  }

  /* ================= UI ================= */

  @override
  Widget build(BuildContext context) {
    final minutes = _secondsRemaining ~/ 60;
    final seconds = _secondsRemaining % 60;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF4facfe), Color(0xFF00f2fe)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Center(
          child: FadeTransition(
            opacity: _fade,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Container(
                padding: const EdgeInsets.all(30),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(.95),
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: const [
                    BoxShadow(
                        color: Colors.black12,
                        blurRadius: 25,
                        offset: Offset(0, 15))
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.verified_user,
                        size: 65, color: Colors.blue),
                    const SizedBox(height: 15),
                    const Text(
                      "Verify OTP",
                      style:
                          TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "Sent to ${widget.phone}",
                      style: TextStyle(
                        color: Colors.grey.shade600,
                      ),
                    ),
                    const SizedBox(height: 35),
                    Row(
                      children: List.generate(6, (i) => _buildOtpBox(i)),
                    ),
                    const SizedBox(height: 25),
                    _secondsRemaining > 0
                        ? Text(
                            "Expires in $minutes:${seconds.toString().padLeft(2, '0')}",
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          )
                        : TextButton(
                            onPressed: _resendOtp,
                            child: const Text(
                              "Resend OTP",
                              style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.blue),
                            ),
                          ),
                    const SizedBox(height: 30),
                    SizedBox(
                      width: double.infinity,
                      height: 55,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.deepPurple,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18)),
                        ),
                        onPressed: _isLoading || _secondsRemaining == 0
                            ? null
                            : _verifyOtp,
                        child: _isLoading
                            ? const CircularProgressIndicator(
                                color: Colors.white)
                            : const Text(
                                "VERIFY OTP",
                                style: TextStyle(fontSize: 18),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
