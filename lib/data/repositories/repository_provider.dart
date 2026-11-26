import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/api_client.dart';
import 'mandal_repository.dart';
import 'in_memory_mandal_repository.dart';
import 'remote_mandal_repository.dart';

// Switch to true when your backend server is up and running!
const bool kUseRemoteApi = false;

final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient();
});

final mandalRepositoryProvider = Provider<MandalRepository>((ref) {
  if (kUseRemoteApi) {
    final client = ref.watch(apiClientProvider);
    return RemoteMandalRepository(apiClient: client);
  }
  return InMemoryMandalRepository();
});
