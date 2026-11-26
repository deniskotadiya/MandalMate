import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../theme/app_theme.dart';

class NetworkState {
  final bool isOnline;
  final bool isSyncing;
  final DateTime? lastSyncTime;
  final String? lastError;

  const NetworkState({
    this.isOnline = true,
    this.isSyncing = false,
    this.lastSyncTime,
    this.lastError,
  });

  NetworkState copyWith({
    bool? isOnline,
    bool? isSyncing,
    DateTime? lastSyncTime,
    String? lastError,
  }) {
    return NetworkState(
      isOnline: isOnline ?? this.isOnline,
      isSyncing: isSyncing ?? this.isSyncing,
      lastSyncTime: lastSyncTime ?? this.lastSyncTime,
      lastError: lastError,
    );
  }
}

class NetworkStatusNotifier extends StateNotifier<NetworkState> {
  NetworkStatusNotifier() : super(NetworkState(lastSyncTime: DateTime.now()));

  void setOnline(bool online) {
    state = state.copyWith(isOnline: online);
  }

  void startSync() {
    state = state.copyWith(isSyncing: true, lastError: null);
  }

  void completeSyncSuccess() {
    state = state.copyWith(isSyncing: false, lastSyncTime: DateTime.now(), lastError: null);
  }

  void setSyncError(String error) {
    state = state.copyWith(isSyncing: false, lastError: error);
  }
}

final networkStatusProvider = StateNotifierProvider<NetworkStatusNotifier, NetworkState>((ref) {
  return NetworkStatusNotifier();
});

class OfflineNoticeBanner extends ConsumerWidget {
  const OfflineNoticeBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(networkStatusProvider);

    if (status.isOnline && status.lastError == null) {
      return const SizedBox.shrink();
    }

    final isOffline = !status.isOnline;
    final message = isOffline
        ? 'No Internet Connection • Running in Offline Mode'
        : 'Sync Notice: ${status.lastError}';

    return Container(
      width: double.infinity,
      color: isOffline ? Colors.orange.shade800 : AppTheme.alertRed,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Icon(
            isOffline ? Icons.wifi_off : Icons.sync_problem,
            color: Colors.white,
            size: 16,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
            ),
          ),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              minimumSize: Size.zero,
            ),
            onPressed: () {
              ref.read(networkStatusProvider.notifier).startSync();
              Future.delayed(const Duration(milliseconds: 600), () {
                ref.read(networkStatusProvider.notifier).completeSyncSuccess();
              });
            },
            child: const Text('Retry', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11)),
          ),
        ],
      ),
    );
  }
}

class ErrorRetryView extends StatelessWidget {
  const ErrorRetryView({
    super.key,
    required this.error,
    required this.onRetry,
  });

  final String error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircleAvatar(
              radius: 30,
              backgroundColor: Color(0xFFFEE2E2),
              child: Icon(Icons.cloud_off, size: 30, color: AppTheme.alertRed),
            ),
            const SizedBox(height: 16),
            const Text(
              'Could not load data',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(
              error,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: AppTheme.textMuted),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Try Again (ફરી પ્રયાસ કરો)'),
            ),
          ],
        ),
      ),
    );
  }
}
