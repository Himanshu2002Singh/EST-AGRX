import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';

/// Supply Chain, Transportation & Supplementary Services (Pages 17–19).
class SupplyChainScreen extends StatelessWidget {
  const SupplyChainScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: AppColors.scaffoldBackground,
        appBar: AppBar(
          title: const Text('Supply Chain & Services'),
          bottom: const TabBar(
            indicatorColor: Colors.white,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            tabs: [
              Tab(text: 'Transport'),
              Tab(text: 'Storage'),
              Tab(text: 'Services'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _TransportTab(),
            _StorageTab(),
            _SupplementaryServicesTab(),
          ],
        ),
      ),
    );
  }
}

class _TransportTab extends StatelessWidget {
  const _TransportTab();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _SectionCard(
          icon: Icons.route_rounded,
          title: 'Fleet Tracking',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 110,
                decoration: BoxDecoration(
                  color: AppColors.subtleGreenTint,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.borderLight),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _RouteNode(label: 'Pickup', icon: Icons.location_on_rounded, color: AppColors.financeBrightBlue),
                    Icon(Icons.trending_flat_rounded, size: 32, color: AppColors.primaryGreen),
                    _RouteNode(label: 'In Transit', icon: Icons.local_shipping_rounded, color: AppColors.primaryGreen),
                    Icon(Icons.trending_flat_rounded, size: 32, color: AppColors.primaryGreen),
                    _RouteNode(label: 'Destination', icon: Icons.flag_rounded, color: AppColors.success),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'GPS & Route Optimization Active',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        const _SectionCard(
          icon: Icons.schedule_rounded,
          title: 'Vehicle Schedule',
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _MetricBlock(label: 'Next Pickup', value: '11:30 AM'),
              _MetricBlock(label: 'Fuel Efficiency', value: '8.4 km/L ✓', valueColor: AppColors.success),
            ],
          ),
        ),
        const SizedBox(height: 12),
        const _SectionCard(
          icon: Icons.local_shipping_rounded,
          title: 'Live Delivery Status',
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Arriving in: 15 mins',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
              ),
              Chip(
                label: Text('On-Time ✓', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                backgroundColor: AppColors.success,
                side: BorderSide.none,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StorageTab extends StatelessWidget {
  const _StorageTab();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: const [
        _SectionCard(
          icon: Icons.shopping_bag_rounded,
          title: 'Procurement & Orders',
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _MetricBlock(label: 'New Orders', value: '12'),
              _MetricBlock(label: 'Pending Shipments', value: '8'),
            ],
          ),
        ),
        SizedBox(height: 12),
        _SectionCard(
          icon: Icons.sync_alt_rounded,
          title: 'Inventory Flow',
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Farm / Packhouse',
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 4),
                    child: Icon(Icons.arrow_forward_rounded, size: 18, color: AppColors.primaryGreen),
                  ),
                  Expanded(
                    child: Text(
                      'In Transit',
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.primaryGreen),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 4),
                    child: Icon(Icons.arrow_forward_rounded, size: 18, color: AppColors.primaryGreen),
                  ),
                  Expanded(
                    child: Text(
                      'Retail / Export',
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 10),
              LinearProgressIndicator(
                value: 320 / 500,
                color: AppColors.primaryGreen,
                backgroundColor: AppColors.accentMint,
              ),
              SizedBox(height: 6),
              Text('320 / 500 Units Dispatched', style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
            ],
          ),
        ),
        SizedBox(height: 12),
        _SectionCard(
          icon: Icons.warehouse_rounded,
          title: 'Warehouse Monitoring',
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _MetricBlock(label: 'Capacity', value: '85%'),
                  _MetricBlock(label: 'Temperature', value: '21°C'),
                  _MetricBlock(label: 'Low Stock Alerts', value: '5', valueColor: AppColors.warning),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SupplementaryServicesTab extends StatelessWidget {
  const _SupplementaryServicesTab();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: const [
        _SectionCard(
          icon: Icons.hive_rounded,
          title: 'Bee-Keeping',
          child: Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              _ServicePill(label: 'Hive Monitoring'),
              _ServicePill(label: 'Honey Yield'),
              _ServicePill(label: 'Disease Alerts'),
            ],
          ),
        ),
        SizedBox(height: 12),
        _SectionCard(
          icon: Icons.layers_rounded,
          title: 'Mulch & Soil Health',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 12,
                runSpacing: 8,
                children: [
                  _ServicePill(label: 'Usage Records'),
                  _ServicePill(label: 'Soil Quality'),
                ],
              ),
              SizedBox(height: 10),
              LinearProgressIndicator(
                value: 0.78,
                color: AppColors.primaryGreen,
                backgroundColor: AppColors.accentMint,
              ),
              SizedBox(height: 6),
              Text('Organic Mulch Coverage: 78%', style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
            ],
          ),
        ),
        SizedBox(height: 12),
        _SectionCard(
          icon: Icons.pets_rounded,
          title: 'Cattle Management',
          child: Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              _ServicePill(label: 'Feed Schedules'),
              _ServicePill(label: 'Health Check'),
              _ServicePill(label: 'Milk Production'),
            ],
          ),
        ),
        SizedBox(height: 12),
        _SectionCard(
          icon: Icons.hub_rounded,
          title: 'Farm Integration',
          child: Text(
            'Linking farm & livestock produce directly with regional supply chains.',
            style: TextStyle(fontSize: 13.5, color: AppColors.textSecondary),
          ),
        ),
      ],
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.icon,
    required this.title,
    required this.child,
  });

  final IconData icon;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppColors.primaryGreen, size: 22),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const Divider(height: 20, color: AppColors.divider),
          child,
        ],
      ),
    );
  }
}

class _RouteNode extends StatelessWidget {
  const _RouteNode({required this.label, required this.icon, required this.color});

  final String label;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: color, size: 28),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
      ],
    );
  }
}

class _MetricBlock extends StatelessWidget {
  const _MetricBlock({
    required this.label,
    required this.value,
    this.valueColor = AppColors.textPrimary,
  });

  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: valueColor),
        ),
      ],
    );
  }
}

class _ServicePill extends StatelessWidget {
  const _ServicePill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.subtleGreenTint,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
      ),
    );
  }
}
