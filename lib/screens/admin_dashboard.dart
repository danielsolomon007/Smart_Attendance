import 'package:flutter/material.dart';

class AdminDashboard extends StatelessWidget {
  final String name;
  const AdminDashboard({super.key, required this.name});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Admin Panel - $name")),
      body: const Center(
        child: Text(
          "Here admin can view all student attendance",
          style: TextStyle(fontSize: 18),
        ),
      ),
    );
  }
}
