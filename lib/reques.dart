import 'package:booking/chats_list_page.dart';
import 'package:booking/location_service.dart';
import 'package:booking/login_page.dart';
import 'package:booking/provider_home.dart';
import 'package:booking/providerpagejob.dart';
import 'package:booking/providerprofile.dart';
import 'package:curved_navigation_bar/curved_navigation_bar.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ProviderAvailableJobsPage extends StatefulWidget {
  const ProviderAvailableJobsPage({super.key});

  @override
  State<ProviderAvailableJobsPage> createState() =>
      _ProviderAvailableJobsPageState();
}

class _ProviderAvailableJobsPageState extends State<ProviderAvailableJobsPage> {
  late Future<List<Map<String, dynamic>>> jobFuture;
  Map<String, dynamic>? _providerLocation;

  @override
  void initState() {
    super.initState();
    _loadProviderLocation();
    jobFuture = fetchPendingJobs();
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

  Future<List<Map<String, dynamic>>> fetchPendingJobs() async {
    final providerId = Supabase.instance.client.auth.currentUser!.id;

    final providerResponse = await Supabase.instance.client
        .from('users')
        .select('category')
        .eq('id', providerId)
        .maybeSingle();
    final providerCategory = providerResponse?['category'] as String?;

    final rejectedJobIdsResponse = await Supabase.instance.client
        .from('rejected_jobs')
        .select('job_id')
        .eq('provider_id', providerId);
    final rejectedJobIds = rejectedJobIdsResponse
        .map((e) => e['job_id'] as String)
        .toList();

    final jobsResponse = await Supabase.instance.client
        .from('jobs')
        .select('*, users!fk_jobs_created_by(id, name, profile_image)')
        .eq('status', 'pending')
        .order('created_at');

    final allJobs = List<Map<String, dynamic>>.from(jobsResponse);

    // Generate signed URLs for each user's profile image
    for (var job in allJobs) {
      final userData = job['users'];
      if (userData != null && userData['profile_image'] != null) {
        try {
          final signedUrl = await Supabase.instance.client.storage
              .from('avatars')
              .createSignedUrl(userData['profile_image'], 60 * 60 * 24);
          userData['profile_image_url'] = signedUrl;
        } catch (e) {
          userData['profile_image_url'] = null;
        }
      }
    }

    final providerLocation =
        _providerLocation ?? await LocationService.getUserLocation(providerId);

    // Filter jobs based on category, rejection, and distance
    final visibleJobs = <Map<String, dynamic>>[];

    for (var job in allJobs) {
      if (rejectedJobIds.contains(job['id'])) continue;

      final jobCategory = job['category'] as String?;
      if (providerCategory != null &&
          jobCategory != null &&
          providerCategory != jobCategory)
        continue;

      if (providerLocation != null && job['users']?['id'] != null) {
        final userLocation = await LocationService.getUserLocation(
          job['users']['id'],
        );
        if (userLocation == null) continue;

        final distance = LocationService.calculateDistance(
          providerLocation['latitude'],
          providerLocation['longitude'],
          userLocation['latitude'],
          userLocation['longitude'],
        );
        job['distance'] = distance;

        if (distance <= 10000.0) visibleJobs.add(job);
      } else {
        job['distance'] = null;
        visibleJobs.add(job);
      }
    }

    return visibleJobs;
  }

  Future<void> acceptJob(String jobId) async {
    final uid = Supabase.instance.client.auth.currentUser!.id;

    await Supabase.instance.client
        .from('jobs')
        .update({'status': 'accepted', 'accepted_by': uid})
        .eq('id', jobId);

    setState(() {
      jobFuture = fetchPendingJobs();
    });
  }

  Future<void> rejectJob(String jobId) async {
    final uid = Supabase.instance.client.auth.currentUser!.id;

    await Supabase.instance.client.from('rejected_jobs').insert({
      'job_id': jobId,
      'provider_id': uid,
    });

    setState(() {
      jobFuture = fetchPendingJobs();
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
      appBar: AppBar(
        backgroundColor: const Color(0xFF1B0935),
        elevation: 0,
        automaticallyImplyLeading: false,
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 40.0),
              child: Image.asset(
                'images/logo.jpg',
                width: 50,
                fit: BoxFit.contain,
              ),
            ),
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
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: jobFuture,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final jobs = snapshot.data!;
          if (jobs.isEmpty) {
            return const Center(child: Text('No pending jobs'));
          }

          return ListView.builder(
            itemCount: jobs.length,
            itemBuilder: (context, index) {
              final job = jobs[index];
              final requester = job['users']?['name'] ?? 'Unknown';
              final distance = job['distance'];
              final profileUrl = job['users']?['profile_image_url'];

              return Padding(
                padding: const EdgeInsets.only(top: 15),
                child: Card(
                  elevation: 4,
                  margin: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        CircleAvatar(
                          radius: 28,
                          backgroundColor: Colors.grey.shade300,
                          backgroundImage: profileUrl != null
                              ? NetworkImage(profileUrl)
                              : null,
                          child: profileUrl == null
                              ? const Icon(Icons.person, color: Colors.white)
                              : null,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (job['category'] != null)
                                Text(
                                  job['category'],
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              Text(
                                '${job['description'] ?? ''}\nRequested by: $requester',
                                style: const TextStyle(fontSize: 12),
                              ),
                              if (distance != null)
                                Text(
                                  _formatDistance(distance),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Colors.blue,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        Row(
                          children: [
                            IconButton(
                              icon: const Icon(
                                Icons.check_circle,
                                color: Colors.green,
                              ),
                              onPressed: () => acceptJob(job['id']),
                            ),
                            IconButton(
                              icon: const Icon(Icons.cancel, color: Colors.red),
                              onPressed: () => rejectJob(job['id']),
                            ),
                          ],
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
      bottomNavigationBar: CurvedNavigationBar(
        index: 1,
        height: 75,
        color: const Color(0xFF00163A),
        backgroundColor: Colors.transparent,
        buttonBackgroundColor: const Color(0xFF00163A),
        animationCurve: Curves.easeInOut,
        animationDuration: const Duration(milliseconds: 600),
        items: const [
          Icon(Icons.home, size: 30, color: Colors.white),
          Icon(Icons.event, size: 30, color: Colors.white),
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
            Navigator.pop(context);
          } else if (index == 2) {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const ProviderJobsPage()),
            );
          } else if (index == 3) {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const ChatsListPage()),
            );
          } else if (index == 4) {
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
