import 'package:flutter/widgets.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/data/section_header.dart';
import 'package:lopitalo/core/widgets/surfaces/app_card.dart';

/// Informations d'admission conservées avec le dossier, même après transfert.
class AdmissionDetails extends StatelessWidget {
  const AdmissionDetails({
    super.key,
    required this.details,
    this.title = 'Informations d’admission',
  });
  final String title;
  final List<(String, String)> details;

  @override
  Widget build(BuildContext context) => details.isEmpty
      ? const SizedBox.shrink()
      : Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionHeader(title: title),
            Padding(
              padding: const EdgeInsets.all(AppDimens.space16),
              child: AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (label, value) in details)
                      Padding(
                        padding: const EdgeInsets.only(
                          bottom: AppDimens.space8,
                        ),
                        child: Text.rich(
                          TextSpan(
                            text: '$label : ',
                            style: context.text.fieldLabel,
                            children: [
                              TextSpan(
                                text: value,
                                style: context.text.bodyInk,
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        );
}
