import 'package:flutter/foundation.dart';
import '../services/storage_service.dart';
import '../services/github_service.dart';

class AppProvider with ChangeNotifier {
  final StorageService _storageService = StorageService();
  GitHubService? _gitHubService;
  bool _isLoading = true;
  bool _isConfigured = false;

  GitHubService? get gitHubService => _gitHubService;
  bool get isLoading => _isLoading;
  bool get isConfigured => _isConfigured;

  AppProvider() {
    _init();
  }

  Future<void> _init() async {
    _isLoading = true;
    notifyListeners();

    final hasCreds = await _storageService.hasCredentials();
    if (hasCreds) {
      final creds = await _storageService.getCredentials();
      _gitHubService = GitHubService(
        token: creds['token']!,
        repo: creds['repo']!,
        path: creds['path']!,
      );
      _isConfigured = true;
    } else {
      _isConfigured = false;
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> setCredentials(String token, String repo, String path) async {
    await _storageService.saveCredentials(token: token, repo: repo, path: path);
    _gitHubService = GitHubService(
      token: token,
      repo: repo,
      path: path,
    );
    _isConfigured = true;
    notifyListeners();
  }
  
  Future<void> clearCredentials() async {
    await _storageService.clearCredentials();
    _gitHubService = null;
    _isConfigured = false;
    notifyListeners();
  }
}
