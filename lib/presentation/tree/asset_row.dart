import 'dart:math' as math;

import 'package:asset_tree_copilot/domain/assets/asset_node.dart';
import 'package:asset_tree_copilot/presentation/tree/asset_visuals.dart';
import 'package:material_ui/material_ui.dart';

class AssetRow extends StatelessWidget {
  const AssetRow({
    required this.node,
    required this.depth,
    required this.criticalCount,
    required this.hasChildren,
    required this.isExpanded,
    required this.isSelected,
    required this.onTap,
    super.key,
  });

  /// Além deste nível o recuo para de crescer, para sobrar espaço ao nome.
  static const int _maxIndentLevels = 8;
  static const double _indent = 16;

  /// Altura fixa das linhas. Permite rolar direto até uma delas e acompanha o
  /// tamanho de fonte do aparelho.
  static double extentFor(TextScaler textScaler) =>
      math.max(48, textScaler.scale(24) + 16);

  final AssetNode node;
  final int depth;
  final int criticalCount;
  final bool hasChildren;
  final bool isExpanded;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Semantics(
      container: true,
      button: true,
      selected: isSelected,
      expanded: hasChildren ? isExpanded : null,
      label: _semanticsLabel,
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: isSelected ? colors.secondaryContainer : colors.surface,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.only(
              left: 8 + _indent * math.min(depth, _maxIndentLevels),
              right: 16,
            ),
            child: Row(
              spacing: 8,
              children: [
                SizedBox.square(
                  dimension: 24,
                  child: hasChildren
                      ? Icon(
                          isExpanded ? Icons.expand_more : Icons.chevron_right,
                        )
                      : null,
                ),
                Icon(iconFor(node), size: 20, color: colors.onSurfaceVariant),
                Expanded(
                  child: Text(
                    node.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: isSelected
                          ? colors.onSecondaryContainer
                          : colors.onSurface,
                    ),
                  ),
                ),
                if (criticalCount > 0) ...[
                  Icon(Icons.error_outline, size: 20, color: colors.error),
                  if (hasChildren)
                    Text(
                      '$criticalCount',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: colors.error,
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  String get _semanticsLabel => [
    node.name,
    kindLabel(node),
    'nível ${depth + 1}',
    if (node.isCritical)
      'crítico'
    else if (criticalCount > 0)
      criticalCount == 1
          ? '1 sensor crítico'
          : '$criticalCount sensores críticos',
  ].join(', ');
}
