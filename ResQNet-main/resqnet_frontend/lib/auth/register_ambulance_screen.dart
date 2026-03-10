import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:file_picker/file_picker.dart';
import 'package:country_picker/country_picker.dart';
import 'otp_screen.dart';

class RegisterAmbulanceScreen extends StatefulWidget {
  const RegisterAmbulanceScreen({super.key});

  @override
  State<RegisterAmbulanceScreen> createState() =>
      _RegisterAmbulanceScreenState();
}

class _RegisterAmbulanceScreenState extends State<RegisterAmbulanceScreen> {
  final _formKey = GlobalKey<FormState>();

  final _fullName = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _phone = TextEditingController();
  final _licenseNumber = TextEditingController();
  final _vehicleNumber = TextEditingController();

  Country _country = Country.parse("IN");

  bool _loading = false;
  bool _hidePass = true;

  Uint8List? _license;
  Uint8List? _rc;
  Uint8List? _permit;

  String? _licenseName;
  String? _rcName;
  String? _permitName;

  /// FILE PICK
  Future<void> pickFile(String type) async {
    final result = await FilePicker.platform.pickFiles(withData: true);
    if (result == null) return;

    setState(() {
      if (type == "license") {
        _license = result.files.first.bytes;
        _licenseName = result.files.first.name;
      }
      if (type == "rc") {
        _rc = result.files.first.bytes;
        _rcName = result.files.first.name;
      }
      if (type == "permit") {
        _permit = result.files.first.bytes;
        _permitName = result.files.first.name;
      }
    });
  }

  /// REGISTER API
  Future<void> register() async {
    if (!_formKey.currentState!.validate()) return;

    if (_license == null || _rc == null || _permit == null) {
      showMsg("Upload all documents");
      return;
    }

    setState(() => _loading = true);

    try {
      var request = http.MultipartRequest(
        "POST",
        Uri.parse("http://192.168.1.56:5000/api/auth/register/ambulance"),
      );

      request.fields["fullName"] = _fullName.text.trim();
      request.fields["email"] = _email.text.trim();
      request.fields["password"] = _password.text.trim();
      request.fields["phone"] = "+${_country.phoneCode}${_phone.text}";
      request.fields["licenseNumber"] = _licenseNumber.text.trim();
      request.fields["vehicleNumber"] = _vehicleNumber.text.trim();

      request.files.add(http.MultipartFile.fromBytes("license", _license!,
          filename: _licenseName));
      request.files
          .add(http.MultipartFile.fromBytes("rc", _rc!, filename: _rcName));
      request.files.add(http.MultipartFile.fromBytes("permit", _permit!,
          filename: _permitName));

      final res = await request.send();
      final body = await res.stream.bytesToString();
      final decoded = jsonDecode(body);

      if (res.statusCode == 200) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => OtpScreen(
              phone: "+${_country.phoneCode}${_phone.text}",
              isRegisterFlow: true,
            ),
          ),
        );
      } else {
        showMsg(decoded["message"] ?? "Registration failed");
      }
    } catch (e) {
      showMsg("Server error");
    }

    setState(() => _loading = false);
  }

  /// MESSAGE
  void showMsg(String msg) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        content: Text(msg),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context), child: const Text("OK"))
        ],
      ),
    );
  }

  /// COUNTRY PICKER
  void pickCountry() {
    showCountryPicker(
      context: context,
      showPhoneCode: true,
      onSelect: (c) => setState(() => _country = c),
    );
  }

  /// INPUT DECORATION
  InputDecoration input(String hint, IconData icon) {
    return InputDecoration(
      hintText: hint,
      prefixIcon: Icon(icon),
      filled: true,
      fillColor: Colors.white.withOpacity(.15),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide.none,
      ),
    );
  }

  /// GAP
  Widget gap([double h = 16]) => SizedBox(height: h);

  /// TEXT FIELD
  Widget field(TextEditingController c, String hint, IconData icon) {
    return TextFormField(
      controller: c,
      decoration: input(hint, icon),
      validator: (v) => v!.isEmpty ? "Required" : null,
    );
  }

  /// FILE BOX
  Widget fileBox(String title, String? name, VoidCallback tap) {
    return InkWell(
      onTap: tap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: Colors.white.withOpacity(.15),
        ),
        child: Row(
          children: [
            const Icon(Icons.upload_file),
            const SizedBox(width: 12),
            Expanded(
              child: Text(name ?? "Upload $title",
                  overflow: TextOverflow.ellipsis),
            ),
            if (name != null)
              const Icon(Icons.check_circle, color: Colors.green)
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      body: Stack(
        children: [
          /// BACKGROUND
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF1E88E5), Color(0xFF42A5F5)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),

          SafeArea(
            child: Column(
              children: [
                const SizedBox(height: 20),

                const Text(
                  "Ambulance Registration",
                  style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.white),
                ),

                const SizedBox(height: 8),

                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(.25),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: const Text("Step 1 of 2",
                      style: TextStyle(color: Colors.white)),
                ),

                const SizedBox(height: 25),

                /// CARD
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(18),
                    child: Container(
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(.8),
                        borderRadius: BorderRadius.circular(30),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(.15),
                            blurRadius: 25,
                            offset: const Offset(0, 10),
                          )
                        ],
                      ),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          children: [
                            field(_fullName, "Full Name", Icons.person),
                            gap(),

                            field(_email, "Email", Icons.email),
                            gap(),

                            TextFormField(
                              controller: _password,
                              obscureText: _hidePass,
                              decoration:
                                  input("Password", Icons.lock).copyWith(
                                suffixIcon: IconButton(
                                  icon: Icon(_hidePass
                                      ? Icons.visibility_off
                                      : Icons.visibility),
                                  onPressed: () =>
                                      setState(() => _hidePass = !_hidePass),
                                ),
                              ),
                              validator: (v) =>
                                  v!.length < 8 ? "Min 8 chars" : null,
                            ),

                            gap(),

                            /// PHONE
                            Row(
                              children: [
                                GestureDetector(
                                  onTap: pickCountry,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 14, vertical: 18),
                                    decoration: BoxDecoration(
                                      color: Colors.blue.shade100,
                                      borderRadius: BorderRadius.circular(15),
                                    ),
                                    child: Text(
                                      "+${_country.phoneCode}",
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: field(
                                      _phone, "Phone Number", Icons.phone),
                                ),
                              ],
                            ),

                            gap(),

                            field(
                                _licenseNumber, "License Number", Icons.badge),
                            gap(),

                            field(_vehicleNumber, "Vehicle Number",
                                Icons.local_shipping),

                            gap(25),

                            fileBox("License", _licenseName,
                                () => pickFile("license")),
                            gap(12),

                            fileBox("RC", _rcName, () => pickFile("rc")),
                            gap(12),

                            fileBox("Permit", _permitName,
                                () => pickFile("permit")),

                            gap(30),

                            SizedBox(
                              width: double.infinity,
                              height: 58,
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(20)),
                                  backgroundColor: Colors.indigo,
                                ),
                                onPressed: _loading ? null : register,
                                child: _loading
                                    ? const CircularProgressIndicator(
                                        color: Colors.white)
                                    : const Text(
                                        "Continue",
                                        style: TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold),
                                      ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
