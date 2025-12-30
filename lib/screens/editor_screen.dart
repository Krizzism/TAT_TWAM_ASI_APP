import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:provider/provider.dart';
import '../models/blog_file.dart';
import '../providers/app_provider.dart';
import '../widgets/brutalist_widgets.dart';

class EditorScreen extends StatefulWidget {
  final BlogFile? blogFile; // If null, it's a new file (handled via Dashboard actually, but good to know)
  final String initialContent;
  final String fileName; // Required for saving

  const EditorScreen({
    super.key,
    this.blogFile,
    required this.initialContent,
    required this.fileName,
  });

  @override
  State<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends State<EditorScreen> {
  late TextEditingController _controller;
  bool _isEditing = false;
  bool _isSaving = false;
  String _currentContent = '';

  @override
  void initState() {
    super.initState();
    _currentContent = widget.initialContent;
    _controller = TextEditingController(text: _currentContent);
    // If it's a new empty file or explicitly requested, start in edit mode?
    // User asked: "two modes, one is view and second is edit". 
    // Default to View unless empty.
    if (_currentContent.isEmpty) {
      _isEditing = true;
    }
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    final provider = Provider.of<AppProvider>(context, listen: false);
    
    try {
      // final now = DateTime.now(); // Unused
      // final formattedDate = DateFormat('yyyy-MM-dd HH:mm').format(now); // Unused
      final newContent = _controller.text;

      // Check if updating or creating (logic handled by caller usually, but here we can handle update)
      if (widget.blogFile != null) {
        await provider.gitHubService?.updatePost(
          filename: widget.fileName,
          content: newContent,
          sha: widget.blogFile!.sha,
        );
      } else {
        // Should catch creation logic if passed null blogFile but mostly dashboard creates file first?
        // Requirement: "Invest new discovery... creates a new blog with a file name... in initializing a new blog, show a dialog...".
        // If we are here, file exists or we are creating it now.
        // Let's assume dashboard handles creation of empty file first or we handle it here.
        // Simplified: Dashboard creates file or we create it here.
        // Let's assume update here.
         await provider.gitHubService?.createPost(
          filename: widget.fileName,
          content: newContent,
        );
      }

      if (mounted) {
        setState(() {
          _currentContent = newContent;
          _isEditing = false;
          _isSaving = false;
        });
      
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('SAVED SUCCESSFULLY')),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('ERROR: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.fileName),
        actions: [
          IconButton(
            icon: Icon(_isEditing ? Icons.visibility : Icons.edit),
            onPressed: () {
              setState(() {
                if (_isEditing) {
                   // Sync changes to view
                   _currentContent = _controller.text;
                }
                _isEditing = !_isEditing;
              });
            },
          ),
          if (_isEditing)
             IconButton(
              icon: _isSaving 
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.black, strokeWidth: 2))
                : const Icon(Icons.save),
              onPressed: _isSaving ? null : _save,
            ),
        ],
      ),
      body: _isEditing ? _buildEditor() : _buildPreview(),
    );
  }

  Widget _buildEditor() {
    return Column(
      children: [
        // Minimal Toolbar
        Container(
          color: Colors.grey[200],
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Row(
            children: [
              _toolbarBtn('# ', 'H1'),
              _toolbarBtn('## ', 'H2'),
              _toolbarBtn('**text**', 'B'),
              _toolbarBtn('*text*', 'I'),
              _toolbarBtn('[text](url)', 'Link'),
              _toolbarBtn('> ', 'Quote'),
            ],
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: BrutalistTextField(
              label: '', // No label needed here
              controller: _controller,
              maxLines: 1000, // Grows
            ),
          ),
        ),
      ],
    );
  }

  Widget _toolbarBtn(String tag, String label) {
    return Padding(
      padding: const EdgeInsets.only(right: 8.0),
      child: InkWell(
        onTap: () {
          final text = _controller.text;
          final selection = _controller.selection;
          final newText = text.replaceRange(selection.start, selection.end, tag);
          _controller.value = TextEditingValue(
            text: newText,
            selection: TextSelection.collapsed(offset: selection.start + tag.length),
          );
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.black),
            color: Colors.white,
          ),
          child: Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
        ),
      ),
    );
  }

  Widget _buildPreview() {
    return Markdown(
      data: _currentContent,
      styleSheet: MarkdownStyleSheet(
        h1: const TextStyle(fontFamily: 'Space Mono', fontWeight: FontWeight.bold, fontSize: 24),
        p: const TextStyle(fontFamily: 'Space Mono', fontSize: 16),
        // Customizing to fit Neo-Brutalism if needed
      ),
    );
  }
}
