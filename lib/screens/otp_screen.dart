// lib/screens/otp_screen.dart
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'attendance_home.dart';
import 'admin_dashboard.dart';

class OTPScreen extends StatefulWidget {
  final String phone;
  final String verificationId;
  const OTPScreen({super.key, required this.phone, required this.verificationId});

  @override
  State<OTPScreen> createState() => _OTPScreenState();
}

class _OTPScreenState extends State<OTPScreen> {
  final _otpControllers = List.generate(6, (_) => TextEditingController());
  bool _isLoading = false;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final DatabaseReference _db = FirebaseDatabase.instance.ref();

  @override
  void dispose() {
    for (var c in _otpControllers) c.dispose();
    super.dispose();
  }

  Future<void> _submitOTP() async {
    final otp = _otpControllers.map((c) => c.text.trim()).join();
    if (otp.length != 6) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Enter 6-digit OTP")));
      return;
    }
    setState(() => _isLoading = true);
    try {
      final credential = PhoneAuthProvider.credential(verificationId: widget.verificationId, smsCode: otp);
      final res = await _auth.signInWithCredential(credential);
      final uid = res.user?.uid ?? '';
      // Check RTDB for user
      final snap = await _db.child('users/${widget.phone}').get();
      if (!mounted) return;
      if (snap.exists && snap.value != null) {
        final role = snap.child('role').value.toString();
        final name = snap.child('name').value.toString();
        // update uid
        await _db.child('users/${widget.phone}/uid').set(uid);
        if (role == 'admin') {
          Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => AdminDashboard(name: name)));
        } else {
          Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => AttendanceHome(phone: widget.phone)));
        }
      } else {
        await _auth.signOut();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Access Denied: Unregistered number")));
          Navigator.pop(context);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("OTP verification failed: $e")));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Widget _buildOtpField(int i) {
    return SizedBox(
      width: 48,
      child: TextField(
        controller: _otpControllers[i],
        textAlign: TextAlign.center,
        keyboardType: TextInputType.number,
        maxLength: 1,
        decoration: const InputDecoration(counterText: '', filled: true, fillColor: Color(0xFFF4F4F4), border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(50)), borderSide: BorderSide.none)),
        onChanged: (v) {
          if (v.isNotEmpty && i < 5) FocusScope.of(context).nextFocus();
          if (v.isEmpty && i > 0) FocusScope.of(context).previousFocus();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(backgroundColor: Colors.white, elevation: 0, leading: BackButton(color: Colors.black)),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                children: [
                  Image.network("https://storage.googleapis.com/tagjs-prod.appspot.com/v1/3BLuG9qVAr/lgsvljxj_expires_30_days.png", width: 180, height: 160, fit: BoxFit.contain),
                  const SizedBox(height: 20),
                  const Text("Verification code", style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  Text("We have sent an OTP code to ${widget.phone}", textAlign: TextAlign.center, style: const TextStyle(color: Colors.grey)),
                  const SizedBox(height: 28),
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: List.generate(6, _buildOtpField)),
                  const SizedBox(height: 36),
                  _isLoading ? const CircularProgressIndicator() : GestureDetector(
                    onTap: _submitOTP,
                    child: Container(
                      height: 56,
                      width: double.infinity,
                      decoration: BoxDecoration(color: const Color(0xFF789292), borderRadius: BorderRadius.circular(40)),
                      child: const Center(child: Text("Submit", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
