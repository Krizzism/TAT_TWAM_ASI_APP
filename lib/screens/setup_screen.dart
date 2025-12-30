import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../widgets/brutalist_widgets.dart';
import 'dashboard_screen.dart';

class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key});

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _tokenController = TextEditingController();
  final _repoController = TextEditingController();
  final _pathController = TextEditingController();
  bool _isLoading = false;

  Future<void> _submit() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);
      
      try {
        final provider = Provider.of<AppProvider>(context, listen: false);
        await provider.setCredentials(
          _tokenController.text.trim(),
          _repoController.text.trim(),
          _pathController.text.trim(),
        );

        if (!mounted) return;
        
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const DashboardScreen()),
        );
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      } finally {
        if (mounted) setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('SETUP')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'CONFIGURE GITHUB ACCESS',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 32),
              BrutalistTextField(
                label: 'GitHub Token',
                controller: _tokenController,
                obscureText: true,
                validator: (v) => v!.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 24),
              BrutalistTextField(
                label: 'Repository (owner/repo)',
                controller: _repoController,
                validator: (v) => v!.isEmpty || !v.contains('/') ? 'Format: owner/repo' : null,
              ),
              const SizedBox(height: 24),
              BrutalistTextField(
                label: 'Blog Folder Path',
                controller: _pathController,
                validator: (v) => v!.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 48),
              _isLoading
                  ? const Center(child: CircularProgressIndicator(color: Colors.black))
                  : BrutalistButton(
                      text: 'CONNECT',
                      onPressed: _submit,
                      isFullWidth: true,
                    ),
               const SizedBox(height: 24),
               const Text(
                 'Instructions:\n'
                 '1. Generate a Personal Access Token on GitHub (Settings > Developer Settings > Tokens).\n'
                 '2. Grant "repo" scope.\n'
                 '3. Enter your repository name (e.g. "user/blog").\n'
                 '4. Enter the folder path where markdown files are stored.',
                 style: TextStyle(fontSize: 12, color: Colors.grey),
               ),
            ],
          ),
        ),
      ),
    );
  }
}
