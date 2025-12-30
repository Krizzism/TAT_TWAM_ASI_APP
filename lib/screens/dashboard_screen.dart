import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/app_provider.dart';
import '../models/blog_file.dart';
import '../widgets/brutalist_widgets.dart';
import 'editor_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  List<BlogFile> _files = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadFiles();
  }

  Future<void> _loadFiles() async {
    final provider = Provider.of<AppProvider>(context, listen: false);
    if (!provider.isConfigured) return;

    try {
      final files = await provider.gitHubService!.fetchFiles();
      if (mounted) {
        setState(() {
          _files = files;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading files: $e')),
        );
      }
    }
  }

  Future<void> _createNewBlog() async {
    final titleController = TextEditingController();
    final descController = TextEditingController(); // Description is probably for content header
    
    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(
              side: BorderSide(color: Colors.black, width: 2),
              borderRadius: BorderRadius.zero,
        ),
        title: const Text('INVEST NEW DISCOVERY', style: TextStyle(fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            BrutalistTextField(label: 'TITLE', controller: titleController),
            const SizedBox(height: 16),
            BrutalistTextField(label: 'DESCRIPTION', controller: descController),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('CANCEL', style: TextStyle(color: Colors.black)),
          ),
          TextButton(
            onPressed: () async {
              if (titleController.text.isNotEmpty) {
                Navigator.pop(context);
                final safeTitle = titleController.text.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '_').toLowerCase();
                final dateStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
                final fileName = '$dateStr-$safeTitle.md';
                
                final initialContent = '# ${titleController.text}\n\n'
                    'Date: ${DateTime.now().toString()}\n'
                    'Description: ${descController.text}\n\n'
                    '---\n\n';

                // Initial creation
                 try {
                    setState(() => _isLoading = true);
                    final provider = Provider.of<AppProvider>(context, listen: false);
                    await provider.gitHubService!.createPost(
                      filename: fileName, 
                      content: initialContent
                    );
                    await _loadFiles(); // Refresh list

                    // Find the new file object
                    final newFile = _files.firstWhere(
                      (f) => f.name == fileName, 
                      orElse: () => BlogFile(name: fileName, path: fileName, sha: '', downloadUrl: '')
                    );

                    if (!this.mounted) return;
                    _openEditor(newFile, initialContent);

                 } catch (e) {
                   ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Error creating file: $e')),
                   );
                   _loadFiles();
                 }
              }
            },
            child: const Text('CREATE', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Future<void> _openEditor(BlogFile file, [String? content]) async {
    if (content == null) {
      // Fetch content
      try {
        final provider = Provider.of<AppProvider>(context, listen: false);
        content = await provider.gitHubService!.getFileContent(file.downloadUrl);
      } catch (e) {
        if (mounted) {
           ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Error opening file: $e')),
           );
        }
        return;
      }
    }

    if (!mounted) return;

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EditorScreen(
          blogFile: file,
          initialContent: content!,
          fileName: file.name,
        ),
      ),
    );
    _loadFiles(); // Refresh on return in case of updates
  }

  Future<void> _showHistory(BlogFile file) async {
    final provider = Provider.of<AppProvider>(context, listen: false);
    try {
      final history = await provider.gitHubService!.getFileHistory(file.name);
      
      if (!mounted) return;

      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          shape: const RoundedRectangleBorder(
              side: BorderSide(color: Colors.black, width: 2),
              borderRadius: BorderRadius.zero,
          ),
          title: Text('HISTORY: ${file.name}'),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: history.length,
              itemBuilder: (ctx, i) {
                final commit = history[i];
                final msg = commit['commit']['message'];
                final date = commit['commit']['committer']['date'];
                final author = commit['commit']['author']['name'];
                
                return ListTile(
                  title: Text(msg, maxLines: 1, overflow: TextOverflow.ellipsis),
                  subtitle: Text('$date by $author'),
                  dense: true,
                  leading: const Icon(Icons.history, color: Colors.black),
                );
              },
            ),
          ),
          actions: [
            TextButton(
               onPressed: () => Navigator.pop(context),
               child: const Text('CLOSE', style: TextStyle(color: Colors.black)),
            ),
          ],
        ),
      );

    } catch (e) {
       ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading history: $e')),
       );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('DASHBOARD'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadFiles,
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
               // Optional: Navigate to settings or specific action
               Provider.of<AppProvider>(context, listen: false).clearCredentials();
               // Navigator pop is not enough because we are at root usually, 
               // but Provider change triggers main rebuild or we can push Setup.
               // Since we used pushReplacement in Splash, we can pushReplacement Setup here.
                Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
            },
          ),
        ],
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator(color: Colors.black))
        : ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: _files.length,
            itemBuilder: (context, index) {
              final file = _files[index];
              return Padding(
                padding: const EdgeInsets.only(bottom: 16.0),
                child: GestureDetector(
                  onLongPress: () => _showHistory(file),
                  onTap: () => _openEditor(file),
                  child: BrutalistCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          file.name,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'PATH: ${file.path}',
                          style: const TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 16.0),
        child: SizedBox(
          width: 200,
          child: BrutalistButton(
            text: 'Invest Discovery',
            onPressed: _createNewBlog,
          ),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }
}
