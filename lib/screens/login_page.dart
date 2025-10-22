// lib/screens/login_page.dart
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'otp_screen.dart';
import 'attendance_home.dart';
import 'admin_dashboard.dart';
import 'package:firebase_database/firebase_database.dart';

class IntroScreen extends StatelessWidget {
  const IntroScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 18),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 420),
              height: MediaQuery.of(context).size.height * 0.85,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28),
                image: const DecorationImage(
                  image: NetworkImage(
                    "https://storage.googleapis.com/tagjs-prod.appspot.com/v1/3BLuG9qVAr/qfdfoifu_expires_30_days.png",
                  ),
                  fit: BoxFit.cover,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.08),
                    blurRadius: 30,
                    offset: const Offset(0, 10),
                  )
                ],
              ),
              child: Stack(
                children: [
                  Positioned(
                    bottom: 130,
                    left: 0,
                    right: 0,
                    child: Text(
                      "SRM Attendance\nPortal",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.95),
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        shadows: const [
                          Shadow(color: Colors.black45, offset: Offset(2, 2), blurRadius: 6)
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 36,
                    right: 34,
                    child: GestureDetector(
                      onTap: () {
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(builder: (_) => const LoginPage()),
                        );
                      },
                      child: Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          color: const Color(0xFF5E9EA4),
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(color: Colors.black26, blurRadius: 10, offset: const Offset(2, 4))
                          ],
                        ),
                        child: const Icon(Icons.arrow_forward, size: 30, color: Colors.white),
                      ),
                    ),
                  )
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// LoginPage (uses Firebase phone auth)
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController _phoneController = TextEditingController();
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final DatabaseReference _db = FirebaseDatabase.instance.ref();

  bool usePhone = true;
  bool _loading = false;

  bool _validPhone(String v) {
    final s = v.replaceAll(RegExp(r'\s+'), '');
    return RegExp(r'^[6-9]\d{9}$').hasMatch(s);
  }

  Future<void> _startPhoneVerification() async {
    final phone = "+91${_phoneController.text.trim()}";
    if (!_validPhone(_phoneController.text)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Enter a valid 10-digit phone number")));
      return;
    }
    setState(() => _loading = true);

    try {
      await _auth.verifyPhoneNumber(
        phoneNumber: phone,
        timeout: const Duration(seconds: 60),
        verificationCompleted: (credential) async {
          // Auto sign-in (rare). After signed in, check DB and navigate.
          await _auth.signInWithCredential(credential);
          if (!mounted) return;
          await _postSignIn(phone);
        },
        verificationFailed: (e) {
          if (mounted) {
            setState(() => _loading = false);
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message ?? 'Verification failed')));
          }
        },
        codeSent: (verificationId, forceResendingToken) {
          if (!mounted) return;
          setState(() => _loading = false);
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => OTPScreen(phone: phone, verificationId: verificationId),
            ),
          );
        },
        codeAutoRetrievalTimeout: (verificationId) {
          // ignored
        },
      );
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Phone verification error: $e')));
      }
    }
  }

  Future<void> _postSignIn(String phone) async {
    // after a successful sign-in (auto), validate DB user and navigate
    final snap = await _db.child('users/$phone').get();
    if (!mounted) return;
    if (snap.exists && snap.value != null) {
      final role = snap.child('role').value.toString();
      final name = snap.child('name').value.toString();
      final uid = _auth.currentUser?.uid ?? '';
      await _db.child('users/$phone/uid').set(uid);
      if (!mounted) return;
      if (role == 'admin') {
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => AdminDashboard(name: name)));
      } else {
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => AttendanceHome(phone: phone)));
      }
    } else {
      await _auth.signOut();
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Access Denied: Unregistered number')));
    }
  }

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Use your Figma-like UI but wired to _startPhoneVerification()
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(color: Colors.black12.withOpacity(0.06), blurRadius: 30, offset: const Offset(0, 10))
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // top row: title + logo
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          "Login Account",
                          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w600),
                        ),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.network(
                            "https://storage.googleapis.com/tagjs-prod.appspot.com/v1/3BLuG9qVAr/41dyvo5m_expires_30_days.png",
                            width: 70,
                            height: 70,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text("Hello, Welcome to Attendance Portal", style: TextStyle(color: Colors.grey)),
                    const SizedBox(height: 28),

                    // Email / Phone toggle
                    Container(
                      height: 52,
                      decoration: BoxDecoration(color: const Color(0xFFF2F2F2), borderRadius: BorderRadius.circular(40)),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Expanded(
                            child: InkWell(
                              onTap: () {
                                setState(() => usePhone = false);
                                Navigator.push(context, MaterialPageRoute(builder: (_) => const EmailComingSoon()));
                              },
                              child: Center(
                                child: Text(
                                  "Email",
                                  style: TextStyle(color: usePhone ? Colors.grey : Colors.black87, fontSize: 16),
                                ),
                              ),
                            ),
                          ),
                          Container(
                            width: 140,
                            margin: const EdgeInsets.symmetric(vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(40),
                              boxShadow: [BoxShadow(color: Colors.black12.withOpacity(0.06), blurRadius: 8, offset: const Offset(0, 4))],
                            ),
                            child: InkWell(
                              onTap: () => setState(() => usePhone = true),
                              child: const Center(
                                child: Text("Phone no.", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 26),

                    // Phone label
                    const Text("Phone no.", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
                    const SizedBox(height: 10),

                    // Phone input row with +91
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(borderRadius: BorderRadius.circular(50), border: Border.all(color: Colors.grey.shade300)),
                      child: Row(
                        children: [
                          const Text("+91", style: TextStyle(fontSize: 16)),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: _phoneController,
                              keyboardType: TextInputType.phone,
                              decoration: const InputDecoration(border: InputBorder.none, hintText: "Enter phone number"),
                            ),
                          ),
                          const Icon(Icons.check_circle, color: Colors.greenAccent),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Request OTP button
                    _loading
                        ? const Center(child: CircularProgressIndicator())
                        : GestureDetector(
                            onTap: _startPhoneVerification,
                            child: Container(
                              height: 56,
                              width: double.infinity,
                              decoration: BoxDecoration(color: const Color(0xFF789292), borderRadius: BorderRadius.circular(40)),
                              child: const Center(child: Text("Request OTP", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
                            ),
                          ),
                    const SizedBox(height: 20),

                    // Divider + text
                    Row(children: [
                      Expanded(child: Divider(color: Colors.grey.shade300)),
                      const Padding(padding: EdgeInsets.symmetric(horizontal: 12.0), child: Text("Sign in with Google", style: TextStyle(color: Colors.black54))),
                      Expanded(child: Divider(color: Colors.grey.shade300)),
                    ]),

                    const SizedBox(height: 20),

                    // Google sign-in placeholder
                    GestureDetector(
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Google sign-in not implemented (UI demo)")));
                      },
                      child: Container(
                        height: 56,
                        width: double.infinity,
                        decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(40)),
                        child: const Center(child: Text("Google", style: TextStyle(fontSize: 16))),
                      ),
                    ),

                    const SizedBox(height: 18),

                    Center(
                      child: RichText(
                        text: const TextSpan(
                          style: TextStyle(fontSize: 15, color: Colors.black87),
                          children: [
                            TextSpan(text: "Not registered yet? "),
                            TextSpan(text: "Create an account", style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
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

/// Email Coming Soon widget
class EmailComingSoon extends StatelessWidget {
  const EmailComingSoon({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 18),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: Colors.black12.withOpacity(0.04), blurRadius: 20, offset: const Offset(0, 12))]),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back_ios_new),
                        onPressed: () => Navigator.pop(context),
                      ),
                      const Spacer(),
                      const Text("Login Account", style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
                      const Spacer(),
                    ]),
                    const SizedBox(height: 24),
                    const Text("Email Verification is under development :(", style: TextStyle(fontSize: 20), textAlign: TextAlign.center),
                    const SizedBox(height: 20),
                    Image.network("https://storage.googleapis.com/tagjs-prod.appspot.com/v1/3BLuG9qVAr/z4p0l76p_expires_30_days.png", width: 220, height: 170, fit: BoxFit.contain),
                    const SizedBox(height: 18),
                    const Text("Feature coming soon!\nAs of now, kindly use phone number to login.", textAlign: TextAlign.center, style: TextStyle(color: Colors.grey)),
                    const SizedBox(height: 24),
                    GestureDetector(
                      onTap: () {
                        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginPage()));
                      },
                      child: Container(
                        height: 56,
                        width: double.infinity,
                        decoration: BoxDecoration(color: const Color(0xFF789292), borderRadius: BorderRadius.circular(40)),
                        child: const Center(child: Text("Back to Login", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
                      ),
                    ),
                    const SizedBox(height: 8),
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
