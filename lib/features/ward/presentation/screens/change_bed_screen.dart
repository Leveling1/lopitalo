import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/data/section_header.dart';
import 'package:lopitalo/core/widgets/forms/app_chip.dart';
import 'package:lopitalo/core/widgets/layout/app_shell.dart';
import 'package:lopitalo/core/widgets/layout/card_grid.dart';
import 'package:lopitalo/core/widgets/layout/centered_content.dart';
import 'package:lopitalo/core/widgets/layout/form_footer.dart';
import 'package:lopitalo/core/widgets/navigation/app_top_bar.dart';
import 'package:lopitalo/features/ward/presentation/widgets/bed_card.dart';
import 'package:lopitalo/features/ward/presentation/widgets/ward_builder.dart';

/// Changer de lit : seuls les lits libres sont proposés ; le bouton reprend
/// le lit choisi.
class ChangeBedScreen extends StatefulWidget {
  const ChangeBedScreen({super.key});

  @override
  State<ChangeBedScreen> createState() => _ChangeBedScreenState();
}

class _ChangeBedScreenState extends State<ChangeBedScreen> {
  String? _bed;
  int _reason = 0;

  @override
  Widget build(BuildContext context) {
    return WardBuilder(
      builder: (context, data) {
        final bed = _bed ?? data.transferTo;
        return AppPage(
          topBar: AppTopBar(
            title: 'Changer de lit',
            subtitle:
                '${data.transferPatient} · actuellement ${data.transferFrom}',
            leading: TopBarLeading.back,
          ),
          footer: FormFooter(
            children: [
              AppButton(
                label: 'Transférer en $bed',
                onPressed: () => context.pop(),
              ),
            ],
          ),
          body: CenteredContent(
            child: ListView(
              children: [
                SectionHeader(title: 'Lits libres', meta: data.service),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDimens.space16,
                  ),
                  child: CardGrid(
                    columns: 2,
                    children: [
                      for (final b in data.transferBeds)
                        BedCard(
                          bed: b,
                          compact: true,
                          subtitle: b.room,
                          selected: b.bed == bed,
                          onTap: () => setState(() => _bed = b.bed),
                        ),
                    ],
                  ),
                ),
                const SectionHeader(title: 'Motif'),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppDimens.space16,
                    AppDimens.space0,
                    AppDimens.space16,
                    AppDimens.space16,
                  ),
                  child: ChipWrap(
                    children: [
                      for (var i = 0; i < data.transferReasons.length; i++)
                        AppChip(
                          label: data.transferReasons[i],
                          selected: i == _reason,
                          onTap: () => setState(() => _reason = i),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
