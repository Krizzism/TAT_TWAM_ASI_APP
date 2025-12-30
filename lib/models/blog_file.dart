class BlogFile {
  final String name;
  final String path;
  final String sha;
  final String downloadUrl;

  BlogFile({
    required this.name,
    required this.path,
    required this.sha,
    required this.downloadUrl,
  });

  factory BlogFile.fromJson(Map<String, dynamic> json) {
    return BlogFile(
      name: json['name'] as String,
      path: json['path'] as String,
      sha: json['sha'] as String,
      downloadUrl: json['download_url'] as String,
    );
  }
}
