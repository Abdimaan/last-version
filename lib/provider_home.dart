import 'package:booking/chats_list_page.dart';
import 'package:booking/location_tracker.dart';
import 'package:booking/login_page.dart';
import 'package:booking/providerpagejob.dart';
import 'package:booking/providerprofile.dart';
import 'package:flutter/material.dart';
import 'package:curved_navigation_bar/curved_navigation_bar.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:booking/reques.dart';
import 'package:booking/reques.dart';

class providerhome extends StatefulWidget {
  const providerhome({super.key});

  @override
  State<providerhome> createState() => _providerhomeState();
}

class _providerhomeState extends State<providerhome>
    with WidgetsBindingObserver {
  final LocationTracker _locationTracker = LocationTracker();
  String? profiledata;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _startLocationTracking();
    fetchProfileData();
    getJobCounts();
    // _loadCounts();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);

    if (state == AppLifecycleState.resumed) {
      _startLocationTracking();
    }
  }

  void _startLocationTracking() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user != null) {
      if (_locationTracker.isTracking) _locationTracker.stopTracking();
      _locationTracker.startTracking(user.id);
    }
  }

  String capitalize(String text) {
    if (text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1).toLowerCase();
  }

  // Map<String, int> jobCounts = {
  //   "newRequests": 0,
  //   "onProgress": 0,
  //   "completed": 0,
  // };

  // Future<void> _loadCounts() async {
  //   final counts = await getJobCounts();
  //   setState(() {
  //     jobCounts = counts;
  //   });
  // }

  Future<Map<String, int>> getJobCounts() async {
    final client = Supabase.instance.client;
    final user = client.auth.currentUser;
    if (user == null) {
      return {"newRequests": 0, "onProgress": 0, "completed": 0};
    }

    // Get this provider's category (so you only count jobs for their trade)
    final userRow = await client
        .from('users')
        .select('category')
        .eq('id', user.id)
        .maybeSingle(); // returns Map? or null if not found
    final String category = (userRow?['category'] as String?) ?? '';

    // New requests: pending + same category + not taken yet (accepted_by IS NULL)
    final newRes = await client
        .from('jobs')
        .select('id') // select minimal columns
        .eq('status', 'pending')
        .eq('category', category)
        .isFilter('accepted_by', null) // accepted_by IS NULL
        .count(CountOption.exact); // <-- this returns { data, count }

    // On progress: accepted by THIS provider, not completed yet
    final progressRes = await client
        .from('jobs')
        .select('id')
        .eq('status', 'accepted')
        .eq('category', category)
        .eq('accepted_by', user.id)
        .count(CountOption.exact);

    // Completed: completed by THIS provider
    final completedRes = await client
        .from('jobs')
        .select('id')
        .eq('status', 'completed')
        .eq('category', category)
        .eq('accepted_by', user.id)
        .count(CountOption.exact);

    return {
      "newRequests": newRes.count ?? 0,
      "onProgress": progressRes.count ?? 0,
      "completed": completedRes.count ?? 0,
    };
  }

  Future<void> fetchProfileData() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user != null) {
      try {
        final response = await Supabase.instance.client
            .from('users')
            .select()
            .eq('id', user.id)
            .single();

        if (response != null && response['name'] != null) {
          setState(() {
            profiledata = capitalize(response['name']);
          });
        } else {
          // Handle no data
          print('No profile data found.');
        }
      } catch (e) {
        // Handle error
        print('Error fetching profile data: $e');
      }
    }
  }

  Future<List<Map<String, dynamic>>> fetchLatestJob() async {
    final providerId = Supabase.instance.client.auth.currentUser!.id;

    // Get provider category
    final providerResponse = await Supabase.instance.client
        .from('users')
        .select('category')
        .eq('id', providerId)
        .maybeSingle();
    final providerCategory = providerResponse?['category'] as String?;

    // Get last rejected jobs
    final rejectedJobIdsResponse = await Supabase.instance.client
        .from('rejected_jobs')
        .select('job_id')
        .eq('provider_id', providerId);
    final rejectedJobIds = rejectedJobIdsResponse
        .map((e) => e['job_id'] as String)
        .toList();

    // Get pending jobs
    final jobsResponse = await Supabase.instance.client
        .from('jobs')
        .select('*, users!fk_jobs_created_by(id, name, profile_image)')
        .eq('status', 'pending')
        .order('created_at', ascending: false)
        .limit(1); // only the latest job

    final allJobs = List<Map<String, dynamic>>.from(jobsResponse);

    // Filter by category and rejected
    final visibleJobs = <Map<String, dynamic>>[];
    for (var job in allJobs) {
      if (rejectedJobIds.contains(job['id'])) continue;
      final jobCategory = job['category'] as String?;
      if (providerCategory != null &&
          jobCategory != null &&
          providerCategory != jobCategory)
        continue;

      // Generate signed URL for profile image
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

      visibleJobs.add(job);
    }

    return visibleJobs;
  }

  Future<void> acceptJob(String jobId) async {
    final uid = Supabase.instance.client.auth.currentUser!.id;

    await Supabase.instance.client
        .from('jobs')
        .update({'status': 'accepted', 'accepted_by': uid})
        .eq('id', jobId);

    setState(() {}); // refresh UI
  }

  Future<void> rejectJob(String jobId) async {
    final uid = Supabase.instance.client.auth.currentUser!.id;

    await Supabase.instance.client.from('rejected_jobs').insert({
      'job_id': jobId,
      'provider_id': uid,
    });

    setState(() {}); // refresh UI
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _locationTracker.stopTracking();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,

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

      // ✅ Body
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ✅ Hero Section
              ClipRRect(
                child: Stack(
                  children: [
                    Container(
                      height: 300,
                      width: MediaQuery.of(context).size.width,
                      decoration: BoxDecoration(
                        image: DecorationImage(
                          image: const AssetImage('images/provider.png'),
                          fit: BoxFit.cover,
                          colorFilter: ColorFilter.mode(
                            Colors.black.withOpacity(0.4),
                            BlendMode.darken,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 60),
                            child: Center(
                              child: Text(
                                "welcome back\n ${profiledata ?? ''}  ",
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 36,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // ✅ Dashboard Section
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "MY DASHBOARD",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Responsive Row
                    FutureBuilder<Map<String, int>>(
                      future: getJobCounts(),
                      builder: (context, snapshot) {
                        final counts =
                            snapshot.data ??
                            {"newRequests": 0, "onProgress": 0, "completed": 0};
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }
                        return Row(
                          children: [
                            Expanded(
                              child: dashboardCard(
                                "New Requests",
                                counts["newRequests"].toString(),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: dashboardCard(
                                "On progress",
                                counts["onProgress"].toString(),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: dashboardCard(
                                "Completed",
                                counts["completed"].toString(),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),

              // ✅ Motivation Section
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.asset(
                              "images/provider.png",
                              height: 150,
                              width: double.infinity,
                              fit: BoxFit.cover,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            "Skills open the doors to opportunities. They break every economic boundary and empower societies to maximize their potential, Every skill you acquire doubles your odds of success",
                            style: TextStyle(fontSize: 14),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        children: [
                          const Text(
                            "Skills open the doors to opportunities. They break every economic boundary and empower societies to maximize their potential, Every skill you acquire doubles your odds of success",
                            style: TextStyle(fontSize: 14),
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.asset(
                              "images/provider.png",
                              height: 150,
                              width: double.infinity,
                              fit: BoxFit.cover,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // ✅ Recent Requests
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Recent Requests",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    FutureBuilder<List<Map<String, dynamic>>>(
                      future: fetchLatestJob(),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }
                        if (snapshot.hasError) {
                          return Text('Error: ${snapshot.error}');
                        }
                        final jobs = snapshot.data ?? [];
                        if (jobs.isEmpty) {
                          return const Text('No recent requests');
                        }

                        final job = jobs.first; // only the latest job
                        final requester = job['users']?['name'] ?? 'Unknown';
                        final profileUrl = job['users']?['profile_image_url'];

                        return Card(
                          elevation: 2,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Avatar
                                CircleAvatar(
                                  radius: 28,
                                  backgroundColor: Colors.grey.shade300,
                                  backgroundImage: profileUrl != null
                                      ? NetworkImage(profileUrl)
                                      : null,
                                  child: profileUrl == null
                                      ? const Icon(
                                          Icons.person,
                                          color: Colors.white,
                                        )
                                      : null,
                                ),
                                const SizedBox(width: 12),

                                // Job info
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        requester,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        job['description'] ?? '',
                                        style: const TextStyle(fontSize: 14),
                                      ),
                                    ],
                                  ),
                                ),

                                // Accept/Reject buttons
                                Row(
                                  children: [
                                    IconButton(
                                      icon: const Icon(
                                        Icons.check_circle,
                                        color: Colors.green,
                                        size: 28,
                                      ),
                                      onPressed: () => acceptJob(job['id']),
                                    ),
                                    const SizedBox(width: 8),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.cancel,
                                        color: Colors.red,
                                        size: 28,
                                      ),
                                      onPressed: () => rejectJob(job['id']),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // ✅ Bottom CTA Button
              Container(
                margin: const EdgeInsets.all(16),
                width: double.infinity,
                height: 59,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    backgroundColor: const Color(0xFF00C4B4),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () {},
                  child: const Text(
                    "Join Us as a Customer   Register",
                    style: TextStyle(fontSize: 16, color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),

      // ✅ Bottom Navigation
      bottomNavigationBar: CurvedNavigationBar(
        index: 0,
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
            Navigator.pop(context);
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
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const ProviderJobsPage()),
            );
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

  // ✅ Reusable Dashboard Card
  Widget dashboardCard(String title, String value) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.2),
            spreadRadius: 2,
            blurRadius: 6,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: Colors.blue,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
        ],
      ),
    );
  }
}

//     const ProviderAvailableJobsPage(),
//     const ProviderJobsPage(),
//     const ChatsListPage(),
