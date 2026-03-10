import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:file_picker/file_picker.dart';
import 'package:country_picker/country_picker.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'otp_screen.dart';

class HospitalRegisterScreen extends StatefulWidget {
  const HospitalRegisterScreen({super.key});

  @override
  State<HospitalRegisterScreen> createState() => _HospitalRegisterScreenState();
}

class _HospitalRegisterScreenState extends State<HospitalRegisterScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();

  final _hospitalName = TextEditingController();
  final _registrationNumber = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _phone = TextEditingController();
  final _addressController = TextEditingController();

  Country _country = Country.parse("IN");

  bool _loading = false;
  bool _obscurePassword = true;
  bool _isDetectingLocation = false;

  double? _latitude;
  double? _longitude;

  Uint8List? _certificateBytes;
  String? _certificateName;

  late AnimationController _animController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animController =
        AnimationController(vsync: this, duration: const Duration(seconds: 1));
    _fadeAnimation =
        CurvedAnimation(parent: _animController, curve: Curves.easeIn);
    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  /* ================= LOCATION ================= */

  Future<void> _detectLocation() async {
    setState(() => _isDetectingLocation = true);

    try {
      LocationPermission permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.deniedForever) {
        _showDialog(
            "Permission Denied", "Location permission permanently denied.");
        setState(() => _isDetectingLocation = false);
        return;
      }

      Position position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high);

      _latitude = position.latitude;
      _longitude = position.longitude;

      List<Placemark> placemarks =
          await placemarkFromCoordinates(_latitude!, _longitude!);

      Placemark place = placemarks.first;

      String readableAddress = "${place.street ?? ''}, "
          "${place.locality ?? ''}, "
          "${place.postalCode ?? ''}, "
          "${place.administrativeArea ?? ''}, "
          "${place.country ?? ''}";

      setState(() {
        _addressController.text = readableAddress;
        _isDetectingLocation = false;
      });
    } catch (e) {
      _showDialog("Error", "Failed to detect location");
      setState(() => _isDetectingLocation = false);
    }
  }

  /* ================= FILE PICK ================= */

  Future<void> _pickFile() async {
    FilePickerResult? result =
        await FilePicker.platform.pickFiles(withData: true);

    if (result != null) {
      setState(() {
        _certificateBytes = result.files.single.bytes;
        _certificateName = result.files.single.name;
      });
    }
  }

  /* ================= REGISTER ================= */

  Future<void> _registerHospital() async {
    if (!_formKey.currentState!.validate()) return;

    if (_certificateBytes == null) {
      _showDialog("Error", "Upload registration certificate");
      return;
    }

    if (_latitude == null || _longitude == null) {
      _showDialog("Error", "Detect hospital location");
      return;
    }

    setState(() => _loading = true);

    String fullPhone = "+${_country.phoneCode}${_phone.text.trim()}";

    try {
      var request = http.MultipartRequest(
        "POST",
        Uri.parse("http://192.168.1.56:5000/api/auth/register/hospital"),
      );

      request.fields["hospitalName"] = _hospitalName.text.trim();
      request.fields["registrationNumber"] = _registrationNumber.text.trim();
      request.fields["email"] = _email.text.trim();
      request.fields["password"] = _password.text.trim();
      request.fields["phone"] = fullPhone;
      request.fields["address"] = _addressController.text.trim();
      request.fields["latitude"] = _latitude.toString();
      request.fields["longitude"] = _longitude.toString();

      request.files.add(
        http.MultipartFile.fromBytes(
          "certificate",
          _certificateBytes!,
          filename: _certificateName,
        ),
      );

      var response = await request.send();
      var decoded = json.decode(await response.stream.bytesToString());

      if (response.statusCode == 200) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => OtpScreen(
              phone: fullPhone,
              isRegisterFlow: true,
            ),
          ),
        );
      } else {
        _showDialog("Error", decoded["message"] ?? "Registration failed");
      }
    } catch (e) {
      _showDialog("Error", "Server connection failed");
    }

    setState(() => _loading = false);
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

  /* ================= COUNTRY PICKER ================= */

  void _showCountryPicker() {
    showCountryPicker(
      context: context,
      showPhoneCode: true,
      onSelect: (c) => setState(() => _country = c),
    );
  }

  /* ================= INPUT STYLE ================= */

  InputDecoration fieldStyle(String label) {
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: BorderSide.none,
      ),
    );
  }

  /* ================= UI ================= */

  @override
  Widget build(BuildContext context) {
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
            opacity: _fadeAnimation,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(.95),
                  borderRadius: BorderRadius.circular(25),
                  boxShadow: const [
                    BoxShadow(
                        color: Colors.black12,
                        blurRadius: 20,
                        offset: Offset(0, 10))
                  ],
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      const Text("Hospital Registration",
                          style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: Colors.blue)),
                      const SizedBox(height: 25),
                      TextFormField(
                        controller: _hospitalName,
                        decoration: fieldStyle("Hospital Name"),
                        validator: (v) =>
                            v!.isEmpty ? "Enter hospital name" : null,
                      ),
                      const SizedBox(height: 15),
                      TextFormField(
                        controller: _registrationNumber,
                        decoration: fieldStyle("Registration Number"),
                        validator: (v) =>
                            v!.isEmpty ? "Enter registration number" : null,
                      ),
                      const SizedBox(height: 15),
                      TextFormField(
                        controller: _email,
                        decoration: fieldStyle("Email"),
                        validator: (v) =>
                            v!.contains("@") ? null : "Enter valid email",
                      ),
                      const SizedBox(height: 15),
                      TextFormField(
                        controller: _password,
                        obscureText: _obscurePassword,
                        decoration: fieldStyle("Password").copyWith(
                          suffixIcon: IconButton(
                            icon: Icon(_obscurePassword
                                ? Icons.visibility_off
                                : Icons.visibility),
                            onPressed: () => setState(
                                () => _obscurePassword = !_obscurePassword),
                          ),
                        ),
                        validator: (v) =>
                            v!.length < 8 ? "Min 8 characters" : null,
                      ),
                      const SizedBox(height: 15),
                      Row(
                        children: [
                          GestureDetector(
                            onTap: _showCountryPicker,
                            child: Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                    colors: [Colors.blue, Colors.cyan]),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text("+${_country.phoneCode}",
                                  style: const TextStyle(color: Colors.white)),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextFormField(
                              controller: _phone,
                              decoration: fieldStyle("Phone"),
                              keyboardType: TextInputType.number,
                              validator: (v) =>
                                  v!.isEmpty ? "Enter phone number" : null,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 15),
                      TextFormField(
                        controller: _addressController,
                        readOnly: true,
                        decoration: fieldStyle("Hospital Address"),
                      ),
                      const SizedBox(height: 15),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 25, vertical: 14),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(15)),
                          backgroundColor: Colors.deepPurple,
                        ),
                        onPressed: _detectLocation,
                        icon: const Icon(Icons.location_on),
                        label: Text(_isDetectingLocation
                            ? "Detecting..."
                            : "Detect Location"),
                      ),
                      const SizedBox(height: 20),
                      GestureDetector(
                        onTap: _pickFile,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 400),
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                                colors: [Colors.orange, Colors.pink]),
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.upload_file,
                                  color: Colors.white),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  _certificateBytes == null
                                      ? "Upload Certificate"
                                      : _certificateName!,
                                  style: const TextStyle(color: Colors.white),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 30),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        width: double.infinity,
                        height: 55,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(18)),
                            backgroundColor: Colors.green,
                          ),
                          onPressed: _loading ? null : _registerHospital,
                          child: _loading
                              ? const CircularProgressIndicator(
                                  color: Colors.white)
                              : const Text("REGISTER",
                                  style: TextStyle(fontSize: 18)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
