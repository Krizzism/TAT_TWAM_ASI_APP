import 'package:shared_preferences/shared_preferences.dart';

class StorageService {
  static const String keyToken = 'github_token';
  static const String keyRepo = 'github_repo'; // "owner/repo"
  static const String keyPath = 'blog_path';   // "path/to/blogs"

  Future<void> saveCredentials({
    required String token,
    required String repo,
    required String path,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(keyToken, token);
    await prefs.setString(keyRepo, repo);
    await prefs.setString(keyPath, path);
  }

  Future<Map<String, String?>> getCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'token': prefs.getString(keyToken),
      'repo': prefs.getString(keyRepo),
      'path': prefs.getString(keyPath),
    };
  }
  
  Future<bool> hasCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.containsKey(keyToken) && 
           prefs.containsKey(keyRepo) && 
           prefs.containsKey(keyPath);
  }

  Future<void> clearCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(keyToken);
    await prefs.remove(keyRepo);
    await prefs.remove(keyPath);
  }
}
