import 'package:booking/chats_list_page.dart';
import 'package:booking/login_page.dart';
import 'package:booking/provider_home.dart';
import 'package:booking/providerprofile.dart';
import 'package:booking/reques.dart';
import 'package:curved_navigation_bar/curved_navigation_bar.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'location_service.dart';
import 'chat_page.dart';

class ProviderJobsPage extends StatefulWidget {
  const ProviderJobsPage({super.key});

  @override
  State<ProviderJobsPage> createState() => _ProviderJobsPageState();
}

class _ProviderJobsPageState extends State<ProviderJobsPage> {
  Map<String, dynamic>? _providerLocation;

  @override
  void initState() {
    super.initState();
    _loadProviderLocation();
  }

  Future<void> _completeJob(String jobId) async {
    try {
      await Supabase.instance.client
          .from('jobs')
          .update({'status': 'completed'})
          .eq('id', jobId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Job marked as completed')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed to complete job: $e')));
      }
    }
  }

  Future<void> _loadProviderLocation() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user != null) {
      final location = await LocationService.getUserLocation(user.id);
      setState(() {
        _providerLocation = location;
      });
    }
  }

  Stream<List<Map<String, dynamic>>> getAcceptedJobs() {
    final uid = Supabase.instance.client.auth.currentUser!.id;
    return Supabase.instance.client
        .from('jobs')
        .stream(primaryKey: ['id'])
        .eq('accepted_by', uid)
        .order('created_at')
        .asyncMap((data) async {
          if (_providerLocation != null) {
            for (var job in data) {
              final userLocation = await LocationService.getUserLocation(
                job['created_by'],
              );
              if (userLocation != null) {
                job['distance'] = LocationService.calculateDistance(
                  _providerLocation!['latitude'],
                  _providerLocation!['longitude'],
                  userLocation['latitude'],
                  userLocation['longitude'],
                );
              }
            }
          }
          return data;
        });
  }

  String _formatDistance(double? distance) {
    if (distance == null) return 'Distance unknown';
    if (distance < 1000) return '${distance.toStringAsFixed(0)}m away';
    return '${(distance / 1000).toStringAsFixed(1)}km away';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // ✅ AppBar
      appBar: AppBar(
        backgroundColor: const Color(0xFF1B0935),
        elevation: 0,
        automaticallyImplyLeading: false,
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Logo
            Padding(
              padding: const EdgeInsets.only(top: 40.0),
              child: Image.asset(
                'images/logo.jpg',
                width: 50,
                fit: BoxFit.contain,
              ),
            ),

            // Center title
            RichText(
              text: const TextSpan(
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                children: [
                  TextSpan(
                    text: 'FUDU',
                    style: TextStyle(color: Colors.white),
                  ),
                  TextSpan(
                    text: 'DEEYE',
                    style: TextStyle(color: Color(0xFF00B8B0)),
                  ),
                ],
              ),
            ),

            // Logout button
            IconButton(
              onPressed: () {
                 Supabase.instance.client.auth.signOut();
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (context) => const LoginPage()),
                );
              },
              icon: const Icon(Icons.logout, color: Color(0xFF00B8B0)),
            ),
          ],
        ),
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: getAcceptedJobs(),
        builder: (context, snapshot) {
          if (!snapshot.hasData)
            return const Center(child: CircularProgressIndicator());
          final jobs = snapshot.data!;
          if (jobs.isEmpty)
            return const Center(child: Text('No accepted jobs yet.'));

          return ListView.builder(
            itemCount: jobs.length,
            itemBuilder: (context, index) {
              final job = jobs[index];
              final distance = job['distance'];
              final isCompleted = (job['status'] ?? '') == 'completed';

              return Padding(
                padding: const EdgeInsets.only(top: 15, left: 10, right: 10),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: const Color(0xFF28C76F),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            isCompleted ? Icons.done_all : Icons.check,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                job['category'] ?? 'No title',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Row(
                                children: [
                                  const Text(
                                    'Status:  ',
                                    style: TextStyle(color: Colors.black54),
                                  ),
                                  Text(
                                    job['status'] ?? '',
                                    style: const TextStyle(
                                      color: Colors.black87,
                                    ),
                                  ),
                                ],
                              ),
                              if (distance != null) ...[
                                const SizedBox(height: 4),
                                Text(
                                  _formatDistance(distance),
                                  style: const TextStyle(
                                    color: Color(0xFF6C63FF),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Material(
                          color: const Color(0xFFE5F6F8),
                          borderRadius: BorderRadius.circular(12),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => ChatPage(
                                    jobId: job['id'],
                                    jobTitle: job['category'] ?? '',
                                    otherUserId: job['created_by'],
                                  ),
                                ),
                              );
                            },
                            child: const Padding(
                              padding: EdgeInsets.all(10),
                              child: Icon(
                                Icons.chat_bubble_outline,
                                color: Color(0xFF00A6B2),
                                size: 28,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Material(
                          color: isCompleted
                              ? const Color(0xFFEAECEF)
                              : const Color(0xFFEFFAF1),
                          borderRadius: BorderRadius.circular(12),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: isCompleted
                                ? null
                                : () async {
                                    final confirm = await showDialog<bool>(
                                      context: context,
                                      builder: (ctx) => AlertDialog(
                                        content: const Text(
                                          'Mark this job as completed. This cannot be undone.',
                                        ),
                                        actions: [
                                          TextButton(
                                            onPressed: () =>
                                                Navigator.pop(ctx, false),
                                            child: const Text('Cancel'),
                                          ),
                                          ElevatedButton(
                                            onPressed: () =>
                                                Navigator.pop(ctx, true),
                                            child: const Text('Complete'),
                                          ),
                                        ],
                                      ),
                                    );
                                    if (confirm == true)
                                      await _completeJob(job['id']);
                                  },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.task_alt,
                                    color: isCompleted
                                        ? const Color(0xFF9097A1)
                                        : const Color(0xFF27AE60),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    isCompleted ? 'Completed' : 'Complete',
                                    style: TextStyle(
                                      color: isCompleted
                                          ? const Color(0xFF9097A1)
                                          : const Color(0xFF27AE60),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
      backgroundColor: const Color(0xFFF6F6F9),

      // ✅ Bottom Navigation
      bottomNavigationBar: CurvedNavigationBar(
        index: 2,
        height: 75,
        color: const Color(0xFF00163A),
        backgroundColor: Colors.transparent,
        buttonBackgroundColor: const Color(0xFF00163A),
        animationCurve: Curves.easeInOut,
        animationDuration: const Duration(milliseconds: 600),
        items: const [
          Icon(Icons.home, size: 30, color: Colors.white),
          Icon(Icons.request_quote, size: 30, color: Colors.white),
          Icon(Icons.chat, size: 30, color: Colors.white),
          Icon(Icons.person, size: 30, color: Colors.white),
          Icon(Icons.person, size: 30, color: Colors.white),
        ],
        onTap: (index) {
          if (index == 0) {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const providerhome()),
            );
          } else if (index == 1) {
            // Navigate to Requests Page
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const ProviderAvailableJobsPage(),
              ),
            );
          } else if (index == 2) {
            // Navigate to Chats Page
            Navigator.pop(context);
          } else if (index == 3) {
            // Navigate to Profile Page
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const ChatsListPage()),
            );
          } else if (index == 4) {
            // Navigate to Profile Page
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const ProviderProfile()),
            );
          }
        },
      ),
    );
  }
}
