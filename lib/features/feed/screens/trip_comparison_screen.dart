import 'package:flutter/material.dart';

import '../../../core/models/trip.dart';
import '../../../core/theme/app_theme.dart';
import '../../trips/screens/trip_detail_screen.dart';
import '../widgets/date_format.dart';
import '../widgets/id_verified_badge.dart';
import '../widgets/user_avatar.dart';

enum _Sort { cheapest, topRated, earliest, mostDeliveries }

extension on _Sort {
  String get label => switch (this) {
    _Sort.cheapest => 'Cheapest',
    _Sort.topRated => 'Top rated',
    _Sort.earliest => 'Leaves first',
    _Sort.mostDeliveries => 'Most experienced',
  };
}

/// Travelers on the same route, ranked. Enter your parcel's weight to see
/// what each one would really cost you.
class TripComparisonScreen extends StatefulWidget {
  const TripComparisonScreen({super.key, required this.trips});

  final List<Trip> trips;

  @override
  State<TripComparisonScreen> createState() => _TripComparisonScreenState();
}

class _TripComparisonScreenState extends State<TripComparisonScreen> {
  _Sort _sort = _Sort.cheapest;
  double _weightKg = 1;

  bool get _sameCurrency =>
      widget.trips.map((t) => t.currencyType).toSet().length == 1;

  List<Trip> get _sorted {
    final list = [...widget.trips];
    switch (_sort) {
      case _Sort.cheapest:
        list.sort((a, b) => a.ratePerKg.compareTo(b.ratePerKg));
      case _Sort.topRated:
        list.sort(
          (a, b) =>
              b.traveler.averageRating.compareTo(a.traveler.averageRating),
        );
      case _Sort.earliest:
        list.sort((a, b) => a.departureDateTime.compareTo(b.departureDateTime));
      case _Sort.mostDeliveries:
        list.sort(
          (a, b) => b.traveler.completedDeliveriesCount.compareTo(
            a.traveler.completedDeliveriesCount,
          ),
        );
    }
    return list;
  }

  /// Highlights worth calling out. Price is only compared when every trip
  /// uses the same currency.
  Set<String> _badgesFor(Trip trip) {
    final trips = widget.trips;
    if (trips.length < 2) return {};
    final badges = <String>{};
    if (_sameCurrency &&
        trip.ratePerKg == trips.map((t) => t.ratePerKg).reduce(_min)) {
      badges.add('Cheapest');
    }
    final bestRating = trips
        .map((t) => t.traveler.averageRating)
        .reduce((a, b) => a > b ? a : b);
    if (bestRating > 0 && trip.traveler.averageRating == bestRating) {
      badges.add('Top rated');
    }
    final first = trips
        .map((t) => t.departureDateTime)
        .reduce((a, b) => a.isBefore(b) ? a : b);
    if (trip.departureDateTime == first) badges.add('Leaves first');
    return badges;
  }

  static double _min(double a, double b) => a < b ? a : b;

  @override
  Widget build(BuildContext context) {
    final first = widget.trips.first;
    final sorted = _sorted;

    return Scaffold(
      appBar: AppBar(title: const Text('Compare travelers')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${first.fromCity} to ${first.toCity}',
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '${widget.trips.length} travelers on this route',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13.5),
            ),
            const SizedBox(height: 16),
            _WeightCard(
              weightKg: _weightKg,
              onChanged: (value) => setState(() => _weightKg = value),
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 38,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (final sort in _Sort.values)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(sort.label),
                        selected: _sort == sort,
                        onSelected: (_) => setState(() => _sort = sort),
                      ),
                    ),
                ],
              ),
            ),
            if (!_sameCurrency) ...[
              const SizedBox(height: 10),
              Text(
                'These travelers charge in different currencies, so prices are not ranked against each other.',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                  height: 1.3,
                ),
              ),
            ],
            const SizedBox(height: 14),
            for (final trip in sorted)
              _TripCard(
                trip: trip,
                weightKg: _weightKg,
                badges: _badgesFor(trip),
              ),
          ],
        ),
      ),
    );
  }
}

class _WeightCard extends StatelessWidget {
  const _WeightCard({required this.weightKg, required this.onChanged});

  final double weightKg;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadii.tile),
        boxShadow: AppShadows.card,
      ),
      child: Row(
        children: [
          const Icon(Icons.scale_rounded, color: AppColors.accent),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'My parcel weighs',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                ),
                Text(
                  'Prices below show the total for this weight.',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: weightKg > 0.5 ? () => onChanged(weightKg - 0.5) : null,
            icon: const Icon(Icons.remove_circle_outline_rounded),
          ),
          Text(
            '${weightKg.toStringAsFixed(weightKg % 1 == 0 ? 0 : 1)} kg',
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
          ),
          IconButton(
            onPressed: weightKg < 50 ? () => onChanged(weightKg + 0.5) : null,
            icon: const Icon(Icons.add_circle_outline_rounded),
          ),
        ],
      ),
    );
  }
}

class _TripCard extends StatelessWidget {
  const _TripCard({
    required this.trip,
    required this.weightKg,
    required this.badges,
  });

  final Trip trip;
  final double weightKg;
  final Set<String> badges;

  @override
  Widget build(BuildContext context) {
    final fits = weightKg <= trip.maxWeightKg;
    final total = weightKg * trip.ratePerKg;
    final traveler = trip.traveler;

    return Opacity(
      opacity: fits ? 1 : 0.6,
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadii.tile),
          boxShadow: AppShadows.card,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (badges.isNotEmpty) ...[
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [for (final badge in badges) _Pill(label: badge)],
              ),
              const SizedBox(height: 12),
            ],
            Row(
              children: [
                UserAvatar(user: traveler, size: 44),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              traveler.name,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15.5,
                              ),
                            ),
                          ),
                          if (traveler.isIdVerified) ...[
                            const SizedBox(width: 5),
                            const IdVerifiedBadge(size: 16),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        traveler.totalReviews == 0
                            ? 'New traveler · ${traveler.completedDeliveriesCount} delivered'
                            : '${traveler.averageRating.toStringAsFixed(1)} ★ (${traveler.totalReviews}) · ${traveler.completedDeliveriesCount} delivered',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${total.toStringAsFixed(total % 1 == 0 ? 0 : 2)} ${trip.currencyType}',
                      style: const TextStyle(
                        color: AppColors.accent,
                        fontWeight: FontWeight.w800,
                        fontSize: 19,
                      ),
                    ),
                    Text(
                      '${trip.ratePerKg.toStringAsFixed(0)} per kg',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _Fact(
                  icon: Icons.event_rounded,
                  text: formatShortDate(trip.departureDateTime),
                ),
                _Fact(icon: Icons.flight_rounded, text: trip.airlineName),
                _Fact(
                  icon: Icons.luggage_rounded,
                  text: '${trip.maxWeightKg.toStringAsFixed(0)} kg free',
                ),
                _Fact(
                  icon: Icons.handshake_outlined,
                  text: trip.deliveryMethod.label,
                ),
              ],
            ),
            if (!fits) ...[
              const SizedBox(height: 10),
              Text(
                'Only ${trip.maxWeightKg.toStringAsFixed(0)} kg free, less than your parcel.',
                style: const TextStyle(
                  color: AppColors.error,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => TripDetailScreen(trip: trip),
                  ),
                ),
                child: const Text('View & Request'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: AppColors.onPrimary,
          fontSize: 11.5,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.textSecondary),
          const SizedBox(width: 5),
          Text(
            text,
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
