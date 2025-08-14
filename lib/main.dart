import 'dart:math';
import 'package:flutter/material.dart';

void main() {
  runApp(const AnimalHomeGameApp());
}

class AnimalHomeGameApp extends StatelessWidget {
  const AnimalHomeGameApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'משחק החיות',
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF64B5F6)),
          fontFamily: 'Arial',
        ),
        home: const GameScreen(),
      ),
    );
  }
}

class Animal {
  final String name;
  final String emoji;
  final Color color;

  const Animal(this.name, this.emoji, this.color);
}

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with TickerProviderStateMixin {
  late final List<Animal> _allAnimals;
  final Set<String> _matched = {};
  final Random _rng = Random();

  List<Animal> _currentChoices = [];
  Animal? _target;
  int _stage = 0;

  late final AnimationController _successCtrl;
  late final Animation<double> _successScale;

  late final AnimationController _shakeCtrl;
  int _wrongIndex = -1;

  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _allAnimals = _buildAnimals();
    _successCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );
    _successScale = CurvedAnimation(
      parent: _successCtrl,
      curve: Curves.elasticOut,
    );

    _shakeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );

    _startNewRound();
  }

  @override
  void dispose() {
    _successCtrl.dispose();
    _shakeCtrl.dispose();
    super.dispose();
  }

  List<Animal> _buildAnimals() {
    final colors = [
      const Color(0xFFFFCDD2),
      const Color(0xFFF8BBD0),
      const Color(0xFFE1BEE7),
      const Color(0xFFD1C4E9),
      const Color(0xFFC5CAE9),
      const Color(0xFFBBDEFB),
      const Color(0xFFB3E5FC),
      const Color(0xFFB2EBF2),
      const Color(0xFFB2DFDB),
      const Color(0xFFC8E6C9),
      const Color(0xFFDCEDC8),
      const Color(0xFFF0F4C3),
      const Color(0xFFFFF9C4),
      const Color(0xFFFFECB3),
      const Color(0xFFFFE0B2),
      const Color(0xFFFFCCBC),
      const Color(0xFFD7CCC8),
      const Color(0xFFCFD8DC),
    ];
    Color pick(int i) => colors[i % colors.length];

    return [
      Animal('כלב', '🐶', pick(0)),
      Animal('חתול', '🐱', pick(1)),
      Animal('עכבר', '🐭', pick(2)),
      Animal('אוגר', '🐹', pick(3)),
      Animal('ארנב', '🐰', pick(4)),
      Animal('שועל', '🦊', pick(5)),
      Animal('דוב', '🐻', pick(6)),
      Animal('פנדה', '🐼', pick(7)),
      Animal('קואלה', '🐨', pick(8)),
      Animal('טיגריס', '🐯', pick(9)),
      Animal('אריה', '🦁', pick(10)),
      Animal('פרה', '🐮', pick(11)),
      Animal('חזיר', '🐷', pick(12)),
      Animal('צפרדע', '🐸', pick(13)),
      Animal('קוף', '🐵', pick(14)),
      Animal('תרנגולת', '🐔', pick(15)),
      Animal('פינגווין', '🐧', pick(16)),
      Animal('ציפור', '🐦', pick(17)),
      Animal('אפרוח', '🐤', pick(0)),
      Animal('ברווז', '🦆', pick(1)),
      Animal('נשר', '🦅', pick(2)),
      Animal('ינשוף', '🦉', pick(3)),
      Animal('עטלף', '🦇', pick(4)),
      Animal('זאב', '🐺', pick(5)),
      Animal('חד־קרן', '🦄', pick(6)),
      Animal('דבורה', '🐝', pick(7)),
      Animal('פרפר', '🦋', pick(8)),
      Animal('חילזון', '🐌', pick(9)),
      Animal('פרת משה רבנו', '🐞', pick(10)),
      Animal('נמלה', '🐜', pick(11)),
      Animal('חיפושית', '🪲', pick(12)),
      Animal('עכביש', '🕷️', pick(13)),
      Animal('עקרב', '🦂', pick(14)),
      Animal('צב', '🐢', pick(15)),
      Animal('נחש', '🐍', pick(16)),
      Animal('לטאה', '🦎', pick(17)),
      Animal('תמנון', '🐙', pick(0)),
      Animal('דיונון', '🦑', pick(1)),
      Animal('סרטן', '🦀', pick(2)),
      Animal('לובסטר', '🦞', pick(3)),
      Animal('שרימפס', '🦐', pick(4)),
      Animal('דג טרופי', '🐠', pick(5)),
      Animal('דג', '🐟', pick(6)),
      Animal('דג נפוחית', '🐡', pick(7)),
      Animal('דולפין', '🐬', pick(8)),
      Animal('לווייתן כחול', '🐋', pick(9)),
      Animal('לווייתן', '🐳', pick(10)),
      Animal('כריש', '🦈', pick(11)),
      Animal('תנין', '🐊', pick(12)),
      Animal('ג׳ירפה', '🦒', pick(13)),
    ];
  }

  void _startNewRound() {
    final remaining = _allAnimals
        .where((a) => !_matched.contains(a.name))
        .toList();
    if (remaining.isEmpty) {
      setState(() => _finished = true);
      return;
    }
    final target = remaining[_rng.nextInt(remaining.length)];
    final pool = _allAnimals.where((a) => a.name != target.name).toList();
    pool.shuffle(_rng);
    final fillers = pool.take(2).toList();
    final choices = [target, ...fillers]..shuffle(_rng);

    setState(() {
      _currentChoices = choices;
      _target = target;
      _wrongIndex = -1;
      _stage = _matched.length + 1;
    });
  }

  void _onTapChoice(int index) async {
    if (_finished || _target == null) return;
    final chosen = _currentChoices[index];
    if (chosen.name == _target!.name) {
      _matched.add(chosen.name);
      await _successCtrl.forward();
      await Future.delayed(const Duration(milliseconds: 250));
      _successCtrl.reset();
      _startNewRound();
    } else {
      setState(() => _wrongIndex = index);
      _shakeCtrl.forward(from: 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final total = _allAnimals.length;
    return Scaffold(
      backgroundColor: const Color(0xFFF8FBFF),
      appBar: AppBar(
        title: const Text('משחק החיות'),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'התחל מחדש',
            onPressed: _resetGame,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: _finished ? _buildFinish(context) : _buildRound(context, total),
      ),
    );
  }

  Widget _buildRound(BuildContext context, int total) {
    final target = _target!;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        children: [
          _ProgressBar(current: _matched.length, total: total),
          const SizedBox(height: 12),
          Text('שלב $_stage מתוך $total'),
          const SizedBox(height: 16),
          _TargetHouseCard(animal: target, scale: _successScale),
          const SizedBox(height: 20),
          Expanded(
            child: GridView.builder(
              physics: const BouncingScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisExtent: 150,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
              itemCount: _currentChoices.length,
              itemBuilder: (context, index) {
                final a = _currentChoices[index];
                final isWrong = index == _wrongIndex;
                return _Shake(
                  controller: _shakeCtrl,
                  enabled: isWrong,
                  child: _AnimalCard(
                    animal: a,
                    onTap: () => _onTapChoice(index),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          const Text('לחצו על החיה המתאימה לבית!'),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _buildFinish(BuildContext context) {
    _successCtrl.forward(); // הפעלה של האנימציה
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ScaleTransition(
              scale: _successScale,
              child: const Text('🎉', style: TextStyle(fontSize: 96)),
            ),
            const SizedBox(height: 12),
            const Text('כל הכבוד!'),
            const SizedBox(height: 8),
            const Text('התאמתם את כל החיות לבית שלהן!'),
            const SizedBox(height: 24),
            FilledButton(onPressed: _resetGame, child: const Text('שחקו שוב')),
          ],
        ),
      ),
    );
  }

  void _resetGame() {
    setState(() {
      _matched.clear();
      _finished = false;
    });
    _startNewRound();
  }
}

// ====== Widgets ======

class _TargetHouseCard extends StatelessWidget {
  final Animal animal;
  final Animation<double> scale;

  const _TargetHouseCard({required this.animal, required this.scale});

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: scale.drive(Tween(begin: 0.95, end: 1.0)),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF3E0),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFFFE0B2)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('🏠', style: TextStyle(fontSize: 56)),
            const SizedBox(width: 16),
            Text('הבית של ${animal.name}'),
          ],
        ),
      ),
    );
  }
}

class _AnimalCard extends StatelessWidget {
  final Animal animal;
  final VoidCallback onTap;

  const _AnimalCard({required this.animal, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: onTap,
      child: Ink(
        decoration: BoxDecoration(
          color: animal.color,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(animal.emoji, style: const TextStyle(fontSize: 40)),
              const SizedBox(width: 12),
              Text(animal.name),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProgressBar extends StatelessWidget {
  final int current;
  final int total;

  const _ProgressBar({required this.current, required this.total});

  @override
  Widget build(BuildContext context) {
    final fraction = total == 0 ? 0.0 : current / total;
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: LinearProgressIndicator(value: fraction),
    );
  }
}

class _Shake extends StatelessWidget {
  final Widget child;
  final AnimationController controller;
  final bool enabled;

  const _Shake({
    required this.child,
    required this.controller,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    if (!enabled) return child;
    return AnimatedBuilder(
      animation: controller,
      builder: (context, child) {
        final dx = sin(controller.value * pi * 4) * 8;
        return Transform.translate(offset: Offset(dx, 0), child: child);
      },
      child: child,
    );
  }
}
