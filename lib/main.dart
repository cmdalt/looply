import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Quit Smoking Tracker',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        useMaterial3: true,
        fontFamily: 'Roboto',
      ),
      home: const SmokingTrackerPage(),
    );
  }
}

class Milestone {
  final String title;
  final Duration duration;
  final Color color;
  final DateTime startDate;

  const Milestone({
    required this.title,
    required this.duration,
    required this.color,
    required this.startDate,
  });
}
List<Milestone> getDefaultMilestones(DateTime baseTime) {
  return [
    Milestone(
      title: 'Part 1',
      duration: const Duration(days: 3),
      color: const Color(0xFF30D158), // Green
      startDate: baseTime,
    ),
    Milestone(
      title: 'Part 2',
      duration: const Duration(days: 21),
      color: const Color(0xFF0A84FF), // Blue
      startDate: baseTime,
    ),
    Milestone(
      title: 'Part 3',
      duration: const Duration(days: 44),
      color: const Color(0xFFFF375F), // Pink
      startDate: baseTime,
    ),
    Milestone(
      title: 'Part 4',
      duration: const Duration(days: 66),
      color: const Color(0xFFBF5AF2), // Purple
      startDate: baseTime,
    ),
  ];
}
class SmokingTrackerPage extends StatefulWidget {
  const SmokingTrackerPage({super.key});

  @override
  State<SmokingTrackerPage> createState() => _SmokingTrackerPageState();
}

class _SmokingTrackerPageState extends State<SmokingTrackerPage> {
  late DateTime quitTime;
  Timer? _timer;
  int get ringCount => allMilestones.length;
  late List<Milestone> allMilestones;

  static const String _quitTimeKey = 'quit_time';
  static const String _milestonesKey = 'milestones_list';

  @override
  void initState() {
    super.initState();
    // Default quitTime is 10 minutes ago, so the 20-min progress ring is 50% full right away
    quitTime = DateTime.now().subtract(const Duration(minutes: 10));
    allMilestones = getDefaultMilestones(quitTime);
    _loadQuitTime();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() {});
      }
    });
  }

  Future<void> _loadQuitTime() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedTimeStr = prefs.getString(_quitTimeKey);
      if (savedTimeStr != null) {
        final savedTime = DateTime.tryParse(savedTimeStr);
        if (savedTime != null) {
          setState(() {
            quitTime = savedTime;
          });
        }
      }

      final savedMilestonesJson = prefs.getString(_milestonesKey);
      if (savedMilestonesJson != null) {
        final List<dynamic> decoded = jsonDecode(savedMilestonesJson);
        setState(() {
          allMilestones = decoded.map((item) {
            return Milestone(
              title: item['title'] as String,
              duration: Duration(milliseconds: item['durationMs'] as int),
              color: Color(item['colorValue'] as int),
              startDate: item['startDate'] != null
                  ? DateTime.parse(item['startDate'] as String)
                  : (savedTimeStr != null ? DateTime.parse(savedTimeStr) : quitTime),
            );
          }).toList();
        });
      }
    } catch (e) {
      debugPrint('Error loading settings: $e');
    }
  }

  Future<void> _saveQuitTime(DateTime time) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_quitTimeKey, time.toIso8601String());
    } catch (e) {
      debugPrint('Error saving quit time: $e');
    }
  }



  Future<void> _saveMilestones(List<Milestone> list) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = list.map((m) => {
        'title': m.title,
        'durationMs': m.duration.inMilliseconds,
        'colorValue': m.color.value,
        'startDate': m.startDate.toIso8601String(),
      }).toList();
      await prefs.setString(_milestonesKey, jsonEncode(encoded));
    } catch (e) {
      debugPrint('Error saving milestones: $e');
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  double calculateProgress(DateTime quitTime, Duration targetDuration) {
    final elapsed = DateTime.now().difference(quitTime);
    if (elapsed.isNegative) return 0.0;
    final progress = elapsed.inMilliseconds / targetDuration.inMilliseconds;
    return progress.clamp(0.0, 1.0);
  }

  String getElapsedText(DateTime quitTime, Duration targetDuration) {
    final elapsed = DateTime.now().difference(quitTime);
    if (elapsed >= targetDuration) {
      return 'Completed';
    }
    if (elapsed.isNegative) {
      return 'Not started';
    }
    if (elapsed.inDays > 0) {
      final hours = elapsed.inHours % 24;
      return '${elapsed.inDays} Day${elapsed.inDays > 1 ? 's' : ''}${hours > 0 ? ' $hours Hour${hours > 1 ? 's' : ''}' : ''}';
    } else if (elapsed.inHours > 0) {
      final minutes = elapsed.inMinutes % 60;
      return '${elapsed.inHours} Hour${elapsed.inHours > 1 ? 's' : ''}${minutes > 0 ? ' $minutes Minute${minutes > 1 ? 's' : ''}' : ''}';
    } else if (elapsed.inMinutes > 0) {
      final seconds = elapsed.inSeconds % 60;
      return '${elapsed.inMinutes} Minute${elapsed.inMinutes > 1 ? 's' : ''}${seconds > 0 ? ' $seconds Second${seconds > 1 ? 's' : ''}' : ''}';
    } else {
      return '${elapsed.inSeconds} Second${elapsed.inSeconds > 1 ? 's' : ''}';
    }
  }



  List<Milestone> _getActiveMilestones() {
    List<Milestone> selected = List.from(allMilestones);
    selected.sort((a, b) {
      final dateCompare = a.startDate.compareTo(b.startDate);
      if (dateCompare != 0) return dateCompare;
      return a.duration.compareTo(b.duration);
    });
    return selected.take(ringCount).toList().reversed.toList();
  }

  @override
  Widget build(BuildContext context) {
    final activeMilestones = _getActiveMilestones();
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF0F0B24), // Rich dark purple background
              Color(0xFF070512), // Deep purple-black
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Top 50%: Chart Section
              Expanded(
                flex: 1,
                child: _buildChartSection(activeMilestones),
              ),
              // Bottom 50%: Targets Section
              Expanded(
                flex: 1,
                child: _buildTargetsSection(activeMilestones),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openSettingsPage({int? editIndex}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SettingsPage(
          initialQuitTime: quitTime,
          initialMilestones: allMilestones,
          initialEditIndex: editIndex,
          onSave: (newQuitTime, newMilestones) {
            setState(() {
              quitTime = newQuitTime;
              allMilestones = newMilestones;
            });
            _saveQuitTime(newQuitTime);
            _saveMilestones(newMilestones);
          },
        ),
      ),
    );
  }

  Widget _buildChartSection(List<Milestone> milestones) {
    final List<double> progresses = milestones.map((m) => calculateProgress(m.startDate, m.duration)).toList();
    final List<Color> colors = milestones.map((m) => m.color).toList();

    return Stack(
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final padding = 32.0;
            final maxSize = (constraints.maxWidth < constraints.maxHeight
                ? constraints.maxWidth
                : constraints.maxHeight) - padding;

            final count = milestones.isEmpty ? 1 : milestones.length;
            final spacing = 8.0;
            final minInnerRadius = 24.0;

            double calculatedWidth = (maxSize - 2 * (count - 1) * spacing - 2 * minInnerRadius) / (2 * count - 1);

            if (calculatedWidth < 4.0) calculatedWidth = 4.0;
            if (calculatedWidth > 36.0) calculatedWidth = 36.0;

            return Center(
              child: SizedBox(
                width: maxSize,
                height: maxSize,
                child: Center(
                  child: CustomPaint(
                    painter: ConcentricProgressPainter(
                      progresses: progresses,
                      colors: colors,
                      strokeWidth: calculatedWidth,
                      spacing: spacing,
                    ),
                    size: Size(maxSize, maxSize),
                  ),
                ),
              ),
            );
          },
        ),
        Positioned(
          top: 20,
          right: 20,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: _openSettingsPage,
              customBorder: const CircleBorder(),
              child: Ink(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: const Color(0xFFBF5AF2),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFBF5AF2).withOpacity(0.4),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                  border: Border.all(
                    color: Colors.white24,
                    width: 1.5,
                  ),
                ),
                child: const Icon(
                  Icons.edit_rounded,
                  color: Colors.white,
                  size: 18,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTargetsSection(List<Milestone> milestones) {
    final sortedMilestones = milestones.reversed.toList();
    final List<double> progresses = sortedMilestones.map((m) => calculateProgress(m.startDate, m.duration)).toList();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'TARGETS',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: Colors.white38,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: ListView.builder(
              physics: const BouncingScrollPhysics(),
              itemCount: sortedMilestones.length,
              itemBuilder: (context, index) {
                final milestone = sortedMilestones[index];
                final progress = progresses[index];
                final elapsedText = getElapsedText(milestone.startDate, milestone.duration);

                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                  child: InkWell(
                    onTap: () {
                      final editIndex = allMilestones.indexOf(milestone);
                      if (editIndex != -1) {
                        _openSettingsPage(editIndex: editIndex);
                      }
                    },
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.all(16.0),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.02),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.04),
                          width: 1.0,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.access_time_filled,
                                    color: milestone.color,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    milestone.title,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                elapsedText,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white70,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(4),
                                  child: LinearProgressIndicator(
                                    value: progress,
                                    backgroundColor: Colors.white.withOpacity(0.05),
                                    valueColor: AlwaysStoppedAnimation<Color>(milestone.color),
                                    minHeight: 6,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Text(
                                '${(progress * 100).toInt()}%',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: milestone.color,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class ConcentricProgressPainter extends CustomPainter {
  final List<double> progresses; // index 0 is outermost, index 3 is innermost
  final List<Color> colors;
  final double strokeWidth;
  final double spacing;

  ConcentricProgressPainter({
    required this.progresses,
    required this.colors,
    required this.strokeWidth,
    required this.spacing,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxRadius = (size.width - strokeWidth) / 2;

    const double pi = 3.141592653589793;
    const double targetGapWidth = 5.0; // Desired physical gap width in pixels

    for (int i = 0; i < progresses.length; i++) {
      final radius = maxRadius - i * (strokeWidth + spacing);
      if (radius <= 0) break;

      // Calculate gap angle dynamically for each ring radius to keep gap width constant
      final double gapAngle = targetGapWidth / radius;
      final double sweepAngleMax = (pi / 2) - gapAngle;

      final trackPaint = Paint()
        ..color = colors[i].withOpacity(0.12)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.butt; // Flat edges for clean cuts

      final progressPaint = Paint()
        ..color = colors[i]
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.butt; // Flat edges for clean cuts

      final progress = progresses[i];
      final rect = Rect.fromCircle(center: center, radius: radius);

      for (int j = 0; j < 4; j++) {
        final double startAngleRaw = -pi / 2 + j * (pi / 2);
        final double startAngle = startAngleRaw + gapAngle / 2;

        // Draw background track segment
        canvas.drawArc(
          rect,
          startAngle,
          sweepAngleMax,
          false,
          trackPaint,
        );

        // Draw progress segment
        final double segmentProgress = ((progress - j * 0.25) / 0.25).clamp(0.0, 1.0);
        if (segmentProgress > 0.0) {
          canvas.drawArc(
            rect,
            startAngle,
            segmentProgress * sweepAngleMax,
            false,
            progressPaint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant ConcentricProgressPainter oldDelegate) {
    return true; // Simple rebuild
  }
}

String formatDurationEnglish(int value, String unit) {
  if (unit == 'Days') {
    if (value == 7) return '1 Week';
    if (value == 14) return '2 Weeks';
    if (value == 21) return '3 Weeks';
    if (value == 30) return '1 Month';
    return '$value Days';
  } else if (unit == 'Hours') {
    return '$value Hours';
  } else {
    return '$value Minutes';
  }
}

class SettingsPage extends StatefulWidget {
  final DateTime initialQuitTime;
  final List<Milestone> initialMilestones;
  final Function(DateTime, List<Milestone>) onSave;
  final int? initialEditIndex;

  const SettingsPage({
    super.key,
    required this.initialQuitTime,
    required this.initialMilestones,
    required this.onSave,
    this.initialEditIndex,
  });

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late DateTime quitTime;
  late List<Milestone> milestones;

  static const List<Color> milestoneColors = [
    Color(0xFF30D158), // Green
    Color(0xFF0A84FF), // Blue
    Color(0xFFFF375F), // Pink
    Color(0xFFBF5AF2), // Purple
    Color(0xFF64D2FF), // Teal
    Color(0xFFFF9F0A), // Orange
    Color(0xFF5E5CE6), // Indigo
    Color(0xFFFF453A), // Red
    Color(0xFFFFCC00), // Yellow
    Color(0xFFAC8E68), // Brown
  ];

  @override
  void initState() {
    super.initState();
    quitTime = widget.initialQuitTime;
    milestones = List.from(widget.initialMilestones);
    if (widget.initialEditIndex != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _editMilestone(widget.initialEditIndex!);
      });
    }
  }

  Color _getUnusedColor() {
    for (final color in milestoneColors) {
      if (!milestones.any((m) => m.color.value == color.value)) {
        return color;
      }
    }
    return milestoneColors[milestones.length % milestoneColors.length];
  }

  Future<void> _editMilestone(int index) async {
    final milestone = milestones[index];
    final updatedMilestone = await Navigator.push<Milestone>(
      context,
      MaterialPageRoute(
        builder: (context) => EditMilestonePage(
          milestone: milestone,
          milestoneColors: milestoneColors,
        ),
      ),
    );

    if (updatedMilestone != null && mounted) {
      setState(() {
        milestones[index] = updatedMilestone;
        milestones.sort((a, b) {
          final dateCompare = a.startDate.compareTo(b.startDate);
          if (dateCompare != 0) return dateCompare;
          return a.duration.compareTo(b.duration);
        });
      });
      widget.onSave(quitTime, milestones);
    }
  }

  Future<void> _addNewMilestone() async {
    final newMilestone = await Navigator.push<Milestone>(
      context,
      MaterialPageRoute(
        builder: (context) => AddMilestonePage(
          quitTime: quitTime,
          defaultColor: _getUnusedColor(),
          milestoneColors: milestoneColors,
        ),
      ),
    );

    if (newMilestone != null) {
      setState(() {
        milestones.add(newMilestone);
        milestones.sort((a, b) {
          final dateCompare = a.startDate.compareTo(b.startDate);
          if (dateCompare != 0) return dateCompare;
          return a.duration.compareTo(b.duration);
        });
      });
      widget.onSave(quitTime, milestones);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'TARGETS',
          style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5),
        ),
        centerTitle: true,
        backgroundColor: const Color(0xFF0F0B24),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.add_rounded, color: Color(0xFFBF5AF2)),
            onPressed: () {
              if (milestones.length >= 5) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('You can add a maximum of 5 targets.'),
                    backgroundColor: Colors.orangeAccent,
                  ),
                );
                return;
              }
              _addNewMilestone();
            },
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF0F0B24),
              Color(0xFF070512),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [




                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: milestones.length,
                        separatorBuilder: (context, index) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final m = milestones[index];
                          
                          String durationDisplay = '';
                          int val = m.duration.inMinutes;
                          String unit = 'Minutes';
                          if (m.duration.inDays > 0 && m.duration.inHours % 24 == 0 && m.duration.inMinutes % 60 == 0) {
                            val = m.duration.inDays;
                            unit = 'Days';
                          } else if (m.duration.inHours > 0 && m.duration.inMinutes % 60 == 0) {
                            val = m.duration.inHours;
                            unit = 'Hours';
                          }
                          durationDisplay = formatDurationEnglish(val, unit);

                          final startDay = m.startDate.day.toString().padLeft(2, '0');
                          final startMonth = m.startDate.month.toString().padLeft(2, '0');
                          final startYear = m.startDate.year;
                          final startHour = m.startDate.hour.toString().padLeft(2, '0');
                          final startMin = m.startDate.minute.toString().padLeft(2, '0');
                          final formattedStart = "$startDay/$startMonth/$startYear $startHour:$startMin";

                          return Container(
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.02),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: Colors.white.withOpacity(0.04),
                                width: 1.0,
                              ),
                            ),
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
                              leading: Container(
                                width: 16,
                                height: 16,
                                decoration: BoxDecoration(
                                  color: m.color,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              title: Text(
                                m.title,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              subtitle: Text(
                                'Duration: $durationDisplay • Start: $formattedStart',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Colors.white30,
                                ),
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(
                                      Icons.edit_rounded,
                                      color: Colors.white30,
                                      size: 18,
                                    ),
                                    onPressed: () => _editMilestone(index),
                                  ),
                                  const SizedBox(width: 4),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.delete_outline_rounded,
                                      color: Colors.redAccent,
                                      size: 18,
                                    ),
                                    onPressed: () {
                                      if (milestones.length <= 1) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(
                                            content: Text('At least 1 target is required.'),
                                            backgroundColor: Colors.redAccent,
                                          ),
                                        );
                                        return;
                                      }
                                      setState(() {
                                        milestones.removeAt(index);
                                      });
                                      widget.onSave(quitTime, milestones);
                                    },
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
              ),


            ],
          ),
        ),
      ),
    );
  }
}

class AddMilestonePage extends StatefulWidget {
  final DateTime quitTime;
  final Color defaultColor;
  final List<Color> milestoneColors;

  const AddMilestonePage({
    super.key,
    required this.quitTime,
    required this.defaultColor,
    required this.milestoneColors,
  });

  @override
  State<AddMilestonePage> createState() => _AddMilestonePageState();
}

class _AddMilestonePageState extends State<AddMilestonePage> {
  late final TextEditingController _titleController;
  late final TextEditingController _valueController;
  String _selectedUnit = 'Hours';
  bool _isAutoTitle = true;
  late Color _selectedColor;
  late DateTime _selectedStartDate;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController();
    _valueController = TextEditingController(text: '1');
    _selectedColor = widget.defaultColor;
    _selectedStartDate = widget.quitTime;

    // Set initial text for auto-generated title
    _titleController.text = formatDurationEnglish(1, 'Hours');
  }

  @override
  void dispose() {
    _titleController.dispose();
    _valueController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Add New Target',
          style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5),
        ),
        centerTitle: true,
        backgroundColor: const Color(0xFF0F0B24),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF0F0B24),
              Color(0xFF070512),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(20.0),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.02),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.04),
                            width: 1.0,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextField(
                              controller: _titleController,
                              maxLength: 10,
                              onChanged: (val) {
                                setState(() {
                                  _isAutoTitle = false;
                                });
                              },
                              decoration: const InputDecoration(
                                labelText: 'Target Title',
                                labelStyle: TextStyle(color: Colors.white60),
                                enabledBorder: UnderlineInputBorder(
                                  borderSide: BorderSide(color: Colors.white24),
                                ),
                                focusedBorder: UnderlineInputBorder(
                                  borderSide: BorderSide(color: Color(0xFFBF5AF2)),
                                ),
                              ),
                              style: const TextStyle(color: Colors.white),
                            ),
                            const SizedBox(height: 20),
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _valueController,
                                    keyboardType: TextInputType.number,
                                    onChanged: (valStr) {
                                      if (_isAutoTitle) {
                                        final intVal = int.tryParse(valStr) ?? 1;
                                        setState(() {
                                          _titleController.text =
                                              formatDurationEnglish(intVal, _selectedUnit);
                                        });
                                      }
                                    },
                                    decoration: const InputDecoration(
                                      labelText: 'Duration',
                                      labelStyle: TextStyle(color: Colors.white60),
                                      enabledBorder: UnderlineInputBorder(
                                        borderSide: BorderSide(color: Colors.white24),
                                      ),
                                      focusedBorder: UnderlineInputBorder(
                                        borderSide: BorderSide(color: Color(0xFFBF5AF2)),
                                      ),
                                    ),
                                    style: const TextStyle(color: Colors.white),
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: DropdownButtonFormField<String>(
                                    dropdownColor: const Color(0xFF1E1B3E),
                                    value: _selectedUnit,
                                    style: const TextStyle(color: Colors.white, fontSize: 16),
                                    decoration: const InputDecoration(
                                      labelText: 'Unit',
                                      labelStyle: TextStyle(color: Colors.white60),
                                      enabledBorder: UnderlineInputBorder(
                                        borderSide: BorderSide(color: Colors.white24),
                                      ),
                                      focusedBorder: UnderlineInputBorder(
                                        borderSide: BorderSide(color: Color(0xFFBF5AF2)),
                                      ),
                                    ),
                                    onChanged: (String? newValue) {
                                      if (newValue != null) {
                                        setState(() {
                                          _selectedUnit = newValue;
                                          if (_isAutoTitle) {
                                            final intVal =
                                                int.tryParse(_valueController.text) ?? 1;
                                            _titleController.text =
                                                formatDurationEnglish(intVal, _selectedUnit);
                                          }
                                        });
                                      }
                                    },
                                    items: const [
                                      DropdownMenuItem(value: 'Minutes', child: Text('Minutes')),
                                      DropdownMenuItem(value: 'Hours', child: Text('Hours')),
                                      DropdownMenuItem(value: 'Days', child: Text('Days')),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 24),
                            const Text(
                              'Start Date and Time',
                              style: TextStyle(color: Colors.white60, fontSize: 12),
                            ),
                            const SizedBox(height: 8),
                            InkWell(
                              onTap: () async {
                                final DateTime? pickedDate = await showDatePicker(
                                  context: context,
                                  initialDate: _selectedStartDate.isAfter(DateTime.now())
                                      ? DateTime.now()
                                      : _selectedStartDate,
                                  firstDate: DateTime(2020),
                                  lastDate: DateTime.now(),
                                  builder: (context, child) {
                                    return Theme(
                                      data: Theme.of(context).copyWith(
                                        colorScheme: const ColorScheme.dark(
                                          primary: Color(0xFFBF5AF2),
                                          onPrimary: Colors.white,
                                          surface: Color(0xFF1F1B3E),
                                          onSurface: Colors.white,
                                        ),
                                      ),
                                      child: child!,
                                    );
                                  },
                                );
                                if (pickedDate != null) {
                                  if (!context.mounted) return;
                                  final TimeOfDay? pickedTime = await showTimePicker(
                                    context: context,
                                    initialTime: TimeOfDay.fromDateTime(_selectedStartDate),
                                    builder: (context, child) {
                                      return Theme(
                                        data: Theme.of(context).copyWith(
                                          colorScheme: const ColorScheme.dark(
                                            primary: Color(0xFFBF5AF2),
                                            onPrimary: Colors.white,
                                            surface: Color(0xFF1F1B3E),
                                            onSurface: Colors.white,
                                          ),
                                        ),
                                        child: child!,
                                      );
                                    },
                                  );
                                  if (pickedTime != null) {
                                    setState(() {
                                      _selectedStartDate = DateTime(
                                        pickedDate.year,
                                        pickedDate.month,
                                        pickedDate.day,
                                        pickedTime.hour,
                                        pickedTime.minute,
                                      );
                                    });
                                  }
                                }
                              },
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16.0, vertical: 12.0),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.03),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: Colors.white.withOpacity(0.06),
                                    width: 1.0,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.calendar_today_rounded,
                                      color: Color(0xFFBF5AF2),
                                      size: 20,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        "${_selectedStartDate.day.toString().padLeft(2, '0')}/${_selectedStartDate.month.toString().padLeft(2, '0')}/${_selectedStartDate.year} ${_selectedStartDate.hour.toString().padLeft(2, '0')}:${_selectedStartDate.minute.toString().padLeft(2, '0')}",
                                        style: const TextStyle(color: Colors.white, fontSize: 14),
                                      ),
                                    ),
                                    const Icon(
                                      Icons.edit_calendar_rounded,
                                      color: Colors.white30,
                                      size: 16,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 24),
                            const Text(
                              'Color Selection',
                              style: TextStyle(color: Colors.white60, fontSize: 12),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 12,
                              runSpacing: 12,
                              children: widget.milestoneColors.map((color) {
                                final isSelected = _selectedColor.value == color.value;
                                return GestureDetector(
                                  onTap: () {
                                    setState(() {
                                      _selectedColor = color;
                                    });
                                  },
                                  child: Container(
                                    width: 36,
                                    height: 36,
                                    decoration: BoxDecoration(
                                      color: color,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: isSelected ? Colors.white : Colors.transparent,
                                        width: 2.0,
                                      ),
                                      boxShadow: isSelected
                                          ? [
                                              BoxShadow(
                                                color: color.withOpacity(0.5),
                                                blurRadius: 8,
                                                spreadRadius: 2,
                                              )
                                            ]
                                          : [],
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(24.0),
                child: ElevatedButton(
                  onPressed: () {
                    final intValue = int.tryParse(_valueController.text) ?? 1;
                    Duration duration;
                    if (_selectedUnit == 'Days') {
                      duration = Duration(days: intValue);
                    } else if (_selectedUnit == 'Hours') {
                      duration = Duration(hours: intValue);
                    } else {
                      duration = Duration(minutes: intValue);
                    }

                    String titleStr = _titleController.text.isNotEmpty
                        ? _titleController.text
                        : formatDurationEnglish(intValue, _selectedUnit);
                    if (titleStr.length > 10) {
                      titleStr = titleStr.substring(0, 10);
                    }

                    final newMilestone = Milestone(
                      title: titleStr,
                      duration: duration,
                      color: _selectedColor,
                      startDate: _selectedStartDate,
                    );

                    Navigator.pop(context, newMilestone);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFBF5AF2),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 18.0),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 8,
                    shadowColor: const Color(0xFFBF5AF2).withOpacity(0.4),
                  ),
                  child: const Text(
                    'ADD TARGET',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.0,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class EditMilestonePage extends StatefulWidget {
  final Milestone milestone;
  final List<Color> milestoneColors;

  const EditMilestonePage({
    super.key,
    required this.milestone,
    required this.milestoneColors,
  });

  @override
  State<EditMilestonePage> createState() => _EditMilestonePageState();
}

class _EditMilestonePageState extends State<EditMilestonePage> {
  late final TextEditingController _titleController;
  late final TextEditingController _valueController;
  late String _selectedUnit;
  late bool _isAutoTitle;
  late Color _selectedColor;
  late DateTime _selectedStartDate;

  @override
  void initState() {
    super.initState();
    final milestone = widget.milestone;
    _titleController = TextEditingController(text: milestone.title);

    int val = milestone.duration.inMinutes;
    String unit = 'Minutes';
    if (milestone.duration.inDays > 0 && milestone.duration.inHours % 24 == 0 && milestone.duration.inMinutes % 60 == 0) {
      val = milestone.duration.inDays;
      unit = 'Days';
    } else if (milestone.duration.inHours > 0 && milestone.duration.inMinutes % 60 == 0) {
      val = milestone.duration.inHours;
      unit = 'Hours';
    }

    _valueController = TextEditingController(text: val.toString());
    _selectedUnit = unit;
    _isAutoTitle = milestone.title == formatDurationEnglish(val, unit);
    _selectedColor = milestone.color;
    _selectedStartDate = milestone.startDate;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _valueController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Edit Target',
          style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5),
        ),
        centerTitle: true,
        backgroundColor: const Color(0xFF0F0B24),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.close_rounded, color: Colors.white),
            onPressed: () => Navigator.popUntil(context, (route) => route.isFirst),
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF0F0B24),
              Color(0xFF070512),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(20.0),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.02),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.04),
                            width: 1.0,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextField(
                              controller: _titleController,
                              maxLength: 10,
                              onChanged: (val) {
                                setState(() {
                                  _isAutoTitle = false;
                                });
                              },
                              decoration: const InputDecoration(
                                labelText: 'Target Title',
                                labelStyle: TextStyle(color: Colors.white60),
                                enabledBorder: UnderlineInputBorder(
                                  borderSide: BorderSide(color: Colors.white24),
                                ),
                                focusedBorder: UnderlineInputBorder(
                                  borderSide: BorderSide(color: Color(0xFFBF5AF2)),
                                ),
                              ),
                              style: const TextStyle(color: Colors.white),
                            ),
                            const SizedBox(height: 20),
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _valueController,
                                    keyboardType: TextInputType.number,
                                    onChanged: (valStr) {
                                      if (_isAutoTitle) {
                                        final intVal = int.tryParse(valStr) ?? 1;
                                        setState(() {
                                          _titleController.text =
                                              formatDurationEnglish(intVal, _selectedUnit);
                                        });
                                      }
                                    },
                                    decoration: const InputDecoration(
                                      labelText: 'Duration',
                                      labelStyle: TextStyle(color: Colors.white60),
                                      enabledBorder: UnderlineInputBorder(
                                        borderSide: BorderSide(color: Colors.white24),
                                      ),
                                      focusedBorder: UnderlineInputBorder(
                                        borderSide: BorderSide(color: Color(0xFFBF5AF2)),
                                      ),
                                    ),
                                    style: const TextStyle(color: Colors.white),
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: DropdownButtonFormField<String>(
                                    dropdownColor: const Color(0xFF1E1B3E),
                                    value: _selectedUnit,
                                    style: const TextStyle(color: Colors.white, fontSize: 16),
                                    decoration: const InputDecoration(
                                      labelText: 'Unit',
                                      labelStyle: TextStyle(color: Colors.white60),
                                      enabledBorder: UnderlineInputBorder(
                                        borderSide: BorderSide(color: Colors.white24),
                                      ),
                                      focusedBorder: UnderlineInputBorder(
                                        borderSide: BorderSide(color: Color(0xFFBF5AF2)),
                                      ),
                                    ),
                                    onChanged: (String? newValue) {
                                      if (newValue != null) {
                                        setState(() {
                                          _selectedUnit = newValue;
                                          if (_isAutoTitle) {
                                            final intVal =
                                                int.tryParse(_valueController.text) ?? 1;
                                            _titleController.text =
                                                formatDurationEnglish(intVal, _selectedUnit);
                                          }
                                        });
                                      }
                                    },
                                    items: const [
                                      DropdownMenuItem(value: 'Minutes', child: Text('Minutes')),
                                      DropdownMenuItem(value: 'Hours', child: Text('Hours')),
                                      DropdownMenuItem(value: 'Days', child: Text('Days')),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 24),
                            const Text(
                              'Start Date and Time',
                              style: TextStyle(color: Colors.white60, fontSize: 12),
                            ),
                            const SizedBox(height: 8),
                            InkWell(
                              onTap: () async {
                                final DateTime? pickedDate = await showDatePicker(
                                  context: context,
                                  initialDate: _selectedStartDate.isAfter(DateTime.now())
                                      ? DateTime.now()
                                      : _selectedStartDate,
                                  firstDate: DateTime(2020),
                                  lastDate: DateTime.now(),
                                  builder: (context, child) {
                                    return Theme(
                                      data: Theme.of(context).copyWith(
                                        colorScheme: const ColorScheme.dark(
                                          primary: Color(0xFFBF5AF2),
                                          onPrimary: Colors.white,
                                          surface: Color(0xFF1F1B3E),
                                          onSurface: Colors.white,
                                        ),
                                      ),
                                      child: child!,
                                    );
                                  },
                                );
                                if (pickedDate != null) {
                                  if (!context.mounted) return;
                                  final TimeOfDay? pickedTime = await showTimePicker(
                                    context: context,
                                    initialTime: TimeOfDay.fromDateTime(_selectedStartDate),
                                    builder: (context, child) {
                                      return Theme(
                                        data: Theme.of(context).copyWith(
                                          colorScheme: const ColorScheme.dark(
                                            primary: Color(0xFFBF5AF2),
                                            onPrimary: Colors.white,
                                            surface: Color(0xFF1F1B3E),
                                            onSurface: Colors.white,
                                          ),
                                        ),
                                        child: child!,
                                      );
                                    },
                                  );
                                  if (pickedTime != null) {
                                    setState(() {
                                      _selectedStartDate = DateTime(
                                        pickedDate.year,
                                        pickedDate.month,
                                        pickedDate.day,
                                        pickedTime.hour,
                                        pickedTime.minute,
                                      );
                                    });
                                  }
                                }
                              },
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16.0, vertical: 12.0),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.03),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: Colors.white.withOpacity(0.06),
                                    width: 1.0,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.calendar_today_rounded,
                                      color: Color(0xFFBF5AF2),
                                      size: 20,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        "${_selectedStartDate.day.toString().padLeft(2, '0')}/${_selectedStartDate.month.toString().padLeft(2, '0')}/${_selectedStartDate.year} ${_selectedStartDate.hour.toString().padLeft(2, '0')}:${_selectedStartDate.minute.toString().padLeft(2, '0')}",
                                        style: const TextStyle(color: Colors.white, fontSize: 14),
                                      ),
                                    ),
                                    const Icon(
                                      Icons.edit_calendar_rounded,
                                      color: Colors.white30,
                                      size: 16,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 24),
                            const Text(
                              'Color Selection',
                              style: TextStyle(color: Colors.white60, fontSize: 12),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 12,
                              runSpacing: 12,
                              children: widget.milestoneColors.map((color) {
                                final isSelected = _selectedColor.value == color.value;
                                return GestureDetector(
                                  onTap: () {
                                    setState(() {
                                      _selectedColor = color;
                                    });
                                  },
                                  child: Container(
                                    width: 36,
                                    height: 36,
                                    decoration: BoxDecoration(
                                      color: color,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: isSelected ? Colors.white : Colors.transparent,
                                        width: 2.0,
                                      ),
                                      boxShadow: isSelected
                                          ? [
                                              BoxShadow(
                                                color: color.withOpacity(0.5),
                                                blurRadius: 8,
                                                spreadRadius: 2,
                                              )
                                            ]
                                          : [],
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(24.0),
                child: ElevatedButton(
                  onPressed: () {
                    final intValue = int.tryParse(_valueController.text) ?? 1;
                    Duration duration;
                    if (_selectedUnit == 'Days') {
                      duration = Duration(days: intValue);
                    } else if (_selectedUnit == 'Hours') {
                      duration = Duration(hours: intValue);
                    } else {
                      duration = Duration(minutes: intValue);
                    }

                    String titleStr = _titleController.text.isNotEmpty
                        ? _titleController.text
                        : formatDurationEnglish(intValue, _selectedUnit);
                    if (titleStr.length > 10) {
                      titleStr = titleStr.substring(0, 10);
                    }

                    final updatedMilestone = Milestone(
                      title: titleStr,
                      duration: duration,
                      color: _selectedColor,
                      startDate: _selectedStartDate,
                    );

                    Navigator.pop(context, updatedMilestone);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFBF5AF2),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 18.0),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 8,
                    shadowColor: const Color(0xFFBF5AF2).withOpacity(0.4),
                  ),
                  child: const Text(
                    'UPDATE TARGET',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.0,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
