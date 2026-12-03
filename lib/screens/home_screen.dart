import 'package:material_ui/material_ui.dart';

import '../data/game_state.dart';
import '../widgets/ui.dart';
import 'build_screen.dart';
import 'materials_screen.dart';
import 'my_house_screen.dart';
import 'shop_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  /// กด PLAY แล้วเข้าสู่หน้าสร้างบ้านทันที (ไม่ต้องเลือกโหมดหรือภารกิจ)
  void _play(BuildContext context) {
    game.startNew();
    Navigator.of(context).push(MaterialPageRoute(
      settings: const RouteSettings(name: 'build'),
      builder: (_) => const BuildScreen(),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ScreenBackground(
        asset: Img.bg,
        child: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 24),
              Image.asset(Img.logo, width: 300),
              const Spacer(),
              ImgButton(
                asset: Img.buttonPlay,
                label: 'PLAY',
                width: 260,
                height: 72,
                fontSize: 28,
                onTap: () => _play(context),
              ),
              const SizedBox(height: 12),
              ImgButton(
                label: 'Materials',
                onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const MaterialsScreen())),
              ),
              const SizedBox(height: 8),
              ImgButton(
                label: 'My House',
                onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const MyHouseScreen())),
              ),
              const SizedBox(height: 8),
              ImgButton(
                label: 'Shop',
                onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const ShopScreen())),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}
