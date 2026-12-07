import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/l10n/app_strings.dart';
import '../core/theme/app_theme.dart';
import '../models/incubator_state.dart';
import '../providers/incubator_provider.dart';

import 'lab_card.dart';

class ConnectionHeader extends StatefulWidget {
  const ConnectionHeader({super.key});

  @override
  State<ConnectionHeader> createState() => _ConnectionHeaderState();
}

class _ConnectionHeaderState extends State<ConnectionHeader> {
  late final TextEditingController _hostController;
  bool _setupExpanded = true;

  @override
  void initState() {
    super.initState();
    final provider = context.read<IncubatorProvider>();
    _hostController = TextEditingController(text: provider.hostAddress);
    _setupExpanded = !provider.isConnected;
  }

  @override
  void dispose() {
    _hostController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<IncubatorProvider>();
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    if (_hostController.text.isEmpty && provider.hostAddress.isNotEmpty) {
      _hostController.text = provider.hostAddress;
    }

    final statusColor = switch (provider.linkStatus) {
      LinkStatus.connected => LabColors.emeraldOk,
      LinkStatus.connecting || LinkStatus.reconnecting => LabColors.heatingAmber,
      LinkStatus.disconnected => LabColors.alertRed,
    };

    final statusLabel = switch (provider.linkStatus) {
      LinkStatus.connected => provider.demoMode
          ? strings.demoModeActive
          : strings.connected,
      LinkStatus.connecting => strings.connecting,
      LinkStatus.reconnecting => strings.reconnecting,
      LinkStatus.disconnected => strings.disconnected,
    };

    return LabCard(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top bar: Brand + quick toggles (Language, Theme, Expand setup)
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withAlpha(36),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    Icons.biotech_rounded,
                    color: theme.colorScheme.primary,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        strings.appTitle,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        strings.labSubtitle,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: isDark
                              ? LabColors.darkTextSecondary
                              : LabColors.lightTextSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                // Language toggle (AR / EN)
                _HeaderIconChip(
                  label: strings.isArabic ? 'EN' : 'ع',
                  tooltip: strings.languageLabel,
                  onTap: provider.toggleLanguage,
                ),
                const SizedBox(width: 8),
                // Dark/Light toggle
                _HeaderIconChip(
                  icon: provider.isDarkMode
                      ? Icons.light_mode_rounded
                      : Icons.dark_mode_rounded,
                  tooltip: strings.themeLabel,
                  onTap: provider.toggleTheme,
                ),
              ],
            ),

            const SizedBox(height: 14),

            // Status strip + Settings expand button
            InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => setState(() => _setupExpanded = !_setupExpanded),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: isDark
                      ? LabColors.darkSurfaceAlt
                      : LabColors.lightSurfaceAlt,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: statusColor.withAlpha(90),
                  ),
                ),
                child: Row(
                  children: [
                    _StatusDot(
                      color: statusColor,
                      animate: provider.linkStatus != LinkStatus.disconnected,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            statusLabel,
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: statusColor,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            provider.connectionMode == ConnectionMode.wifi
                                ? '${strings.wifi} • ${provider.hostAddress}'
                                : '${strings.ble} • ${IncubatorConstants.bleDeviceName}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: isDark
                                  ? LabColors.darkTextSecondary
                                  : LabColors.lightTextSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      _setupExpanded
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.tune_rounded,
                      size: 22,
                    ),
                  ],
                ),
              ),
            ),

            // Expandable Connection Setup Drawer
            AnimatedCrossFade(
              firstChild: const SizedBox.shrink(),
              secondChild: _buildSetupBody(context, provider, strings, isDark),
              crossFadeState: _setupExpanded
                  ? CrossFadeState.showSecond
                  : CrossFadeState.showFirst,
              duration: const Duration(milliseconds: 240),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSetupBody(
    BuildContext context,
    IncubatorProvider provider,
    AppStrings strings,
    bool isDark,
  ) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Wi-Fi vs BLE mode selector
          SegmentedButton<ConnectionMode>(
            segments: [
              ButtonSegment<ConnectionMode>(
                value: ConnectionMode.wifi,
                icon: const Icon(Icons.wifi_rounded, size: 18),
                label: Text(strings.wifi),
              ),
              ButtonSegment<ConnectionMode>(
                value: ConnectionMode.ble,
                icon: const Icon(Icons.bluetooth_rounded, size: 18),
                label: Text(strings.ble),
              ),
            ],
            selected: {provider.connectionMode},
            onSelectionChanged: (selection) {
              provider.setConnectionMode(selection.first);
            },
          ),

          const SizedBox(height: 12),

          if (provider.connectionMode == ConnectionMode.wifi) ...[
            TextField(
              controller: _hostController,
              keyboardType: TextInputType.url,
              textDirection: TextDirection.ltr,
              decoration: InputDecoration(
                labelText: strings.ipOrHostLabel,
                hintText: strings.ipOrHostHint,
                prefixIcon: const Icon(Icons.lan_rounded),
                suffixIcon: IconButton(
                  tooltip: strings.useMdnsDefault,
                  icon: const Icon(Icons.dns_rounded),
                  onPressed: () {
                    _hostController.text = IncubatorConstants.defaultHost;
                    provider.setHostAddress(IncubatorConstants.defaultHost);
                  },
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],

          // Primary Action Buttons: Scan/Connect & Disconnect
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: provider.isScanning ||
                          provider.linkStatus == LinkStatus.connecting
                      ? null
                      : () async {
                          await provider.scanAndConnect(
                            customHost:
                                provider.connectionMode == ConnectionMode.wifi
                                    ? _hostController.text
                                    : null,
                          );
                          if (provider.isConnected && mounted) {
                            setState(() => _setupExpanded = false);
                          }
                        },
                  icon: provider.isScanning ||
                          provider.linkStatus == LinkStatus.connecting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(
                          provider.connectionMode == ConnectionMode.wifi
                              ? Icons.search_rounded
                              : Icons.bluetooth_searching_rounded,
                        ),
                  label: Text(strings.scanAndConnect),
                ),
              ),
              if (provider.isConnected ||
                  provider.linkStatus == LinkStatus.reconnecting) ...[
                const SizedBox(width: 10),
                OutlinedButton.icon(
                  onPressed: provider.disconnect,
                  icon: const Icon(Icons.link_off_rounded, size: 18),
                  label: Text(strings.disconnect),
                ),
              ],
            ],
          ),

          // Discovered Devices List (BLE or mDNS)
          if (provider.isScanning) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                const SizedBox(width: 8),
                Text(strings.scanningDevices, style: theme.textTheme.bodySmall),
              ],
            ),
          ] else if (provider.discoveredDevices.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              strings.discoveredDevices,
              style: theme.textTheme.labelMedium,
            ),
            const SizedBox(height: 6),
            ...provider.discoveredDevices.map(
              (dev) => ListTile(
                dense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                tileColor: isDark
                    ? LabColors.darkSurfaceAlt
                    : LabColors.lightSurfaceAlt,
                leading: Icon(
                  dev.mode == ConnectionMode.wifi
                      ? Icons.router_rounded
                      : Icons.bluetooth_connected_rounded,
                  color: theme.colorScheme.primary,
                ),
                title: Text(dev.name),
                subtitle: Text(
                  dev.rssi != null
                      ? '${dev.address} • ${dev.rssi} dBm'
                      : dev.address,
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () async {
                  if (dev.mode == ConnectionMode.wifi) {
                    _hostController.text = dev.address;
                    await provider.connectWifi(dev.address);
                  } else {
                    await provider.connectBle(dev.id);
                  }
                  if (provider.isConnected && mounted) {
                    setState(() => _setupExpanded = false);
                  }
                },
              ),
            ),
          ],

          // Auto-reconnect & Demo Simulation Preview
          const SizedBox(height: 8),
          SwitchListTile.adaptive(
            dense: true,
            contentPadding: EdgeInsets.zero,
            title: Text(
              strings.autoReconnect,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            subtitle: Text(
              strings.autoReconnectDesc,
              style: theme.textTheme.bodySmall,
            ),
            value: provider.autoReconnect,
            onChanged: provider.setAutoReconnect,
          ),

          if (provider.lastError != null) ...[
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: LabColors.alertRed.withAlpha(30),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: LabColors.alertRed.withAlpha(102),
                ),
              ),
              child: Text(
                provider.lastError!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: LabColors.alertRed,
                ),
              ),
            ),
          ],

          if (!provider.isConnected) ...[
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: () async {
                await provider.startDemoMode();
                if (mounted) setState(() => _setupExpanded = false);
              },
              icon: const Icon(Icons.science_outlined, size: 18),
              label: Text(strings.demoMode),
            ),
          ],
        ],
      ),
    );
  }
}

class _HeaderIconChip extends StatelessWidget {
  final String? label;
  final IconData? icon;
  final String tooltip;
  final VoidCallback onTap;

  const _HeaderIconChip({
    this.label,
    this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          width: 38,
          height: 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color:
                isDark ? LabColors.darkSurfaceAlt : LabColors.lightSurfaceAlt,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isDark ? LabColors.darkBorder : LabColors.lightBorder,
            ),
          ),
          child: icon != null
              ? Icon(icon, size: 19)
              : Text(
                  label ?? '',
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
        ),
      ),
    );
  }
}

class _StatusDot extends StatefulWidget {
  final Color color;
  final bool animate;

  const _StatusDot({required this.color, required this.animate});

  @override
  State<_StatusDot> createState() => _StatusDotState();
}

class _StatusDotState extends State<_StatusDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.animate) {
      return Container(
        width: 11,
        height: 11,
        decoration: BoxDecoration(color: widget.color, shape: BoxShape.circle),
      );
    }

    return FadeTransition(
      opacity: Tween<double>(begin: 0.45, end: 1.0).animate(_controller),
      child: Container(
        width: 11,
        height: 11,
        decoration: BoxDecoration(
          color: widget.color,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: widget.color.withAlpha(128),
              blurRadius: 6,
            ),
          ],
        ),
      ),
    );
  }
}
