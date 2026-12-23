import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/api/feed_repository.dart';
import '../../ads/banner_ad_slot.dart';
import '../../../core/models/trip.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/skeleton.dart';
import '../../auth/providers/auth_provider.dart';
import '../../trips/screens/trip_detail_screen.dart';
import '../widgets/trip_card.dart';
import '../../../core/widgets/empty_state.dart';

/// Browse all travelers with no search gate.
class AllTravelersScreen extends StatefulWidget {
  const AllTravelersScreen({super.key});

  @override
  State<AllTravelersScreen> createState() => _AllTravelersScreenState();
}

class _AllTravelersScreenState extends State<AllTravelersScreen> {
  late final FeedRepository _repository;
  final List<Trip> _trips = [];
  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _hasMore = false;
  String? _errorMessage;
  int _page = 1;

  @override
  void initState() {
    super.initState();
    _repository = FeedRepository(context.read<AuthProvider>().client);
    _load();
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
      final result = await _repository.fetchTrips(page: _page);
      if (!mounted) return;
      setState(() {
        if (reset) _trips.clear();
        _trips.addAll(result.items);
        _hasMore = result.hasMore;
      });
    } catch (_) {
      if (!mounted) return;
      setState(
        () =>
            _errorMessage = 'Could not load travelers. Pull down to try again.',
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
    return Scaffold(
      appBar: AppBar(title: const Text('Featured Travelers')),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Padding(
        padding: EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: SkeletonCards(count: 4, cardHeight: 200),
      );
    }

    if (_errorMessage != null && _trips.isEmpty) {
      return ErrorState(message: _errorMessage!, onRetry: _load);
    }

    if (_trips.isEmpty) {
      return EmptyState(
        icon: Icons.flight_takeoff_rounded,
        title: 'No travelers yet',
        message: 'No one has posted a trip yet. Check back soon.',
        onRefresh: _load,
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      color: AppColors.primary,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        // Row 0 is the ad; the list can be long, so it goes on top.
        itemCount: _trips.length + 2,
        itemBuilder: (context, rawIndex) {
          if (rawIndex == 0) return const BannerAdSlot();
          if (rawIndex == _trips.length + 1) return _buildFooter();
          final index = rawIndex - 1;

          final trip = _trips[index];
          return Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: TripCard(
              trip: trip,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => TripDetailScreen(trip: trip)),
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
