import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/blog_file.dart'; // We will create this model

class GitHubService {
  final String token;
  final String repo; // "owner/repo"
  final String path;

  GitHubService({
    required this.token,
    required this.repo,
    required this.path,
  });

  Map<String, String> get _headers => {
        'Authorization': 'Bearer $token',
        'Accept': 'application/vnd.github.v3+json',
        'X-GitHub-Api-Version': '2022-11-28',
      };

  String get _baseUrl => 'https://api.github.com/repos/$repo';

  Future<List<BlogFile>> fetchFiles() async {
    final response = await http.get(
      Uri.parse('$_baseUrl/contents/$path'),
      headers: _headers,
    );

    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      return data
          .where((item) => item['type'] == 'file' && item['name'].toString().endsWith('.md'))
          .map((json) => BlogFile.fromJson(json))
          .toList();
    } else if (response.statusCode == 404) {
       // Path might not exist yet, treat as empty list but user should verify path
       return [];
    } else {
      throw Exception('Failed to fetch files: ${response.statusCode} - ${response.body}');
    }
  }

  Future<String> getFileContent(String downloadUrl) async {
    // We can use the download_url from the file object, which is public or requires auth if private
    final response = await http.get(Uri.parse(downloadUrl), headers: _headers);

    if (response.statusCode == 200) {
      return response.body;
    } else {
      throw Exception('Failed to load file content');
    }
  }

  Future<void> createPost({required String filename, required String content}) async {
    final String encodedContent = base64Encode(utf8.encode(content));
    final String fullPath = path.isEmpty ? filename : '$path/$filename';
    
    final response = await http.put(
      Uri.parse('$_baseUrl/contents/$fullPath'),
      headers: _headers,
      body: jsonEncode({
        'message': 'Create blog post: $filename',
        'content': encodedContent,
      }),
    );

    if (response.statusCode != 201) {
      throw Exception('Failed to create post: ${response.statusCode} - ${response.body}');
    }
  }

  Future<void> updatePost({
    required String filename,
    required String content,
    required String sha,
  }) async {
    final String encodedContent = base64Encode(utf8.encode(content));
    final String fullPath = path.isEmpty ? filename : '$path/$filename';

    final response = await http.put(
      Uri.parse('$_baseUrl/contents/$fullPath'),
      headers: _headers,
      body: jsonEncode({
        'message': 'Update blog post: $filename',
        'content': encodedContent,
        'sha': sha,
      }),
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to update post: ${response.statusCode} - ${response.body}');
    }
  }

  Future<List<dynamic>> getFileHistory(String filename) async {
     final String fullPath = path.isEmpty ? filename : '$path/$filename';
     final response = await http.get(
       Uri.parse('$_baseUrl/commits?path=$fullPath'),
       headers: _headers,
     );
     
     if (response.statusCode == 200) {
       return jsonDecode(response.body);
     } else {
        throw Exception('Failed to fetch history');
     }
  }
}
