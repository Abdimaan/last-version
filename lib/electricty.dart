import 'package:booking/location_service.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ElectricBooking extends StatelessWidget {
  const ElectricBooking({super.key});

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;

    // Fixed values instead of user textfields
    const String jobDescription =
        "Koronto-yaqaan waa xirfadle khibrad u leh rakibista, hagaajinta";
    const String jobCategory = "Electrician";

    return Scaffold(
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
                Navigator.pop(context);
              },
              icon: const Icon(
                Icons.arrow_forward_ios,
                color: Color(0xFF00B8B0),
              ),
            ),
          ],
        ),
      ),

      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Image with Back Button
            Stack(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.only(
                    bottomLeft: Radius.circular(16),
                    bottomRight: Radius.circular(16),
                  ),
                  child: Image.asset(
                    "images/electricty.jpg",
                    fit: BoxFit.cover,
                    height: screenHeight * 0.6,
                  ),
                ),
                // Positioned(
                //   top: 40, // Adjust for safe area
                //   left: 16,
                //   child: CircleAvatar(
                //     backgroundColor: Colors.white.withOpacity(0.7),
                //     child: IconButton(
                //       icon: const Icon(Icons.arrow_back, color: Colors.black),
                //       onPressed: () {
                //         Navigator.pop(context);
                //       },
                //     ),
                //   ),
                // ),
              ],
            ),

            const SizedBox(height: 20),

            // Description
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.0),
              child: Text(
                jobDescription,
                style: TextStyle(
                  fontSize: 15,
                  height: 1.5,
                  color: Colors.black87,
                ),
              ),
            ),

            const SizedBox(height: 60),

            // Book Now Button
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: SizedBox(
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF00163A),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  onPressed: () async {
                    try {
                      final uid = Supabase.instance.client.auth.currentUser!.id;

                      // Ensure user location is saved before creating job
                      final currentLocation =
                          await LocationService.getCurrentLocation(context);
                      if (currentLocation != null) {
                        await LocationService.saveUserLocation(
                          uid,
                          currentLocation.latitude,
                          currentLocation.longitude,
                        );
                      }

                      // Create job
                      await Supabase.instance.client.from('jobs').insert({
                        'description': jobDescription,
                        'category': jobCategory,
                        'created_by': uid,
                        'status': 'pending',
                      });

                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text("Job submitted successfully!"),
                        ),
                      );
                    } catch (e) {
                      ScaffoldMessenger.of(
                        context,
                      ).showSnackBar(SnackBar(content: Text("Error: $e")));
                    }
                  },
                  child: const Text(
                    "Book Now",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }
}
