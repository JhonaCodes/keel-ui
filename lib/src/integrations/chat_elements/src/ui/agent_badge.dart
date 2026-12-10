import 'package:flutter/material.dart';

import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/core/ui/keel_mark.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/thread_agent_badge.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/ui/chat_elements_presentation.dart';
import 'package:keel_ui/src/shared/num_extension.dart';

/// La identidad de un agente en el hilo: un cuadrito en su color con su
/// sigla. El nombre va al lado en tinta normal; el color identifica, no
/// tiñe el texto. Keel AI lleva la marca de Keel.
class AgentBadge extends StatelessWidget {
  const AgentBadge({super.key, required this.badge, this.size = 20});

  final ThreadAgentBadge badge;
  final double size;

  @override
  Widget build(BuildContext context) {
    if (badge.isKeelAi) return KeelMark(size: size);
    return Container(
      width: size,
      height: size,
      alignment: .center,
      decoration: ShapeDecoration(
        color: badge.color,
        shape: (size / 4).smoothBorder(),
      ),
      child: Text(
        badge.initials,
        style: TextStyle(
          fontSize: size * 0.52,
          height: 1,
          fontWeight: .w700,
          color: AppColors.void_,
        ),
      ),
    );
  }
}
