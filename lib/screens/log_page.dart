import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../services/app_log.dart';
import '../theme/kawaii_theme.dart';
import '../widgets/common.dart';
import '../widgets/doodle.dart';

void openLog(BuildContext context) {
  Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => const LogPage()));
}

/// Ajustes › Ver registro: o que o app fez, para achar problemas.
class LogPage extends StatelessWidget {
  const LogPage({super.key, this.log});

  final AppLog? log;

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final log = this.log ?? appLog;
    return KawaiiBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: ListenableBuilder(
                listenable: log,
                builder: (context, _) {
                  final lines = log.lines.reversed.toList();
                  return ListView(
                    padding: EdgeInsets.fromLTRB(
                      14,
                      10,
                      14,
                      bottomGap(context),
                    ),
                    children: [
                      Row(
                        children: [
                          InkIconButton(
                            icon: Icons.arrow_back_rounded,
                            label: context.tr('Voltar'),
                            onPressed: () => Navigator.pop(context),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              context.tr('Registro'),
                              style: kStyle(22, weight: 900, color: p.ink),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        context.tr(
                          'O que o app fez agora há pouco (o mais novo em '
                          'cima). Toque em Copiar e cole na conversa para '
                          'mostrar um problema.',
                        ),
                        style: kStyle(13, weight: 700, color: p.muted),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          PillButton(
                            icon: Icons.copy_rounded,
                            label: context.tr('Copiar'),
                            onPressed: lines.isEmpty
                                ? null
                                : () {
                                    Clipboard.setData(
                                      ClipboardData(text: log.text),
                                    );
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(context.tr('Copiado!')),
                                      ),
                                    );
                                  },
                          ),
                          PillButton(
                            icon: Icons.delete_outline_rounded,
                            label: context.tr('Limpar'),
                            onPressed: lines.isEmpty ? null : log.clear,
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      if (lines.isEmpty)
                        Text(
                          context.tr(
                            'Nada ainda. Toque uma música e volte aqui.',
                          ),
                          style: kStyle(14, weight: 800, color: p.text),
                        )
                      else
                        SelectableText(
                          lines.join('\n'),
                          style: TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 11.5,
                            height: 1.45,
                            color: p.text,
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
