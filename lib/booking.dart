import 'package:booking/carpeneter.dart';
import 'package:booking/chats_list_page.dart';
import 'package:booking/computer.dart';
import 'package:booking/constant.dart';
import 'package:booking/electricty.dart';
import 'package:booking/hometeaching.dart';
import 'package:booking/login_page.dart';
import 'package:booking/maids.dart';
import 'package:booking/plumber.dart';
import 'package:booking/userhome.dart';
import 'package:booking/userppagejob.dart';
import 'package:booking/userprofile.dart';
import 'package:booking/welder.dart';
import 'package:curved_navigation_bar/curved_navigation_bar.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() => runApp(const FududeeyeApp());

class FududeeyeApp extends StatelessWidget {
  const FududeeyeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Booking(),
    );
  }
}

class Booking extends StatelessWidget {
  const Booking({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: const Color(0xFF1B0935),
        elevation: 0,
        automaticallyImplyLeading: false, // No back button
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Logo
            Padding(
              padding: const EdgeInsets.only(top: 40.0),
              child: Image.asset(
                'images/logo.jpg', // Replace with your logo path
                // height: 50,
                width: 50,
                fit: BoxFit.contain,
              ),
            ),

            // Center title
            RichText(
              text: const TextSpan(
                style: TextStyle(fontSize: 36, fontWeight: FontWeight.bold),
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

            // Notification icon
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
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 20.0, top: 100),
            child: const Text(
              "CATEGORIES",
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 18,
                color: Color(0xFF1B0935),
              ),
            ),
          ),
          const SizedBox(height: 10),

          Padding(
            padding: const EdgeInsets.only(right: 10, left: 10),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: custom(
                        Onpress: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const ElectricBooking(),
                            ),
                          );
                        },
                        title: 'Electricity',
                        icon: Icons.flash_on,
                      ),
                    ),
                    Expanded(
                      child: custom(
                        Onpress: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const welderbooking(),
                            ),
                          );
                        },
                        title: 'Welder',
                        icon: Icons.build,
                      ),
                    ),
                    Expanded(
                      child: custom(
                        Onpress: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const plumberbooking(),
                            ),
                          );
                        },
                        title: 'Plumber',
                        icon: Icons.handyman,
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Expanded(
                      child: custom(
                        Onpress: () {},
                        title: 'Handyman',
                        icon: Icons.engineering,
                      ),
                    ),
                    Expanded(
                      child: custom(
                        Onpress: () {
                          // Navigator.push(
                          //   context,
                          //   MaterialPageRoute(
                          //     builder: (context) => const content(),
                          //   ),
                          // );
                        },
                        title: 'Content Creators',
                        icon: Icons.video_call,
                      ),
                    ),
                    Expanded(
                      child: custom(
                        Onpress: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  const computesupportbooking(),
                            ),
                          );
                        },
                        title: 'Computer Support',
                        icon: Icons.computer,
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Expanded(
                      child: custom(
                        Onpress: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const hometeachingbooking(),
                            ),
                          );
                        },
                        title: 'Home Teaching',
                        icon: Icons.menu_book,
                      ),
                    ),
                    Expanded(
                      child: custom(
                        Onpress: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const Maidbooking(),
                            ),
                          );
                        },
                        title: 'Maids',
                        icon: Icons.cleaning_services,
                      ),
                    ),
                    Expanded(
                      child: custom(
                        Onpress: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const carpeneterbooking(),
                            ),
                          );
                        },
                        title: 'Carpenter',
                        icon: Icons.chair_alt,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: CurvedNavigationBar(
        index: 1,
        height: 75,
        color: const Color(0xFF00163A),
        backgroundColor: Colors.transparent,
        buttonBackgroundColor: const Color(0xFF00163A),
        animationCurve: Curves.easeInOut,
        animationDuration: const Duration(seconds: 30),
        items: const [
          Icon(Icons.home, size: 30, color: Colors.white),
          Icon(Icons.event_note, size: 30, color: Colors.white),
          Icon(Icons.chat, size: 30, color: Colors.white),
          Icon(Icons.person, size: 30, color: Colors.white),
          Icon(Icons.person, size: 30, color: Colors.white),
        ],
        onTap: (index) {
          if (index == 0) {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const HomeScreen()),
            );
          } else if (index == 1) {
            // Handle event note tap
            Navigator.pop(context);
          } else if (index == 2) {
            // Handle chat tap

            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const UserJobsPage()),
            );
          } else if (index == 3) {
            // Handle profile tap
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ChatsListPage()),
            );
          } else if (index == 4) {
            // Handle profile tap
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ProfilePage()),
            );
          }
        },
      ),
    );
  }
}

//     const UserJobsPage(),
//     const ChatsListPage(),
