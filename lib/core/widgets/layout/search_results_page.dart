import 'package:flutter/material.dart';
import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';
import '../navigation/app_search_bar.dart';
import 'app_shell.dart';

/// Recherche locale avec une liste construite à la demande.
class SearchResultsPage<T> extends StatelessWidget {
  const SearchResultsPage({
    super.key,
    required this.placeholder,
    required this.onChanged,
    required this.items,
    required this.itemBuilder,
    required this.emptyMessage,
  });
  final String placeholder;
  final ValueChanged<String> onChanged;
  final List<T> items;
  final Widget Function(BuildContext, T) itemBuilder;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) => AppPage(
    topBar: AppSearchBar(placeholder: placeholder, onChanged: onChanged),
    body: items.isEmpty
        ? Center(
            child: Padding(
              padding: const EdgeInsets.all(AppDimens.space24),
              child: Text(
                emptyMessage,
                style: context.text.subtitle,
                textAlign: TextAlign.center,
              ),
            ),
          )
        : ListView.builder(
            itemCount: items.length,
            itemBuilder: (context, index) => itemBuilder(context, items[index]),
          ),
  );
}
