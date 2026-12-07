import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Awan sederhana (gabungan lingkaran + dasar membulat).
class _CloudPainter extends CustomPainter {
  final Color color;
  const _CloudPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = color;
    final w = size.width, h = size.height;
    canvas.drawRRect(
      RRect.fromLTRBR(w * 0.04, h * 0.52, w * 0.96, h * 0.95, Radius.circular(h * 0.22)),
      p,
    );
    canvas.drawCircle(Offset(w * 0.28, h * 0.58), h * 0.30, p);
    canvas.drawCircle(Offset(w * 0.52, h * 0.45), h * 0.38, p);
    canvas.drawCircle(Offset(w * 0.76, h * 0.60), h * 0.26, p);
  }

  @override
  bool shouldRepaint(covariant _CloudPainter old) => old.color != color;
}

class Cloud extends StatelessWidget {
  final double width;
  final double opacity;
  final Color color;
  const Cloud({super.key, required this.width, this.opacity = 0.9, this.color = Colors.white});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: SizedBox(
        width: width,
        height: width * 0.5,
        child: CustomPaint(
          painter: _CloudPainter(color.withAlpha((opacity * 255).round())),
        ),
      ),
    );
  }
}

/// Matahari senja lembut (untuk hiasan header).
class Sun extends StatelessWidget {
  final double size;
  const Sun({super.key, required this.size});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.sunsetGold, AppColors.sunset],
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.sunset.withAlpha(96),
              blurRadius: size * 0.55,
              spreadRadius: size * 0.1,
            ),
          ],
        ),
      ),
    );
  }
}

/// Logo matahari kuning (tanpa lingkaran di sekelilingnya) untuk halaman login.
class SunLogo extends StatelessWidget {
  final double size;
  const SunLogo({super.key, this.size = 92});

  @override
  Widget build(BuildContext context) {
    return Icon(
      Icons.wb_sunny_rounded,
      size: size,
      color: AppColors.sunYellow,
      shadows: const [Shadow(color: Color(0x40000000), blurRadius: 12, offset: Offset(0, 4))],
    );
  }
}

/// Latar layar penuh untuk login: gradasi campuran semua warna, tanpa ilustrasi.
class SkyBackground extends StatelessWidget {
  final Widget child;
  const SkyBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment(-0.2, -1),
          end: Alignment(0.2, 1),
          colors: AppColors.loginGradient,
          stops: AppColors.loginStops,
        ),
      ),
      child: SafeArea(child: child),
    );
  }
}

/// Header: dari awan gelap ke biru langit, dengan matahari dan awan, sudut bawah membulat.
class SkyHeader extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  const SkyHeader({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(20, 16, 20, 30),
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
      child: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: AppColors.headerGradient,
            stops: AppColors.headerStops,
          ),
        ),
        child: Stack(
          children: [
            const Positioned(right: -36, top: -36, child: Sun(size: 130)),
            const Positioned(
              left: -30,
              top: -30,
              child: Cloud(width: 230, opacity: 0.55, color: AppColors.cloudDark),
            ),
            const Positioned(right: 16, bottom: 6, child: Cloud(width: 130, opacity: 0.3)),
            SafeArea(bottom: false, child: Padding(padding: padding, child: child)),
          ],
        ),
      ),
    );
  }
}

/// Kartu putih dengan bayangan biru lembut.
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.radius = 24,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: cardDecoration(radius),
      child: child,
    );
  }
}

/// Tombol utama bergradasi oranye sunset yang lembut.
class SunsetButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool loading;
  const SunsetButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(16);
    return Opacity(
      opacity: onPressed == null ? 0.65 : 1,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          gradient: const LinearGradient(colors: [AppColors.sunsetTop, AppColors.sunsetDeep]),
          boxShadow: [
            BoxShadow(
              color: AppColors.sunsetDeep.withAlpha(80),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: radius,
            onTap: onPressed,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (loading)
                    const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
                    )
                  else if (icon != null)
                    Icon(icon, color: Colors.white, size: 20),
                  if (loading || icon != null) const SizedBox(width: 10),
                  Text(
                    label,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                      letterSpacing: 0.8,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tombol ikon bulat transparan di atas header.
class HeaderIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  const HeaderIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: Material(
        color: Colors.white.withAlpha(51),
        shape: const CircleBorder(),
        child: IconButton(
          tooltip: tooltip,
          onPressed: onPressed,
          icon: Icon(icon, color: Colors.white, size: 22),
        ),
      ),
    );
  }
}

/// Pil transparan putih di atas header (misal peran pengguna, lokasi).
class HeaderPill extends StatelessWidget {
  final IconData icon;
  final String text;
  final VoidCallback? onTap;
  const HeaderPill({super.key, required this.icon, required this.text, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withAlpha(56),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: Colors.white),
              const SizedBox(width: 6),
              Text(text,
                  style: const TextStyle(
                      color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w700)),
              if (onTap != null) ...[
                const SizedBox(width: 2),
                const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: Colors.white),
              ],
            ],
          ),
        ),
      ),
    );
  }
}