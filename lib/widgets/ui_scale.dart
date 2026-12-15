import 'package:material_ui/material_ui.dart';

/// Deixa a interface toda (botões, ícones e letras) menor ou maior junto:
/// o app é montado numa tela "de mentira" de outro tamanho e esticado para
/// caber na de verdade. Os toques continuam caindo no lugar certo.
class UiScale extends StatelessWidget {
  const UiScale({super.key, required this.scale, required this.child});

  final double scale;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (scale == 1) return child;
    final mq = MediaQuery.of(context);
    final size = mq.size / scale;
    return FittedBox(
      fit: BoxFit.fill,
      alignment: Alignment.topLeft,
      child: SizedBox(
        width: size.width,
        height: size.height,
        child: MediaQuery(
          data: mq.copyWith(
            size: size,
            devicePixelRatio: mq.devicePixelRatio * scale,
            padding: mq.padding / scale,
            viewPadding: mq.viewPadding / scale,
            viewInsets: mq.viewInsets / scale,
            systemGestureInsets: mq.systemGestureInsets / scale,
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Trocou a fonte: redesenha todas as telas (sem perder onde a pessoa está).
class FontRefresh extends StatefulWidget {
  const FontRefresh({super.key, required this.fontId, required this.child});

  final String fontId;
  final Widget child;

  @override
  State<FontRefresh> createState() => _FontRefreshState();
}

class _FontRefreshState extends State<FontRefresh> {
  @override
  void didUpdateWidget(FontRefresh old) {
    super.didUpdateWidget(old);
    if (old.fontId == widget.fontId) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      void rebuild(Element e) {
        e.markNeedsBuild();
        e.visitChildren(rebuild);
      }

      (context as Element).visitChildren(rebuild);
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
