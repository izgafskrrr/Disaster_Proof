import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';

const kOrange = Color(0xFFF5A623);
const kPanelText = Color(0xFFE8EEF4);

class Img {
  static const bg = 'assets/images/bg.jpg';
  static const bgBuild = 'assets/images/bg_build.jpg';
  static const logo = 'assets/images/logo.png';
  static const button = 'assets/images/button.png';
  static const buttonPlay = 'assets/images/button_play.png';
  static const frame = 'assets/images/frame.png';
  static const frameSilver = 'assets/images/frame_silver.png';
  static const materialsFrame = 'assets/images/materials_frame.png';
  static const iconDiamond = 'assets/images/icon_diamond.png';
  static const iconHouse = 'assets/images/icon_house.png';
  static const iconSilver = 'assets/images/icon_silver.png';
  static const coverHouse = 'assets/images/cover_house.png';
  static const rotateSvg = 'assets/icons/rotate-cw-svgrepo-com.svg';
}

/// ปุ่มที่ใช้รูปภาพเป็นพื้นหลัง
class ImgButton extends StatelessWidget {
  final String asset;
  final String label;
  final VoidCallback? onTap;
  final double width;
  final double height;
  final double fontSize;
  final Color textColor;

  const ImgButton({
    super.key,
    required this.label,
    required this.onTap,
    this.asset = Img.button,
    this.width = 240,
    this.height = 64,
    this.fontSize = 20,
    this.textColor = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: onTap == null ? 0.5 : 1,
      child: GestureDetector(
        onTap: onTap,
        child: SizedBox(
          width: width,
          height: height,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(child: Image.asset(asset, fit: BoxFit.fill)),
              Text(
                label,
                style: TextStyle(
                  color: textColor,
                  fontSize: fontSize,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1,
                  shadows: const [Shadow(blurRadius: 4, color: Colors.black54)],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// กรอบที่ใช้รูปภาพเป็นพื้นหลัง
class FramePanel extends StatelessWidget {
  final String asset;
  final Widget child;
  final EdgeInsets padding;
  final Color? borderColor;
  const FramePanel({
    super.key,
    required this.child,
    this.asset = Img.frame,
    this.padding = const EdgeInsets.all(12),
    this.borderColor,
  });

  /// รูปกรอบมีเงา/ขอบด้านล่างหนากว่าด้านบน (เงาของ frame_silver กินที่ ~12%)
  /// จึงเพิ่ม padding ด้านล่างชดเชย เพื่อให้เนื้อหาอยู่กึ่งกลางของ "ตัวกรอบจริง"
  double get _bottomComp => asset == Img.frameSilver ? 10 : 4;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding.copyWith(bottom: padding.bottom + _bottomComp),
      decoration: BoxDecoration(
        image: DecorationImage(image: AssetImage(asset), fit: BoxFit.fill),
        borderRadius: BorderRadius.circular(10),
        border: borderColor == null
            ? null
            : Border.all(color: borderColor!, width: 2.5),
      ),
      child: child,
    );
  }
}

class CoinChip extends StatelessWidget {
  final String icon;
  final String text;
  final Color? textColor;
  const CoinChip(
      {super.key, required this.icon, required this.text, this.textColor});

  @override
  Widget build(BuildContext context) {
    return FramePanel(
      asset: Img.frameSilver,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(icon, width: 24, height: 24),
          const SizedBox(width: 6),
          Text(text,
              style: TextStyle(
                  color: textColor ?? kPanelText,
                  fontWeight: FontWeight.w700,
                  fontSize: 16)),
        ],
      ),
    );
  }
}

class RoundIconButton extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final bool active;
  final bool highlight;
  const RoundIconButton({
    super.key,
    required this.child,
    required this.onTap,
    this.active = false,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    final bg = highlight
        ? kOrange
        : active
            ? const Color(0xFFB23A3A)
            : const Color(0xFF1E3347);
    return Opacity(
      opacity: onTap == null ? 0.4 : 1,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.white24, width: 1.5),
          ),
          child: Center(child: child),
        ),
      ),
    );
  }
}

/// ไอคอนหมุนมุมมอง (flip = หมุนทวนเข็มนาฬิกา)
Widget rotateIcon({bool flip = false}) => Transform.flip(
      flipX: flip,
      child: SvgPicture.asset(
        Img.rotateSvg,
        width: 26,
        height: 26,
        colorFilter: const ColorFilter.mode(Colors.white, BlendMode.srcIn),
      ),
    );

void showMsg(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(text),
      duration: const Duration(seconds: 2),
    ));
}

/// พื้นหลังรูปภาพเต็มจอ พร้อมชั้นมืดเพื่อให้อ่านตัวอักษรง่าย
class ScreenBackground extends StatelessWidget {
  final String asset;
  final Widget child;
  final double dim;
  const ScreenBackground({
    super.key,
    required this.child,
    this.asset = Img.bg,
    this.dim = 0.0,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(asset, fit: BoxFit.cover),
        if (dim > 0) ColoredBox(color: Colors.black.withValues(alpha: dim)),
        child,
      ],
    );
  }
}
