import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../api/api_client.dart';
import '../../models/models.dart';
import '../../providers/app_state.dart';

/// Création / modification d'un cours.
class CourseFormScreen extends StatefulWidget {
  final Course? course;
  const CourseFormScreen({super.key, this.course});

  @override
  State<CourseFormScreen> createState() => _CourseFormScreenState();
}

class _CourseFormScreenState extends State<CourseFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _description;
  late String _language;
  late String _level;
  late bool _published;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final c = widget.course;
    _title = TextEditingController(text: c?.title ?? '');
    _description = TextEditingController(text: c?.description ?? '');
    _language = c?.language ?? 'python';
    _level = c?.level ?? 'beginner';
    _published = c?.isPublished ?? false;
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final payload = {
      'title': _title.text.trim(),
      'description': _description.text.trim(),
      'language': _language,
      'level': _level,
      'is_published': _published,
    };
    try {
      final api = context.read<AppState>().api;
      if (widget.course == null) {
        await api.createCourse(payload);
      } else {
        await api.updateCourse(widget.course!.id, payload);
      }
      if (mounted) Navigator.pop(context);
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      setState(() => _error = 'Enregistrement impossible (hors ligne ?). '
          'La création de contenu exige une connexion.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.course == null ? 'Nouveau cours' : 'Modifier le cours'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _title,
              decoration: const InputDecoration(labelText: 'Titre du cours'),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Requis' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _description,
              decoration: const InputDecoration(
                labelText: 'Description',
                alignLabelWithHint: true,
              ),
              maxLines: 4,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _language,
              decoration: const InputDecoration(labelText: 'Langage'),
              items: const [
                DropdownMenuItem(value: 'python', child: Text('Python')),
                DropdownMenuItem(value: 'javascript', child: Text('JavaScript')),
              ],
              onChanged: (v) => setState(() => _language = v ?? 'python'),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _level,
              decoration: const InputDecoration(labelText: 'Niveau'),
              items: const [
                DropdownMenuItem(value: 'beginner', child: Text('Débutant')),
                DropdownMenuItem(value: 'intermediate', child: Text('Intermédiaire')),
                DropdownMenuItem(value: 'advanced', child: Text('Avancé')),
              ],
              onChanged: (v) => setState(() => _level = v ?? 'beginner'),
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              title: const Text('Publié'),
              subtitle: const Text('Visible par les étudiants'),
              value: _published,
              onChanged: (v) => setState(() => _published = v),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: const TextStyle(color: Colors.redAccent)),
            ],
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.save_outlined),
              label: const Text('Enregistrer'),
            ),
          ],
        ),
      ),
    );
  }
}
