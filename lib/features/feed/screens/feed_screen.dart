import 'package:flutter/material.dart';

import '../../../core/widgets/motion.dart';
import 'package:provider/provider.dart';

import '../../../core/api/feed_repository.dart';
import '../../../core/models/good.dart';
import '../../../core/models/trip.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/segmented_pill_toggle.dart';
import '../../auth/providers/auth_provider.dart';
import '../../goods/screens/good_detail_screen.dart';
import '../../trips/screens/trip_detail_screen.dart';
import '../widgets/city_search_bar.dart';
import '../widgets/good_card.dart';
import '../widgets/trip_card.dart';
import '../../../core/widgets/skeleton.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/api/route_alert_repository.dart';
import '../../../core/models/route_alert.dart';
import '../../../core/utils/require_login.dart';
import '../../../core/widgets/app_toast.dart';

enum FeedType { travelers, goods }

/// Simple search screen: From/To fields with results below.
class FeedScreen extends StatefulWidget {
  const FeedScreen({super.key, required this.type, this.showBack = true});

  final FeedType type;
  final bool showBack;

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  late int _selectedIndex = widget.type == FeedType.travelers ? 0 : 1;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 20, 12),
              child: Row(
                children: [
                  if (widget.showBack)
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        size: 18,
                      ),
                    )
                  else
                    const SizedBox(width: 8),
                  Expanded(
                    child: SegmentedPillToggle(
                      labels: const ['Travelers', 'Parcels'],
                      selectedIndex: _selectedIndex,
                      onChanged: (index) =>
                          setState(() => _selectedIndex = index),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: IndexedStack(
                index: _selectedIndex,
                children: const [
                  _FeedList(isTravelers: true),
                  _FeedList(isTravelers: false),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FeedList extends StatefulWidget {
  const _FeedList({required this.isTravelers});

  final bool isTravelers;

  @override
  State<_FeedList> createState() => _FeedListState();
}

class _FeedListState extends State<_FeedList>
    with AutomaticKeepAliveClientMixin {
  late final FeedRepository _repository;
  String _fromCity = '';
  String _toCity = '';

  final List<Trip> _trips = [];
  final List<Good> _goods = [];

  bool _hasSearched = false;
  int _barKey = 0;
  List<String> _recentRoutes = [];
  static const _recentKey = 'recent_routes';
  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _hasMore = false;
  String? _errorMessage;
  int _page = 1;
  final FeedFilters _filters = const FeedFilters();

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _repository = FeedRepository(context.read<AuthProvider>().client);
    // Show the latest listings straight away; the search bar only narrows them.
    _hasSearched = true;
    _loadRecentRoutes();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
  }

  Future<void> _loadRecentRoutes() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() => _recentRoutes = prefs.getStringList(_recentKey) ?? []);
    }
  }

  /// Remembers the last few searched routes (most recent first).
  Future<void> _rememberRoute() async {
    if (_fromCity.trim().isEmpty || _toCity.trim().isEmpty) return;
    final entry = '${_fromCity.trim()}|${_toCity.trim()}';
    final next = [
      entry,
      ..._recentRoutes.where((r) => r != entry),
    ].take(5).toList();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_recentKey, next);
    if (mounted) setState(() => _recentRoutes = next);
  }

  void _useRecent(String entry) {
    final parts = entry.split('|');
    setState(() {
      _fromCity = parts[0];
      _toCity = parts[1];
      _barKey++;
    });
    _search();
  }

  Future<void> _saveAlert() async {
    if (!requireLogin(context)) return;
    try {
      await RouteAlertRepository(context.read<AuthProvider>().client).create(
        watchType: widget.isTravelers
            ? RouteAlertWatchType.travelers
            : RouteAlertWatchType.goods,
        fromCity: _fromCity.trim(),
        toCity: _toCity.trim(),
      );
      if (!mounted) return;
      AppToast.show(
        context,
        SnackBar(
          content: Text(
            'Saved. We will tell you when ${widget.isTravelers ? 'a traveler posts a trip' : 'a parcel is posted'} on this route.',
          ),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      AppToast.show(
        context,
        SnackBar(
          content: Text(e.toString().replaceFirst('ApiException: ', '')),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Future<void> _search() async {
    _hasSearched = true;
    _rememberRoute();
    await _load();
  }

  Future<void> _load({bool reset = true}) async {
    setState(() {
      if (reset) {
        _isLoading = true;
        _page = 1;
      } else {
        _isLoadingMore = true;
      }
      _errorMessage = null;
    });

    try {
      if (widget.isTravelers) {
        final result = await _repository.fetchTrips(
          fromCity: _fromCity,
          toCity: _toCity,
          page: _page,
          filters: _filters,
        );
        if (!mounted) return;
        setState(() {
          if (reset) _trips.clear();
          _trips.addAll(result.items);
          _hasMore = result.hasMore;
        });
      } else {
        final result = await _repository.fetchGoods(
          fromCity: _fromCity,
          toCity: _toCity,
          page: _page,
          filters: _filters,
        );
        if (!mounted) return;
        setState(() {
          if (reset) _goods.clear();
          _goods.addAll(result.items);
          _hasMore = result.hasMore;
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(
        () =>
            _errorMessage = 'Could not load listings. Pull down to try again.',
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _isLoadingMore = false;
        });
      }
    }
  }

  Future<void> _loadMore() async {
    if (_isLoadingMore || !_hasMore) return;
    _page += 1;
    await _load(reset: false);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final itemCount = widget.isTravelers ? _trips.length : _goods.length;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
          child: CitySearchBar(
            key: ValueKey(_barKey),
            initialFromCity: _fromCity,
            initialToCity: _toCity,
            onFromChanged: (value) => _fromCity = value,
            onToChanged: (value) => _toCity = value,
            onSearch: _search,
          ),
        ),
        if (_recentRoutes.isNotEmpty && _fromCity.isEmpty && _toCity.isEmpty)
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: [
                for (final route in _recentRoutes)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ActionChip(
                      avatar: const Icon(Icons.history_rounded, size: 16),
                      label: Text(route.replaceAll('|', ' to ')),
                      onPressed: () => _useRecent(route),
                    ),
                  ),
              ],
            ),
          ),
        if (_fromCity.trim().isNotEmpty && _toCity.trim().isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: _saveAlert,
                icon: const Icon(Icons.notifications_active_outlined, size: 18),
                label: Text(
                  'Alert me about ${_fromCity.trim()} to ${_toCity.trim()}',
                ),
              ),
            ),
          ),
        Expanded(child: _buildBody(itemCount)),
      ],
    );
  }

  Widget _buildBody(int itemCount) {
    if (!_hasSearched) {
      return _MessageView(
        icon: Icons.search_rounded,
        message: 'Enter a from and to city above, then search.',
      );
    }

    if (_isLoading) {
      return const Padding(
        padding: EdgeInsets.fromLTRB(20, 4, 20, 0),
        child: SkeletonCards(count: 3, cardHeight: 190),
      );
    }

    if (_errorMessage != null && itemCount == 0) {
      return _MessageView(message: _errorMessage!, onRetry: _load);
    }

    if (itemCount == 0) {
      return _MessageView(
        message: widget.isTravelers
            ? 'No trips found for these cities yet.'
            : 'No items found for these cities yet.',
        onRetry: _load,
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      color: AppColors.accent,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        itemCount: itemCount + 1,
        itemBuilder: (context, index) {
          if (index == itemCount) {
            return _buildFooter();
          }

          if (widget.isTravelers) {
            final trip = _trips[index];

            return FadeSlideIn(
              index: index,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Pressable(
                  child: TripCard(
                    trip: trip,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => TripDetailScreen(trip: trip),
                      ),
                    ),
                  ),
                ),
              ),
            );
          }

          return FadeSlideIn(
            index: index,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Pressable(
                child: GoodCard(
                  good: _goods[index],
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => GoodDetailScreen(good: _goods[index]),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildFooter() {
    if (_isLoadingMore) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Center(
          child: CircularProgressIndicator(color: AppColors.accent),
        ),
      );
    }

    if (_hasMore) {
      return Center(
        child: TextButton(onPressed: _loadMore, child: const Text('Load more')),
      );
    }

    return const SizedBox(height: 8);
  }
}

class _MessageView extends StatelessWidget {
  const _MessageView({
    required this.message,
    this.onRetry,
    this.icon = Icons.travel_explore_rounded,
  });

  final String message;
  final Future<void> Function()? onRetry;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: AppColors.textSecondary, size: 48),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 16),
              TextButton(onPressed: onRetry, child: const Text('Retry')),
            ],
          ],
        ),
      ),
    );
  }
}
