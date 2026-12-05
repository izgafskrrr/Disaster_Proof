import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../data/game_data.dart';
import '../data/game_state.dart';
import '../logic/scoring.dart';
import '../widgets/disaster_effects.dart';
import '../widgets/stage.dart';
import '../widgets/ui.dart';
import 'result_screen.dart';

class SimulationScreen extends StatefulWidget {
  const SimulationScreen({super.key});

  @override
  State<SimulationScreen> createState() => _SimulationScreenState();
}

class _SimulationScreenState extends State<SimulationScreen>
    with SingleTickerProviderStateMixin {
  static const duration = Duration(seconds: 10);
  late final AnimationController _c;
  late final DisasterType type;
  late final double strength;

  @override
  void initState() {
    super.initState();
    type = game.disaster ?? DisasterType.storm;
    strength = houseStrength(game.house, type);
    _c = AnimationController(vsync: this, duration: duration)
      ..addStatusListener((s) {
        if (s == AnimationStatus.completed) _finish();
      })
      ..forward();
  }

  void _finish() {
    if (!mounted) return;
    game.finishSimulation(type);
    Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const ResultScreen()));
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  /// HP ของบ้าน: ลดลงตามเวลา และจบที่ค่าความแข็งแรงของวัสดุ
  double _hp(double t) =>
      100 - (100 - strength) * Curves.easeInOut.transform(t);

  Offset _shake(double t) {
    final amp = switch (type) {
      DisasterType.earthquake => 9.0,
      DisasterType.storm => 3.0,
      DisasterType.flood => 1.0,
      DisasterType.wildfire => 1.5,
    };
    final f = type == DisasterType.earthquake ? 70.0 : 40.0;
    return Offset(sin(t * f) * amp, cos(t * f * 1.3) * amp * 0.5);
  }

  @override
  Widget build(BuildContext context) {
    final info = disasterInfo(type);
    return Scaffold(
      body: AnimatedBuilder(
        animation: Listenable.merge([_c, game]),
        builder: (context, _) {
          final t = _c.value;
          final hp = _hp(t);
          final secs = (t * duration.inSeconds).floor();
          final progress = Curves.easeIn.transform(t);
          return Stack(
            fit: StackFit.expand,
            children: [
              StageScene(
                house: game.house,
                rotation: game.rotation,
                shake: _shake(t),
                damageOf: (p) => (1 - p.resist(type) / 100) * progress * 1.15,
              ),
              IgnorePointer(
                child: CustomPaint(painter: DisasterEffectPainter(type, t)),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      FramePanel(
                        asset: Img.frameSilver,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                        // 3 คอลัมน์กว้างเท่ากัน + โครงสร้างเหมือนกัน (ป้ายบน / ค่าล่าง)
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: _stat(
                                'Timing',
                                _statText(
                                    '00 : ${secs.toString().padLeft(2, '0')}'),
                              ),
                            ),
                            _divider(),
                            Expanded(
                              child: _stat('Test Status',
                                  _statText('Simulating...', color: kOrange)),
                            ),
                            _divider(),
                            Expanded(
                              child: _stat(
                                info.nameEn,
                                Icon(info.icon, color: kPanelText, size: 20),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          RoundIconButton(
                            onTap: () => game.rotate(-1),
                            child: rotateIcon(flip: true),
                          ),
                          RoundIconButton(
                            onTap: () => game.rotate(1),
                            child: rotateIcon(),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      FramePanel(
                        asset: Img.frameSilver,
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            Image.asset(Img.iconHouse, width: 32),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      const Text('House Integrity',
                                          style: TextStyle(
                                              color: kPanelText,
                                              fontWeight: FontWeight.w700)),
                                      Text('${hp.round()}%',
                                          style: const TextStyle(
                                              color: kPanelText,
                                              fontWeight: FontWeight.w700)),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(6),
                                    child: LinearProgressIndicator(
                                      value: hp / 100,
                                      minHeight: 10,
                                      backgroundColor: Colors.black38,
                                      color: hp > 60
                                          ? kOrange
                                          : hp > 30
                                              ? Colors.deepOrange
                                              : Colors.redAccent,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _divider() =>
      Container(width: 1, height: 36, color: Colors.white24);

  Widget _statText(String text, {Color? color}) => Text(text,
      textAlign: TextAlign.center,
      style: TextStyle(
          color: color ?? kPanelText,
          fontSize: 13,
          fontWeight: FontWeight.w700));

  /// ป้ายชื่ออยู่บน ค่า/ไอคอนอยู่ล่าง สูงเท่ากันทุกคอลัมน์ จึงเรียงตรงกัน
  Widget _stat(String label, Widget value) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white60, fontSize: 11)),
        const SizedBox(height: 4),
        SizedBox(height: 20, child: Center(child: value)),
      ],
    );
  }
}
