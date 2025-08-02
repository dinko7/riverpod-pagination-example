import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_pagination_example/domain/repository.dart';
import 'package:riverpod_pagination_example/ui/repositories/repositories_view_model.dart';
import 'package:riverpod_pagination_example/ui/repositories/repository_filter_notifier.dart';
import 'package:riverpod_pagination_example/ui/repositories/repository_item.dart';
import 'package:riverpod_pagination_example/ui/widgets/search_bar.dart';
import 'package:riverpod_pagination_example/ui/widgets/search_filter_row.dart';
import 'package:riverpod_pagination_example/ui/widgets/paginated_list_sheet.dart';
import 'package:riverpod_pagination_example/ui/widgets/sliver_empty_search.dart';
import 'package:riverpod_pagination_example/ui/widgets/sliver_list_tile_shimmer.dart';
import 'package:riverpod_pagination_example/ui/widgets/sliver_loading_spinner.dart';
import 'package:riverpod_pagination_example/utils/network_error_utils.dart';
import 'package:riverpod_pagination_example/utils/pagination_controller.dart';
import 'package:riverpod_pagination_example/utils/snackbar.dart';

class RepositoriesScreen extends ConsumerStatefulWidget {
  const RepositoriesScreen({super.key});

  @override
  ConsumerState createState() => _RepositoriesScreenState();
}

class _RepositoriesScreenState extends ConsumerState<RepositoriesScreen> {
  RepositoriesViewModel get viewModel =>
      ref.read(repositoriesViewModelProvider.notifier);

  RepositoryFilterNotifier get filterController =>
      ref.read(repositoryFilterNotifierProvider.notifier);

  @override
  Widget build(BuildContext context) {
    ref.listen(repositoriesViewModelProvider, (_, state) {
      if (!state.isLoading && state.hasError) {
        context.showErrorSnackBar(state.dioException.errorMessage);
      }
    });
    final repositoriesState = ref.watch(repositoriesViewModelProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Riverpod Pagination Demo'),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () {
              PaginatedListSheet.show<Repository>(
                context: context,
                listProvider: repositoriesViewModelProvider,
                controller: viewModel as PaginationController<Repository, int>,
                itemBuilder: (r, i) => RepositoryItem(repository: r),
                header: StyledSearchBar(
                  onSearch: (q) {
                    filterController.updateQuery(q);
                    applyFilter();
                  },
                ),
                onRefresh: () async => viewModel.refresh(),
              );
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.only(left: 16, right: 16, top: 16),
        child: NotificationListener<ScrollNotification>(
          onNotification: (scrollInfo) {
            if (scrollInfo is ScrollEndNotification &&
                scrollInfo.metrics.axisDirection == AxisDirection.down &&
                scrollInfo.metrics.pixels >=
                    scrollInfo.metrics.maxScrollExtent &&
                viewModel.canLoadMore) {
              viewModel.loadNextPage();
            }
            return false;
          },
          child: RefreshIndicator(
            onRefresh: () async => viewModel.refresh(),
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.only(bottom: 16),
                  sliver: SearchFilterRow(
                    onSearch: onSearch,
                    filterProvider: repositoryFilterNotifierProvider,
                    onFilterChanged: (newFilter) {
                      filterController.update(newFilter);
                      applyFilter();
                    },
                  ),
                ),
                ..._buildRepositorySlivers(repositoriesState),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildRepositorySlivers(AsyncValue<List<Repository>> state) {
    final repos = state.valueOrNull ?? [];
    final initialLoading = state.isLoading && repos.isEmpty;
    final loadingMore = state.isLoading && repos.isNotEmpty;

    if (initialLoading) {
      return shimmerLoading();
    } else if (repos.isEmpty) {
      return [const SliverEmptySearch(text: "No repositories found")];
    } else {
      return [
        SliverList(
          delegate: SliverChildBuilderDelegate(
            (ctx, i) => RepositoryItem(repository: repos[i]),
            childCount: repos.length,
          ),
        ),
        if (loadingMore) const SliverLoadingSpinner(),
      ];
    }
  }

  List<Widget> shimmerLoading() =>
      List.generate(10, (_) => const SliverListTileShimmer());

  void applyFilter() {
    viewModel.applyFilter(ref.read(repositoryFilterNotifierProvider));
  }

  void onSearch(String query) {
    filterController.updateQuery(query);
    applyFilter();
  }
}
