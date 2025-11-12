import 'package:flutter/material.dart';
import '../models/user_profile.dart';
import '../database/database_helper.dart';
import 'recommended_outfits_page.dart';

class SetupProfilePage extends StatefulWidget {
  const SetupProfilePage({super.key});

  @override
  State<SetupProfilePage> createState() => _SetupProfilePageState();
}

class _SetupProfilePageState extends State<SetupProfilePage>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _db = DatabaseHelper.instance;
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;

  String _gender = 'Female';
  String _morphology = 'Triangle';
  String _season = 'Summer';
  final _nameController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _controller =
        AnimationController(vsync: this, duration: const Duration(milliseconds: 700));
    _fadeAnimation = CurvedAnimation(parent: _controller, curve: Curves.easeInOut);
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    final profile = UserProfile(
      name: _nameController.text.trim(),
      gender: _gender,
      morphology: _morphology,
      season: _season,
    );

    await _db.insertUserProfile(profile);

    if (context.mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const RecommendedOutfitsPage()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final gradient = const LinearGradient(
      colors: [Color(0xFFE6E0FF), Color(0xFFCCE4FF)],
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
    );

    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FC),
      body: Container(
        decoration: BoxDecoration(gradient: gradient),
        child: SafeArea(
          child: Center(
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Container(
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.85),
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.blueGrey.withOpacity(0.1),
                          blurRadius: 15,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        children: [
                          const Icon(Icons.style_rounded,
                              size: 64, color: Color(0xFF8A98F0)),
                          const SizedBox(height: 12),
                          const Text(
                            "Let's Personalize Your Style 👗",
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF303960),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            "Answer a few quick questions to help us tailor outfit recommendations just for you.",
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                color: Colors.grey.shade700, fontSize: 14),
                          ),
                          const SizedBox(height: 28),

                          // 🧍‍♀️ Name
                          _buildInputField(
                            label: "Your Name",
                            icon: Icons.person_outline,
                            child: TextFormField(
                              controller: _nameController,
                              decoration: const InputDecoration(
                                hintText: "Enter your name",
                                border: InputBorder.none,
                              ),
                              validator: (v) => v == null || v.isEmpty
                                  ? "Please enter your name"
                                  : null,
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Gender
                          _buildInputField(
                            label: "Gender",
                            icon: Icons.wc_rounded,
                            child: DropdownButtonFormField<String>(
                              value: _gender,
                              decoration:
                              const InputDecoration(border: InputBorder.none),
                              items: ['Female', 'Male', 'Unisex']
                                  .map((e) =>
                                  DropdownMenuItem(value: e, child: Text(e)))
                                  .toList(),
                              onChanged: (val) => setState(() => _gender = val!),
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Morphology
                          _buildInputField(
                            label: "Body Morphology",
                            icon: Icons.accessibility_new_outlined,
                            child: DropdownButtonFormField<String>(
                              value: _morphology,
                              decoration:
                              const InputDecoration(border: InputBorder.none),
                              items: [
                                'Triangle',
                                'Rectangle',
                                'Hourglass',
                                'Pear',
                                'Oval'
                              ]
                                  .map((e) =>
                                  DropdownMenuItem(value: e, child: Text(e)))
                                  .toList(),
                              onChanged: (val) =>
                                  setState(() => _morphology = val!),
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Season
                          _buildInputField(
                            label: "Preferred Season",
                            icon: Icons.sunny_snowing,
                            child: DropdownButtonFormField<String>(
                              value: _season,
                              decoration:
                              const InputDecoration(border: InputBorder.none),
                              items: ['Summer', 'Winter', 'Spring', 'Autumn']
                                  .map((e) =>
                                  DropdownMenuItem(value: e, child: Text(e)))
                                  .toList(),
                              onChanged: (val) => setState(() => _season = val!),
                            ),
                          ),
                          const SizedBox(height: 30),

                          // Button
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              icon: const Icon(Icons.arrow_forward_rounded),
                              label: const Text(
                                'Save & Continue',
                                style: TextStyle(fontSize: 16),
                              ),
                              style: ElevatedButton.styleFrom(
                                padding:
                                const EdgeInsets.symmetric(vertical: 14),
                                backgroundColor: const Color(0xFF8A98F0),
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                elevation: 6,
                                shadowColor:
                                const Color(0xFF8A98F0).withOpacity(0.4),
                              ),
                              onPressed: _saveProfile,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Custom container builder for input sections
  Widget _buildInputField({
    required String label,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.blueGrey.withOpacity(0.05),
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFF8A98F0)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade600,
                        fontWeight: FontWeight.w500)),
                child,
              ],
            ),
          ),
        ],
      ),
    );
  }
}
