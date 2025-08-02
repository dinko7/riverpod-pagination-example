import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_pagination_example/domain/repository_filter.dart';
import 'package:riverpod_pagination_example/ui/repositories/repository_filter_bottom_sheet.dart';
import 'package:riverpod_pagination_example/ui/widgets/filter_button.dart';
import 'package:riverpod_pagination_example/ui/widgets/search_bar.dart';
import 'package:wolt_modal_sheet/wolt_modal_sheet.dart';

class SearchFilterRow extends ConsumerWidget {
  final Function(String) onSearch;
  final AlwaysAliveProviderBase<RepositoryFilter> filterProvider;
  final Function(RepositoryFilter) onFilterChanged;

  const SearchFilterRow({
    super.key,
    required this.onSearch,
    required this.filterProvider,
    required this.onFilterChanged,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SliverToBoxAdapter(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
              child: StyledSearchBar(
                  onSearch: onSearch,
                  debounceDuration: const Duration(milliseconds: 500))),
          const SizedBox(width: 8),
          FilterButton(
            onTap: () {
              showModalBottomSheet(
                context: context,
                builder: (BuildContext context) {
                  return RepositoryFilterBottomSheet(
                    filterProvider: filterProvider,
                    onFilterChanged: onFilterChanged,
                  );
                },
              );
            },
          ),
          const SizedBox(width: 8),
          SearchSheetButton(
            onTap: () {
              _buildModalSheet(context);
            },
          ),
        ],
      ),
    );
  }

  void _buildModalSheet(BuildContext context) {
    WoltModalSheet.show(
      context: context,
      pageListBuilder: (modalSheetContext) {
        return [
          SliverWoltModalSheetPage(
            topBarTitle: const Text('Search Sheet'),
            isTopBarLayerAlwaysVisible: true,
            trailingNavBarWidget: IconButton(
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.of(modalSheetContext).pop(),
            ),
            mainContentSliversBuilder: (context) => [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: TextField(
                    decoration: InputDecoration(
                      hintText: 'Search...',
                      prefixIcon: const Icon(Icons.search),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
              ),
              SliverList(
                delegate: SliverChildBuilderDelegate(
                  (_, index) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Center(
                      child: Icon(
                        Icons.ac_unit,
                        size: 64,
                        color:
                            Colors.primaries[index % Colors.primaries.length],
                      ),
                    ),
                  ),
                  childCount: 48,
                ),
              ),
              const SliverToBoxAdapter(
                child: SizedBox(height: 100),
              )
            ],
          ),
        ];
      },
    );
  }
}

class SearchSheetButton extends StatelessWidget {
  final Function onTap;

  const SearchSheetButton({
    Key? key,
    required this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
        onTap: () => onTap(),
        child: Container(
          width: 48,
          height: 48,
          padding: const EdgeInsets.all(12),
          decoration: ShapeDecoration(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
              side: BorderSide(
                  color: Theme.of(context).colorScheme.onBackground, width: 1),
            ),
          ),
          child: Icon(
            Icons.document_scanner,
            color: Theme.of(context).colorScheme.onBackground,
            size: 24,
          ),
        ));
  }
}
