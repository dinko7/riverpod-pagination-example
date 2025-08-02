import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_pagination_example/utils/pagination_controller.dart';
import 'dart:math';

import 'package:visibility_detector/visibility_detector.dart';

class PaginatedList<T> extends StatelessWidget {
  final AsyncValue<List<T>> asyncValue;
  final PaginationController controller;
  final Widget Function(T item, int index) itemBuilder;
  final Widget? header;
  final Widget? initialLoadingWidget;
  final Widget? noDataWidget;
  final Widget? loadingWidget;
  final int preloadIndex;
  final int pageSize;
  final Future<void> Function()? onRefresh;
  final ScrollController? scrollController;

  const PaginatedList({
    super.key,
    required this.asyncValue,
    required this.controller,
    required this.itemBuilder,
    this.header,
    this.initialLoadingWidget,
    this.noDataWidget,
    this.loadingWidget,
    this.preloadIndex = 5,
    this.pageSize = 10,
    this.onRefresh,
    this.scrollController,
  });

  @override
  Widget build(BuildContext context) {
    final content = CustomScrollView(
      controller: scrollController,
      slivers: _buildSlivers(),
    );

    return onRefresh != null
        ? RefreshIndicator(onRefresh: onRefresh!, child: content)
        : content;
  }

  List<Widget> _buildSlivers() {
    final items = asyncValue.valueOrNull ?? [];
    final isInitialLoading = asyncValue.isLoading && items.isEmpty;
    final isLoadingMore = asyncValue.isLoading && items.isNotEmpty;

    if (asyncValue.hasError) {
      return [SliverToBoxAdapter(child: Text('Error: ${asyncValue.error}'))];
    }

    if (isInitialLoading) {
      return [
        SliverToBoxAdapter(
            child: initialLoadingWidget ??
                // TODO: TEMPORARY SizedBox.shrink
                const /* PaginatedItemShimmer() */ SizedBox.shrink())
      ];
    }

    if (items.isEmpty) {
      return [
        SliverToBoxAdapter(
            child: noDataWidget ??
                // TODO: TEMPORARY SizedBox.shrink
                const /* NoSearchResultsFound() */ SizedBox.shrink())
      ];
    }

    return [
      if (header != null) SliverToBoxAdapter(child: header!),
      SliverList.builder(
        itemCount: items.length,
        itemBuilder: (context, index) {
          final preloadIndex = _calculatePreloadIndex(items.length);

          if (index == preloadIndex) {
            return VisibilityDetector(
              key: Key('pagination_trigger_$index'),
              onVisibilityChanged: (info) {
                if (info.visibleFraction > 0.0 &&

                    ///
                    /// TODO: Temporarily excluded condition
                    ///
                    /* controller.canLoadMore && */
                    ///
                    !asyncValue.isLoading) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    controller.loadNextPage();
                  });
                }
              },
              child: itemBuilder(items[index], index),
            );
          }

          return itemBuilder(items[index], index);
        },
      ),
      if (isLoadingMore)
        SliverToBoxAdapter(
            child: loadingWidget ??
                const Center(child: CircularProgressIndicator())),
    ];
  }

  /// Calculates the preload index based on the current list size, page size, and preload items.
  /// The preload index is the position where the next page should be triggered to load.
  int _calculatePreloadIndex(int listSize) {
    if (listSize == 0) return -1;

    // Calculate the next preload position based on page size and preload index
    // For pageSize=10, preloadIndex=5: triggers at 5, 15, 25, 35, etc.
    final nextPreloadPosition =
        (max((listSize / pageSize).floor() - 1, 0) * pageSize) + preloadIndex;

    // Only trigger if we haven't reached the end of the list
    if (nextPreloadPosition >= listSize) {
      return -1; // Don't trigger preload
    }

    return nextPreloadPosition;
  }
}
