import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'widgets.dart';

/// Store content is loaded once per visit, independently of VPN status polling.
class AboutPage extends StatefulWidget {
  const AboutPage({super.key});
  @override
  State<AboutPage> createState() => _AboutPageState();
}

class _AboutPageState extends State<AboutPage> {
  static const _channel = MethodChannel('app/android');
  late Future<List<String>?> _store = _load();

  Future<List<String>?> _load() async {
    final values = await _channel.invokeListMethod<String>('storePage');
    if (values == null ||
        values.length != 9 ||
        values.any((v) => v.trim().isEmpty)) {
      return null;
    }
    return values;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final text = theme.textTheme;
    Widget heading(String title) => Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(4, 24, 4, 10),
      child: Text(
        title,
        style: text.titleMedium?.copyWith(fontWeight: FontWeight.bold),
      ),
    );
    Widget address(String city, String details) => ListTile(
      leading: Icon(Icons.location_on_outlined, color: colors.primary),
      title: Text(city),
      subtitle: SelectableText(
        details,
        style: text.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
    );
    return ListView(
      padding: pagePadding(context),
      children: [
        const SizedBox(height: 12),
        Row(
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: colors.primaryContainer,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Icon(
                  Icons.storefront_outlined,
                  color: colors.onPrimaryContainer,
                  size: 32,
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'موبایل تینا',
                    style: text.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    'کتالم  •  رامسر',
                    style: text.bodyMedium?.copyWith(color: colors.primary),
                  ),
                ],
              ),
            ),
          ],
        ),
        FutureBuilder<List<String>?>(
          future: _store,
          builder: (context, snapshot) {
            final info = snapshot.data;
            if (snapshot.connectionState != ConnectionState.done) {
              return const SizedBox.shrink();
            }
            if (info == null) {
              return OutlinedButton.icon(
                onPressed: () => setState(() {
                  _store = _load();
                }),
                icon: const Icon(Icons.refresh),
                label: const Text('دریافت دوبارهٔ راه‌های ارتباطی'),
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (info[8].trim().isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 18),
                    child: Text(
                      info[8],
                      style: text.bodyLarge?.copyWith(height: 1.75),
                    ),
                  ),
                heading('راه‌های ارتباطی'),
                Card(
                  margin: EdgeInsets.zero,
                  child: Column(
                    children: [
                      for (int i = 0; i < 4; i++) ...[
                        if (i > 0)
                          const Divider(height: 1, indent: 16, endIndent: 16),
                        ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 5,
                          ),
                          leading: Icon(
                            info[i].contains('instagram')
                                ? Icons.camera_alt_outlined
                                : Icons.link_rounded,
                            color: colors.primary,
                          ),
                          title: Text(
                            info[i + 4],
                            style: text.titleSmall,
                            textDirection:
                                RegExp(r'[ء-ی]').hasMatch(info[i + 4])
                                ? TextDirection.rtl
                                : TextDirection.ltr,
                            textAlign: TextAlign.right,
                          ),
                          trailing: const Icon(
                            Icons.open_in_new_rounded,
                            size: 19,
                          ),
                          onTap: () => openLink(context, info[i]),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            );
          },
        ),
        heading('نشانی فروشگاه‌ها'),
        Card(
          margin: EdgeInsets.zero,
          child: Column(
            children: [
              address('شعبهٔ اول · کتالم', 'جنب دبستان شهید بهشتی'),
              const Divider(height: 1, indent: 16, endIndent: 16),
              address('شعبهٔ دوم · رامسر', 'ابریشم‌محله، جنب بانک رفاه'),
            ],
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }
}
