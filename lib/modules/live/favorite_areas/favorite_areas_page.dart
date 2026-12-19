import 'package:dpad/dpad.dart';
import 'package:pure_live/app/router/router.dart';
import 'package:pure_live/exports/common_export.dart';
import 'package:pure_live/exports/package_export.dart';
import 'package:pure_live/services/theme_settings/theme_settings_controller.dart';
import 'package:pure_live/modules/live/favorite_areas/favorite_areas_provider.dart';

class FavoriteAreasPage extends ConsumerStatefulWidget {
  const FavoriteAreasPage({super.key});

  @override
  ConsumerState<FavoriteAreasPage> createState() => _FavoriteAreasPageState();
}

class _FavoriteAreasPageState extends ConsumerState<FavoriteAreasPage> {
  late final PagingParam<LiveArea> _pagingParam = PagingParam<LiveArea>(
    mode: PagingMode.localReactive,
    pageSize: 12,
    keepAlive: false,
    fetchAll: () async {
      return ref.read(favoriteAreasProvider).areas;
    },
    localRefresh: () async {},
  );

  @override
  Widget build(BuildContext context) {
    final areasState = ref.watch(favoriteAreasProvider);
    final currentParam = _pagingParam;

    final availableSitesList = Sites().availableSites(containsAll: true);
    final List<TvTabItemData> siteTabs = availableSitesList.map(TvTabItemData.site).toList();

    return TvScaffold(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TvTabBar(
                  tabs: siteTabs,
                  currentIndex: areasState.tabSiteIndex,
                  onTabChange: (index) {
                    ref.read(favoriteAreasProvider.notifier).changeSiteTab(index);
                  },
                  // OK twice on a tab refetches it.
                  onTabRefresh: (index) => ref.read(pagingCoreProvider(currentParam).notifier).refresh(),
                ),
                SizedBox(height: 16.ts(context)),
                Expanded(
                  child: TvTabView(
                    // Stable identity: the area count used to be part of the
                    // key, so following or unfollowing one category rebuilt
                    // the view and reset focus and scroll position.
                    memoryKey: "fav_areas_tv_view_${areasState.tabSiteIndex}",
                    // Left at the first column hands the remote to the home sidebar.
                    // Stopping here left the rail reachable only through the tab bar above,
                    // so a viewer browsing a grid had to go up first.
                    verticalEdge: DpadEdgeBehavior.leave,
                    horizontalEdge: DpadEdgeBehavior.leave,
                    child: BasePagedTvView<LiveArea>(
                      key: ValueKey('fav_areas_grid_${areasState.tabSiteIndex}'),
                      param: currentParam,
                      getNotifier: () => ref.read(pagingCoreProvider(currentParam).notifier),
                      emptyScene: EmptyScene.favoriteAreas,
                      gridDelegate: ThemeSettingsController.cardGridDelegate(
                        context,
                        ref,
                        gridColums: 6,
                        gridAspectRatio: 1.5,
                      ),
                      itemBuilder: (context, area, index) => TvAreaCard(
                        area: area,
                        // A followed category is a shortcut into the same room
                        // list the areas tab opens: pressing OK used to do
                        // nothing here, so the page was a dead end. The
                        // category carries its own platform, which is what the
                        // "all" tab needs (the grid then spans platforms).
                        onTap: () {
                          context.pushPage(
                            AppRoutes.kAreaRooms,
                            extra: AreaRoomsArgs(site: Sites.of(area.platform), subCategory: area),
                          );
                        },
                        onLongPress: () {
                          FavOperateUtil.toggleAreaFollowDialog(context, area);
                        },
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
