import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:share_plus/share_plus.dart';

void main() {
  runApp(const NotesApp());
}

class NotesApp extends StatelessWidget {
  const NotesApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Notes App',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: const NotesHome(),
    );
  }
}

class NotesHome extends StatefulWidget {
  const NotesHome({super.key});

  @override
  State<NotesHome> createState() => _NotesHomeState();
}

class _NotesHomeState extends State<NotesHome> {
  final TextEditingController titleController = TextEditingController();
  final TextEditingController descController = TextEditingController();
  final TextEditingController searchController = TextEditingController();

  List<Map<String, dynamic>> notes = [];
  List<Map<String, dynamic>> filteredNotes = [];

  @override
  void initState() {
    super.initState();
    loadNotes();
  }

  @override
  void dispose() {
    titleController.dispose();
    descController.dispose();
    searchController.dispose();
    super.dispose();
  }

  String getCurrentDate() {
    final now = DateTime.now();
    final day = now.day.toString().padLeft(2, '0');
    final month = now.month.toString().padLeft(2, '0');
    final year = now.year.toString();
    return '$day/$month/$year';
  }

  Future<void> loadNotes() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString('notes');

    if (data != null) {
      final decoded = jsonDecode(data) as List;
      notes = decoded.map((e) => Map<String, dynamic>.from(e)).toList();
      filteredNotes = List<Map<String, dynamic>>.from(notes);
    } else {
      notes = [];
      filteredNotes = [];
    }

    if (mounted) {
      setState(() {});
    }
  }

  Future<void> saveNotes() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('notes', jsonEncode(notes));
  }

  void searchNotes(String query) {
    final q = query.trim().toLowerCase();

    setState(() {
      if (q.isEmpty) {
        filteredNotes = List<Map<String, dynamic>>.from(notes);
      } else {
        filteredNotes = notes.where((note) {
          final title = (note['title'] ?? '').toString().toLowerCase();
          final desc = (note['desc'] ?? '').toString().toLowerCase();
          final date = (note['date'] ?? '').toString().toLowerCase();
          return title.contains(q) || desc.contains(q) || date.contains(q);
        }).toList();
      }
    });
  }

  Future<void> addNote() async {
    final title = titleController.text.trim();
    final desc = descController.text.trim();

    if (title.isEmpty) return;

    final note = <String, dynamic>{
      'id': DateTime.now().millisecondsSinceEpoch,
      'title': title,
      'desc': desc,
      'date': getCurrentDate(),
    };

    setState(() {
      notes.insert(0, note);
      searchNotes(searchController.text);
    });

    await saveNotes();
  }

  Future<void> updateNote(int id) async {
    final title = titleController.text.trim();
    final desc = descController.text.trim();

    if (title.isEmpty) return;

    final index = notes.indexWhere((note) => note['id'] == id);
    if (index == -1) return;

    setState(() {
      notes[index]['title'] = title;
      notes[index]['desc'] = desc;
      searchNotes(searchController.text);
    });

    await saveNotes();
  }

  Future<void> deleteNote(int id) async {
    setState(() {
      notes.removeWhere((note) => note['id'] == id);
      searchNotes(searchController.text);
    });

    await saveNotes();
  }

  void shareNote(Map<String, dynamic> note) {
    final title = note['title'] ?? '';
    final desc = note['desc'] ?? '';
    final date = note['date'] ?? '';

    Share.share('$title\n\n$desc\n\n$date');
  }

  void showAddNoteDialog() {
    titleController.clear();
    descController.clear();

    showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Add Note'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleController,
                decoration: const InputDecoration(
                  labelText: 'Title',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: descController,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  border: OutlineInputBorder(),
                  alignLabelWithHint: true,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                await addNote();
                if (context.mounted) Navigator.pop(context);
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }

  void showEditNoteDialog(Map<String, dynamic> note) {
    titleController.text = (note['title'] ?? '').toString();
    descController.text = (note['desc'] ?? '').toString();

    showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Edit Note'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleController,
                decoration: const InputDecoration(
                  labelText: 'Title',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: descController,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  border: OutlineInputBorder(),
                  alignLabelWithHint: true,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                await updateNote(note['id'] as int);
                if (context.mounted) Navigator.pop(context);
              },
              child: const Text('Update'),
            ),
          ],
        );
      },
    );
  }

  BorderRadius getItemBorderRadius(int index, int total) {
    if (total == 1) {
      return BorderRadius.circular(18);
    }
    if (index == 0) {
      return const BorderRadius.only(
        topLeft: Radius.circular(18),
        topRight: Radius.circular(18),
      );
    }
    if (index == total - 1) {
      return const BorderRadius.only(
        bottomLeft: Radius.circular(18),
        bottomRight: Radius.circular(18),
      );
    }
    return BorderRadius.zero;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Notes'),
        centerTitle: true,
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: showAddNoteDialog,
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
            child: TextField(
              controller: searchController,
              onChanged: searchNotes,
              decoration: InputDecoration(
                hintText: 'Search notes...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: searchController.text.isNotEmpty
                    ? IconButton(
                        onPressed: () {
                          searchController.clear();
                          searchNotes('');
                        },
                        icon: const Icon(Icons.close),
                      )
                    : null,
                filled: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ),
          Expanded(
            child: filteredNotes.isEmpty
                ? Center(
                    child: Text(
                      'No Notes Found',
                      style: theme.textTheme.titleMedium,
                    ),
                  )
                : Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: ListView.builder(
                      itemCount: filteredNotes.length,
                      itemBuilder: (context, index) {
                        final note = filteredNotes[index];
                        final radius =
                            getItemBorderRadius(index, filteredNotes.length);

                        return Container(
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surface,
                            borderRadius: radius,
                            border: Border(
                              left: BorderSide(
                                color: theme.colorScheme.outlineVariant,
                              ),
                              right: BorderSide(
                                color: theme.colorScheme.outlineVariant,
                              ),
                              top: index == 0
                                  ? BorderSide(
                                      color: theme.colorScheme.outlineVariant,
                                    )
                                  : BorderSide.none,
                              bottom: BorderSide(
                                color: theme.colorScheme.outlineVariant,
                              ),
                            ),
                          ),
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 10,
                            ),
                            title: Text(
                              (note['title'] ?? '').toString(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if ((note['desc'] ?? '')
                                      .toString()
                                      .trim()
                                      .isNotEmpty)
                                    Text(
                                      (note['desc'] ?? '').toString(),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  const SizedBox(height: 8),
                                  Text(
                                    (note['date'] ?? '').toString(),
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            trailing: PopupMenuButton<String>(
                              onSelected: (value) async {
                                if (value == 'edit') {
                                  showEditNoteDialog(note);
                                } else if (value == 'delete') {
                                  await deleteNote(note['id'] as int);
                                } else if (value == 'share') {
                                  shareNote(note);
                                }
                              },
                              itemBuilder: (context) => const [
                                PopupMenuItem(
                                  value: 'edit',
                                  child: Text('Edit'),
                                ),
                                PopupMenuItem(
                                  value: 'delete',
                                  child: Text('Delete'),
                                ),
                                PopupMenuItem(
                                  value: 'share',
                                  child: Text('Share'),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}