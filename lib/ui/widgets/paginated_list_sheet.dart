import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_pagination_example/utils/pagination_controller.dart';
import 'package:visibility_detector/visibility_detector.dart';
import 'package:wolt_modal_sheet/wolt_modal_sheet.dart';

class PaginatedListSheet {
  static Future<void> show<T>({
    required BuildContext context,
    required ProviderBase<AsyncValue<List<T>>> listProvider,
    required PaginationController<T, int> controller,
    required Widget Function(T item, int index) itemBuilder,
    Color? headerBackgroundColor,
    Widget? header,
    Future<void> Function()? onRefresh,
    int preloadIndex = 5,
    int pageSize = 10,
  }) {
    return WoltModalSheet.show(
      context: context,
      modalTypeBuilder: (_) =>
          const WoltBottomSheetType().copyWith(forceMaxHeight: true),
      pageListBuilder: (_) => [
        SliverWoltModalSheetPage(
          hasTopBarLayer: false,
          navBarHeight: 0,
          useSafeArea: true,
          resizeToAvoidBottomInset: true,
          forceMaxHeight: true,
          mainContentSliversBuilder: (modalCtx) => [
            if (header != null)
              SliverPersistentHeader(
                floating: true,
                pinned: false,
                delegate: _CustomHeaderDelegate(header: header),
              ),
            SliverToBoxAdapter(
              child: Consumer(builder: (c, ref, _) {
                final asyncValue = ref.watch(listProvider);
                final items = asyncValue.valueOrNull ?? [];
                final isInitialLoading = asyncValue.isLoading && items.isEmpty;
                final isLoadingMore = asyncValue.isLoading && items.isNotEmpty;
                final triggerIndex = (() {
                  if (items.isEmpty) return -1;
                  final np = ((items.length / pageSize).floor() - 1)
                              .clamp(0, double.infinity)
                              .toInt() *
                          pageSize +
                      preloadIndex;
                  return np < items.length ? np : -1;
                })();

                if (asyncValue.hasError) {
                  return const Center(child: Text('Error'));
                }
                if (isInitialLoading) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (items.isEmpty) {
                  return const Center(child: Text('No results'));
                }

                return Column(
                  children: [
                    ...List.generate(items.length, (i) {
                      final child = itemBuilder(items[i], i);
                      if (i == triggerIndex) {
                        return VisibilityDetector(
                          key: Key('trigger_$i'),
                          onVisibilityChanged: (info) {
                            if (info.visibleFraction > 0 &&
                                !asyncValue.isLoading) {
                              controller.loadNextPage();
                            }
                          },
                          child: child,
                        );
                      }
                      return child;
                    }),
                    if (isLoadingMore)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: CircularProgressIndicator(),
                      ),
                    const SizedBox(height: 48),
                  ],
                );
              }),
            ),
          ],
        ),
      ],
    );
  }
}

class _CustomHeaderDelegate extends SliverPersistentHeaderDelegate {
  final Widget header;
  final Color? headerBackgroundColor;
  _CustomHeaderDelegate({required this.header, this.headerBackgroundColor});

  @override
  double get minExtent =>
      118; // 48 (StyledSearchBar height) + 50 (top padding) + 20 (bottom padding for safety)
  @override
  double get maxExtent => 128;

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: headerBackgroundColor ?? Theme.of(context).colorScheme.surface,
      child: Padding(
        padding: const EdgeInsets.only(top: 50, bottom: 20),
        child: header,
      ),
    );
  }

  @override
  bool shouldRebuild(covariant SliverPersistentHeaderDelegate oldDelegate) =>
      false;
}
