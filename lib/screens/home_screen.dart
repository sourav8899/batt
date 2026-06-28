import 'dart:async';
import 'package:flutter/material.dart';
import '../services/battery_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  final BatteryService _batteryService = BatteryService();

  int _cycleCount = -1;
  bool _isLoading = true;
  bool _bgMonitorEnabled = false;
  bool _isCharging = false;
  double _wattage = 0.0;
  double _voltage = 0.0;
  double _currentMa = 0.0;

  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;
  StreamSubscription<BatteryData>? _batterySubscription;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeOut,
    );
    _loadInitialData();
    _startListening();
  }

  @override
  void dispose() {
    _batterySubscription?.cancel();
    _fadeController.dispose();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    final cycleCount = await _batteryService.getCycleCount();
    final bgEnabled = await _batteryService.isBackgroundMonitorEnabled();

    if (mounted) {
      setState(() {
        _cycleCount = cycleCount;
        _bgMonitorEnabled = bgEnabled;
        _isLoading = false;
      });
      _fadeController.forward();
      _batteryService.syncWidgetData();
    }
  }

  void _startListening() {
    _batterySubscription = _batteryService.batteryStream.listen((data) {
      if (mounted) {
        setState(() {
          _cycleCount = data.cycleCount;
          _isCharging = data.isCharging;
          _wattage = data.wattage;
          _voltage = data.voltage;
          _currentMa = data.currentMa;
          _isLoading = false;
        });
        if (!_fadeController.isCompleted) {
          _fadeController.forward();
        }
      }
    });
  }

  Future<void> _onRefresh() async {
    await _loadInitialData();
  }

  Future<void> _toggleBackgroundMonitor(bool enabled) async {
    setState(() => _bgMonitorEnabled = enabled);
    await _batteryService.setBackgroundMonitorEnabled(enabled);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _onRefresh,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          slivers: [
            SliverAppBar.large(
              title: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.battery_full_rounded,
                    color: theme.colorScheme.primary,
                    size: 28,
                  ),
                  const SizedBox(width: 8),
                  const Text('Batt'),
                ],
              ),
              expandedHeight: 120,
            ),
            SliverToBoxAdapter(
              child: _isLoading
                  ? const SizedBox(
                      height: 400,
                      child: Center(child: CircularProgressIndicator()),
                    )
                  : FadeTransition(
                      opacity: _fadeAnimation,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Column(
                          children: [
                            const SizedBox(height: 16),
                            _buildHeroCard(theme),
                            const SizedBox(height: 20),
                            _buildChargingSpeedCard(theme),
                            const SizedBox(height: 12),
                            _buildBackgroundMonitorCard(theme),
                            const SizedBox(height: 12),
                            _buildInfoCard(theme),
                            const SizedBox(height: 40),
                          ],
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeroCard(ThemeData theme) {
    return Card(
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              theme.colorScheme.primaryContainer.withAlpha(80),
              theme.colorScheme.tertiaryContainer.withAlpha(60),
            ],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
          child: Column(
            children: [
              Text(
                _cycleCount >= 0 ? '$_cycleCount' : '—',
                style: TextStyle(
                  fontSize: 64,
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.onSurface,
                  height: 1,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _cycleCount >= 0 ? 'cycles' : 'unavailable',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: theme.colorScheme.onSurfaceVariant,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Battery Charge Cycles',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _cycleCount >= 0
                    ? 'Your battery has completed $_cycleCount full charge cycles'
                    : 'Cycle count is not available on this device',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: theme.colorScheme.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChargingSpeedCard(ThemeData theme) {
    final wattText = _wattage > 0 ? '${_wattage.toStringAsFixed(1)}W' : '—';

    String speedLabel;
    Color speedColor;
    IconData speedIcon;
    if (_wattage >= 60) {
      speedLabel = 'Super Fast Charging';
      speedColor = const Color(0xFF00E676);
      speedIcon = Icons.flash_on_rounded;
    } else if (_wattage >= 25) {
      speedLabel = 'Fast Charging';
      speedColor = const Color(0xFF4CAF50);
      speedIcon = Icons.flash_on_rounded;
    } else if (_wattage >= 10) {
      speedLabel = 'Normal Charging';
      speedColor = const Color(0xFFFFA726);
      speedIcon = Icons.bolt_rounded;
    } else {
      speedLabel = 'Slow Charging';
      speedColor = theme.colorScheme.onSurfaceVariant;
      speedIcon = Icons.bolt_rounded;
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: speedColor.withAlpha(30),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(speedIcon, color: speedColor, size: 24),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        speedLabel,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: speedColor,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        wattText,
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildDetailChip(
                    theme,
                    'Voltage',
                    '${_voltage.toStringAsFixed(2)}V',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildDetailChip(
                    theme,
                    'Current',
                    '${_currentMa.toStringAsFixed(0)}mA',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailChip(ThemeData theme, String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withAlpha(120),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBackgroundMonitorCard(ThemeData theme) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: (_bgMonitorEnabled
                        ? theme.colorScheme.primary
                        : theme.colorScheme.onSurfaceVariant)
                    .withAlpha(30),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                _bgMonitorEnabled
                    ? Icons.sync_rounded
                    : Icons.sync_disabled_rounded,
                color: _bgMonitorEnabled
                    ? theme.colorScheme.primary
                    : theme.colorScheme.onSurfaceVariant,
                size: 24,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Background Monitor',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _bgMonitorEnabled
                        ? 'Widget updates even when app is closed'
                        : 'Widget only updates when app is open',
                    style: TextStyle(
                      fontSize: 12,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            Switch(
              value: _bgMonitorEnabled,
              onChanged: _toggleBackgroundMonitor,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard(ThemeData theme) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.info_outline_rounded,
              color: theme.colorScheme.primary,
              size: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'A charge cycle is one full discharge from 100% to 0%. '
                'Partial discharges add up — two 50% discharges equal one cycle. '
                'Most batteries are designed for 500–1000 cycles.',
                style: TextStyle(
                  fontSize: 12,
                  color: theme.colorScheme.onSurfaceVariant,
                  height: 1.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
