import 'package:flutter/material.dart';

import '../widgets/app_drawer.dart';

class SchedulerForm extends StatelessWidget {
  const SchedulerForm({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.blue,
        centerTitle: true,
        iconTheme: const IconThemeData(
          size: 36,
          color: Colors.white,
        ),
        title: const Text(
          'Scheduler',
          style: TextStyle(fontSize: 36, color: Colors.white),
        ),
      ),
      drawer: const AppDrawer(),
      body: const Center(
        child: Text('SchedulerForm'),
      ),
    );
  }
}
