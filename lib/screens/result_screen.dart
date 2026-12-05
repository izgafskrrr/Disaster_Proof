import 'package:material_ui/material_ui.dart';

import '../data/game_data.dart';
import '../data/game_state.dart';
import '../widgets/iso_grid.dart';
import '../widgets/ui.dart';

class ResultScreen extends StatelessWidget {
  const ResultScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final r = game.lastResult!;
    final info = disasterInfo(r.disaster);
    final passed = r.total >= passScore;

    return Scaffold(
      body: ScreenBackground(
        asset: Img.bgBuild,
        dim: 0.5,
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                const FramePanel(
                  asset: Img.frameSilver,
                  padding: EdgeInsets.symmetric(horizontal: 28, vertical: 10),
                  child: Text('Test Results',
                      style: TextStyle(
                          color: kPanelText,
                          fontSize: 22,
                          fontWeight: FontWeight.w800)),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 270,
                  child: IsoGrid(
                    house: game.house,
                    rotation: game.rotation,
                    // แสดงสภาพบ้านหลังภัยพิบัติ
                    damageOf: (p) => (1 - p.resist(r.disaster) / 100) * 1.15,
                  ),
                ),
                const SizedBox(height: 8),
                FramePanel(
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(info.icon, color: info.color),
                          const SizedBox(width: 8),
                          Text('ภัยพิบัติ: ${info.name}',
                              style: const TextStyle(
                                  color: Colors.white70, fontSize: 14)),
                        ],
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text('${r.total}',
                              style: const TextStyle(
                                  color: kOrange,
                                  fontSize: 64,
                                  fontWeight: FontWeight.w900)),
                          const Text('/100',
                              style: TextStyle(
                                  color: kPanelText,
                                  fontSize: 26,
                                  fontWeight: FontWeight.w700)),
                        ],
                      ),
                      Text(
                        passed
                            ? 'บ้านรอด! ผ่านเกณฑ์'
                            : 'ยังไม่ผ่านเกณฑ์ (ต้องได้ $passScore ขึ้นไป)',
                        style: TextStyle(
                            color:
                                passed ? Colors.greenAccent : Colors.redAccent,
                            fontWeight: FontWeight.w800,
                            fontSize: 16),
                      ),
                      const SizedBox(height: 12),
                      _bar('โครงสร้าง (Structural Integrity)', r.strength,
                          Icons.home_work_outlined),
                      _bar('ความคุ้มค่า (Value)', r.value,
                          Icons.savings_outlined),
                      _bar('การออกแบบ (Design)', r.design,
                          Icons.design_services),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                FramePanel(
                  asset: Img.frameSilver,
                  child: Row(
                    children: [
                      const Icon(Icons.lightbulb_outline, color: kOrange),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(r.advice,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                color: kPanelText, fontSize: 14)),
                      ),
                      // ช่องว่างขนาดเท่าไอคอน เพื่อให้ข้อความอยู่กึ่งกลางกรอบพอดี
                      const SizedBox(width: 10 + 24),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ImgButton(
                      asset: Img.buttonPlay,
                      label: 'ลองใหม่อีกครั้ง',
                      width: 170,
                      height: 56,
                      fontSize: 16,
                      onTap: () => Navigator.of(context)
                          .popUntil((r) => r.settings.name == 'build'),
                    ),
                    const SizedBox(width: 10),
                    ImgButton(
                      label: 'หน้าหลัก',
                      width: 150,
                      height: 56,
                      fontSize: 16,
                      onTap: () =>
                          Navigator.of(context).popUntil((r) => r.isFirst),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _bar(String label, int value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, color: kPanelText, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(label,
                        style:
                            const TextStyle(color: kPanelText, fontSize: 12)),
                    Text('$value/100',
                        style:
                            const TextStyle(color: kPanelText, fontSize: 12)),
                  ],
                ),
                const SizedBox(height: 3),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: value / 100,
                    minHeight: 7,
                    backgroundColor: Colors.black38,
                    color: kOrange,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
