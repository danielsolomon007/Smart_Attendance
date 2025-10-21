import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

class AttendanceHome extends StatefulWidget {
  final String name;
  const AttendanceHome({super.key, required this.name});

  @override
  State<AttendanceHome> createState() => _AttendanceHomeState();
}

class _AttendanceHomeState extends State<AttendanceHome> {
  final DatabaseReference db = FirebaseDatabase.instance.ref().child('attendance');
  final user = FirebaseAuth.instance.currentUser;

  @override
  Widget build(BuildContext context) {
    String today = DateTime.now().toLocal().toString().split(' ')[0]; // yyyy-MM-dd

    return Scaffold(
      appBar: AppBar(
        title: Text("Welcome, ${widget.name}"),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
              Navigator.pop(context);
            },
          )
        ],
      ),
      body: StreamBuilder(
        stream: db.child(today).onValue,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data?.snapshot.value == null) {
            return const Center(child: Text("No attendance records yet"));
          }

          Map<String, dynamic> data =
              (snapshot.data!.snapshot.value as Map).cast<String, dynamic>();
          List<Map<String, dynamic>> items =
              data.values.map((e) => Map<String, dynamic>.from(e)).toList();

          return ListView.builder(
            itemCount: items.length,
            itemBuilder: (context, i) {
              var e = items[i];
              return Card(
                margin: const EdgeInsets.all(8),
                elevation: 3,
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Colors.indigo,
                    child: Icon(Icons.person, color: Colors.white),
                  ),
                  title: Text(e['name'] ?? 'Unknown'),
                  subtitle: Text(
                    "Reg No: ${e['reg_no'] ?? 'N/A'}\n"
                    "Timestamp: ${e['timestamp'] ?? 'N/A'}\n"
                    "Status: ${e['status'] ?? 'N/A'}",
                  ),
                  trailing: const Icon(Icons.check_circle, color: Colors.green),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
