import 'package:flutter/material.dart';

import '../services/sound_service.dart';
import '../theme/xakame_theme.dart';
import '../widgets/shared_widgets.dart';
import 'app_selection_screen.dart';

/// Screen 3: Goal setting – user picks or types a focus goal.
class GoalSettingScreen extends StatefulWidget {
  final int hoursPerDay;
  final String userName;
  const GoalSettingScreen({
    super.key,
    required this.hoursPerDay,
    required this.userName,
  });

  @override
  State<GoalSettingScreen> createState() => _GoalSettingScreenState();
}

class _GoalSettingScreenState extends State<GoalSettingScreen> {
  final TextEditingController _customGController = TextEditingController();
  String _selectedGoal = '';
  final List<Map<String, dynamic>> _chipGoals = [
    {'text': 'Barashada Koodhka', 'icon': Icons.code_rounded},
    {'text': 'Waxbarashada Jaamacadda', 'icon': Icons.school_rounded},
    {'text': 'Akhriska Buugaagta', 'icon': Icons.menu_book_rounded},
    {'text': 'Hawl Ganacsi', 'icon': Icons.business_center_rounded},
    {'text': 'Jimicsiga', 'icon': Icons.fitness_center_rounded},
    {'text': 'Barashada Luqadaha', 'icon': Icons.translate_rounded},
  ];

  @override
  void initState() {
    super.initState();
    _customGController.addListener(
      () => setState(() => _selectedGoal = _customGController.text),
    );
  }

  @override
  void dispose() {
    _customGController.dispose();
    super.dispose();
  }

  void _onChipSelected(String goal) {
    AppSoundService.playSelection();
    setState(() {
      _customGController.clear();
      _selectedGoal = goal;
    });
    FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    bool isButtonEnabled = _selectedGoal.trim().isNotEmpty;
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: XakameTheme.bg,
      appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(gradient: XakameTheme.darkGradient),
        child: SafeArea(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 12),
                const Icon(
                  Icons.flag_rounded,
                  color: XakameTheme.amber,
                  size: 48,
                ),
                const SizedBox(height: 20),
                const Text(
                  'Waa maxay yoolkaaga ugu weyn?',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Dooro hadafkaaga ama qor mid cusub',
                  style: TextStyle(fontSize: 14, color: Colors.white54),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 2.2,
                  ),
                  itemCount: _chipGoals.length,
                  itemBuilder: (context, index) {
                    final g = _chipGoals[index];
                    final text = g['text'] as String;
                    final icon = g['icon'] as IconData;
                    bool isSelected = _selectedGoal == text;
                    return GestureDetector(
                      onTap: () => _onChipSelected(text),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? XakameTheme.amber.withValues(alpha: 0.15)
                              : XakameTheme.card,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected
                                ? XakameTheme.amber
                                : XakameTheme.cardBorder,
                            width: isSelected ? 2 : 1,
                          ),
                        ),
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            Icon(
                              icon,
                              color: isSelected
                                  ? XakameTheme.amber
                                  : Colors.white54,
                              size: 22,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                text,
                                style: TextStyle(
                                  color: isSelected
                                      ? XakameTheme.amber
                                      : Colors.white70,
                                  fontSize: 12,
                                  fontWeight: isSelected
                                      ? FontWeight.bold
                                      : FontWeight.w500,
                                ),
                                maxLines: 2,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 24),
                TextField(
                  controller: _customGController,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: 'Ama qor hadaf cusub...',
                    hintStyle: const TextStyle(color: Colors.white38),
                    filled: true,
                    fillColor: XakameTheme.card,
                    prefixIcon: const Icon(
                      Icons.edit_rounded,
                      color: Colors.white38,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  onTap: () =>
                      setState(() => _selectedGoal = _customGController.text),
                ),
                const SizedBox(height: 36),
                AnimatedPrimaryButton(
                  text: 'Xaqiiji oo Bilaw',
                  icon: Icons.check_circle_outline_rounded,
                  onPressed: isButtonEnabled
                      ? () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => AppSelectionScreen(
                              hoursPerDay: widget.hoursPerDay,
                              goal: _selectedGoal.trim(),
                              userName: widget.userName,
                            ),
                          ),
                        )
                      : null,
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
