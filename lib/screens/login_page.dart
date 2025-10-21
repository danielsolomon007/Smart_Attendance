// File: lib/main_login_flow.dart
import 'package:flutter/material.dart';

void main() {
  runApp(const SmartAttendanceUI());
}

/// ======================================================
/// Mocked users map (replace with Firebase DB later)
/// Keys are full phone with country code, values contain role & name & reg_no
/// ======================================================
final Map<String, Map<String, String>> authorizedUsers = {
  "+919791376798": {
    "name": "Daniel Solomon",
    "role": "student",
    "reg_no": "RA2411003050148"
  },
  "+917200574108": {
    "name": "Jeya Reshma",
    "role": "student",
    "reg_no": "RA2411003050152"
  },
  "+919500012345": {
    "name": "Admin Account",
    "role": "admin",
    "reg_no": "ADMIN01"
  },
};

/// ======================================================
/// The App Root
/// ======================================================
class SmartAttendanceUI extends StatelessWidget {
  const SmartAttendanceUI({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Smart Attendance (UI Demo)',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(primarySwatch: Colors.indigo),
      home: const IntroScreen(),
    );
  }
}

/// ======================================================
/// Intro Screen (image + arrow to login)
/// ======================================================
class IntroScreen extends StatelessWidget {
  const IntroScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Background card-style container centered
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
                    // image used in your Figma export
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

/// ======================================================
/// Login Page (phone input, Request OTP, Google, Email toggle)
/// ======================================================
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController _phoneController = TextEditingController();

  // simple state to show which tab (email or phone)
  bool usePhone = true;

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  // Validate simple 10-digit phone (no country code entry)
  bool _validPhone(String v) {
    final s = v.replaceAll(RegExp(r'\s+'), '');
    return RegExp(r'^[6-9]\d{9}$').hasMatch(s); // basic India pattern
  }

  @override
  Widget build(BuildContext context) {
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
                                // show email info page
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
                    GestureDetector(
                      onTap: () {
                        final phone = _phoneController.text.trim();
                        if (!_validPhone(phone)) {
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Enter a valid 10-digit phone number")));
                          return;
                        }
                        // Real app: call Firebase verifyPhoneNumber here and then navigate to OTPScreen
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => OTPScreen(phone: "+91$phone")),
                        );
                      },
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
                        // Hook Google sign-in here; currently a placeholder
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

/// ======================================================
/// Email Coming Soon screen
/// ======================================================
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

/// ======================================================
/// OTP Screen (6 fields) — UI + mock verification
/// ======================================================
class OTPScreen extends StatefulWidget {
  final String phone;
  const OTPScreen({super.key, required this.phone});

  @override
  State<OTPScreen> createState() => _OTPScreenState();
}

class _OTPScreenState extends State<OTPScreen> {
  final _otpControllers = List.generate(6, (_) => TextEditingController());
  bool _isLoading = false;

  // On submit: this simulates verifying OTP then checking authorization
  Future<void> _submitOTP() async {
    final otp = _otpControllers.map((c) => c.text.trim()).join();
    if (otp.length != 6) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Please enter 6-digit OTP")));
      return;
    }

    setState(() => _isLoading = true);

    // Simulate network delay
    await Future.delayed(const Duration(milliseconds: 700));

    // MOCK: In real app, verify OTP with FirebaseAuth then call checkAuthorization(...)
    final phoneKey = widget.phone; // e.g. +91xxxx
    final user = authorizedUsers[phoneKey];

    setState(() => _isLoading = false);

    if (user != null) {
      final role = user['role'] ?? 'student';
      final name = user['name'] ?? 'User';
      if (role == 'admin') {
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => AdminDashboard(name: name)));
      } else {
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => AttendanceHome(name: name)));
      }
    } else {
      // Unknown number — deny and go back to login
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Access Denied: Unregistered number")));
      await Future.delayed(const Duration(milliseconds: 700));
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginPage()));
    }
  }

  @override
  void dispose() {
    for (var c in _otpControllers) {
      c.dispose();
    }
    super.dispose();
  }

  Widget _buildOtpField(int index) {
    return SizedBox(
      width: 48,
      child: TextField(
        controller: _otpControllers[index],
        textAlign: TextAlign.center,
        keyboardType: TextInputType.number,
        maxLength: 1,
        decoration: InputDecoration(
          counterText: "",
          filled: true,
          fillColor: const Color(0xFFF4F4F4),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(50), borderSide: BorderSide.none),
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
        ),
        onChanged: (val) {
          if (val.isNotEmpty) {
            if (index < 5) {
              FocusScope.of(context).nextFocus();
            } else {
              FocusScope.of(context).unfocus();
            }
          } else {
            if (index > 0) FocusScope.of(context).previousFocus();
          }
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

/// ======================================================
/// AttendanceHome (simple student page placeholder)
/// ======================================================
class AttendanceHome extends StatelessWidget {
  final String name;
  const AttendanceHome({super.key, required this.name});

  @override
  Widget build(BuildContext context) {
    // This is a minimal placeholder — replace with your real attendance_home.dart later
    return Scaffold(
      appBar: AppBar(
        title: Text("Welcome, $name"),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              // In production, sign out (FirebaseAuth.instance.signOut()).
              Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const LoginPage()), (r) => false);
            },
          )
        ],
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Text("Student Dashboard\n$name", textAlign: TextAlign.center, style: const TextStyle(fontSize: 18)),
        ),
      ),
    );
  }
}

/// ======================================================
/// Admin Dashboard (simple placeholder)
/// ======================================================
class AdminDashboard extends StatelessWidget {
  final String name;
  const AdminDashboard({super.key, required this.name});

  @override
  Widget build(BuildContext context) {
    // Minimal admin placeholder page:
    return Scaffold(
      appBar: AppBar(title: Text("Admin Panel - $name")),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Text("Admin Dashboard\n$name", textAlign: TextAlign.center, style: const TextStyle(fontSize: 18)),
        ),
      ),
    );
  }
}
