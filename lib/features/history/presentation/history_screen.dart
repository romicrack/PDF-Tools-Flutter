import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pdf_toolkit/data/models/job.dart';
import 'package:pdf_toolkit/data/repositories/job_repository.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Riwayat')),
      body: Consumer<JobRepository>(
        builder: (context, repo, _) {
          return FutureBuilder<List<JobRecord>>(
            future: repo.getAllJobs(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(child: Text('Error: ${snapshot.error}'));
              }
              final jobs = snapshot.data ?? [];
              if (jobs.isEmpty) {
                return const Center(child: Text('Belum ada riwayat.'));
              }
              return ListView.builder(
                itemCount: jobs.length,
                itemBuilder: (context, index) {
                  final job = jobs[index];
                  return ListTile(
                    title: Text(job.type),
                    subtitle: Text(job.inputPaths.join(', ')),
                    trailing: Text(job.status),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
