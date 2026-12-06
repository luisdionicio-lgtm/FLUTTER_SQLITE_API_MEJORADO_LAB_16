import 'package:flutter/material.dart';

import '../core/constants/app_colors.dart';

/// Vista web ejecutable dentro de un marco visual; no es un emulador Android.
class WebPreview extends StatelessWidget {
  const WebPreview({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      if (box.maxWidth < 760) return child;
      final height = (box.maxHeight - 64).clamp(480.0, 920.0);
      return ColoredBox(
        color: const Color(0xFF06101E),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: Padding(
                padding: const EdgeInsets.all(40),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.blur_on_rounded,
                            color: AppColors.blue,
                            size: 30,
                          ),
                          SizedBox(width: 10),
                          Text(
                            'TASKFLOW / LAB 16',
                            style: TextStyle(
                              color: AppColors.blue,
                              fontSize: 13,
                              letterSpacing: 2,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 26),
                      const Text(
                        'Una app.\nMetas conectadas.',
                        style: TextStyle(
                          fontSize: 48,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -2,
                          height: 1.05,
                          color: Colors.white,
                          decoration: TextDecoration.none,
                        ),
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'Flutter para Android y web.\nCRUD real con API REST y tareas locales disponibles sin conexión.',
                        style: TextStyle(
                          fontSize: 16,
                          height: 1.6,
                          color: AppColors.muted,
                          decoration: TextDecoration.none,
                        ),
                      ),
                      const SizedBox(height: 30),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(24),
                        child: Image.asset(
                          'assets/branding/lab16_hero.png',
                          height: 180,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) =>
                              const SizedBox(height: 180),
                        ),
                      ),
                      const SizedBox(height: 22),
                      const Text(
                        'VISTA WEB INTERACTIVA\nEl marco representa un celular. La app se ejecuta en el navegador; la validación Android se realiza en el Motorola real.',
                        style: TextStyle(
                          fontSize: 11,
                          height: 1.7,
                          color: AppColors.muted,
                          decoration: TextDecoration.none,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Container(
              width: 420,
              height: height,
              margin: const EdgeInsets.only(right: 36),
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: const Color(0xFF152236),
                borderRadius: BorderRadius.circular(38),
                border: Border.all(color: const Color(0xFF52667E), width: 2),
                boxShadow: const [
                  BoxShadow(color: Color(0x330099FF), blurRadius: 60),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(28),
                child: MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    size: Size(398, height - 22),
                    padding: EdgeInsets.zero,
                  ),
                  child: child,
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}
