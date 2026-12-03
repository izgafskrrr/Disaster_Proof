import 'package:material_ui/material_ui.dart';

import '../data/game_data.dart';
import '../data/game_state.dart';
import '../widgets/ui.dart';
import 'simulation_screen.dart';

/// เลือกภัยพิบัติรอบเดียว ตอนกดทดสอบบ้านที่สร้างเสร็จแล้ว
class DisasterSelectScreen extends StatefulWidget {
  const DisasterSelectScreen({super.key});

  @override
  State<DisasterSelectScreen> createState() => _DisasterSelectScreenState();
}

class _DisasterSelectScreenState extends State<DisasterSelectScreen> {
  DisasterType selected = DisasterType.storm;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ScreenBackground(
        asset: Img.bgBuild,
        dim: 0.5,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(children: [
                  RoundIconButton(
                    onTap: () => Navigator.of(context).pop(),
                    child: const Icon(Icons.arrow_back, color: Colors.white),
                  ),
                ]),
                const SizedBox(height: 8),
                const FramePanel(
                  asset: Img.frameSilver,
                  padding: EdgeInsets.symmetric(horizontal: 28, vertical: 12),
                  child: Text('Choose Disaster',
                      style: TextStyle(
                          color: kPanelText,
                          fontSize: 22,
                          fontWeight: FontWeight.w800)),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: GridView.count(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.95,
                    children: [
                      for (final d in disasters) _card(d),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                ImgButton(
                  asset: Img.buttonPlay,
                  label: '▶  START',
                  width: 260,
                  height: 72,
                  fontSize: 24,
                  onTap: () {
                    game.disaster = selected;
                    Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => const SimulationScreen()));
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _card(DisasterInfo d) {
    final isSel = d.type == selected;
    return GestureDetector(
      onTap: () => setState(() => selected = d.type),
      child: FramePanel(
        asset: Img.materialsFrame,
        borderColor: isSel ? kOrange : null,
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(d.icon, color: d.color, size: 52),
            const SizedBox(height: 8),
            Text(d.name,
                style: const TextStyle(
                    color: kPanelText,
                    fontSize: 18,
                    fontWeight: FontWeight.w800)),
            Text(d.nameEn,
                style: const TextStyle(color: Colors.white54, fontSize: 12)),
            const SizedBox(height: 6),
            Text(d.desc,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}
