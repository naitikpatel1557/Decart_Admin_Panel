import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class CategoriesTab extends StatefulWidget {
  const CategoriesTab({super.key});

  @override
  State<CategoriesTab> createState() => _CategoriesTabState();
}

class _CategoriesTabState extends State<CategoriesTab> {
  final Color brandColor = const Color(0xFF0F4C5C);
  final TextEditingController _categoryController = TextEditingController();
  bool _isAdding = false;

  // Static Default Categories
  final List<String> _staticCategories = [
    'Electronics',
    'Mobiles & Accessories',
    'Fashion & Apparel',
    'Footwear',
    'Home & Kitchen',
    'Beauty & Personal Care',
    'Sports & Fitness',
    'Books & Stationery',
    'Groceries',
    'Toys & Baby Products',
    'Automotive',
  ];

  @override
  void dispose() {
    _categoryController.dispose();
    super.dispose();
  }

  // --- ADD CATEGORY ---
  Future<void> _addCategory() async {
    final String categoryName = _categoryController.text.trim();
    if (categoryName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please enter a category name')));
      return;
    }

    // Prevent adding a category that matches a static one
    if (_staticCategories.any((cat) => cat.toLowerCase() == categoryName.toLowerCase())) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('This is already a default category!'), backgroundColor: Colors.orange));
      return;
    }

    setState(() => _isAdding = true);

    try {
      final existing = await FirebaseFirestore.instance
          .collection('categories')
          .where('name', isEqualTo: categoryName)
          .get();

      if (existing.docs.isNotEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Category already exists!'), backgroundColor: Colors.orange));
        }
      } else {
        await FirebaseFirestore.instance.collection('categories').add({
          'name': categoryName,
          'createdAt': FieldValue.serverTimestamp(),
        });
        _categoryController.clear();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Category added successfully!'), backgroundColor: Colors.green));
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
      }
    } finally {
      if (mounted) setState(() => _isAdding = false);
    }
  }

  // --- EDIT CATEGORY ---
  void _editCategory(String docId, String currentName) {
    final TextEditingController editController = TextEditingController(text: currentName);

    showDialog(
      context: context,
      builder: (context) {
        bool isSaving = false;
        return StatefulBuilder(
            builder: (context, setDialogState) {
              return AlertDialog(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                title: const Text('Edit Category', style: TextStyle(fontWeight: FontWeight.bold)),
                content: TextField(
                  controller: editController,
                  decoration: const InputDecoration(
                    labelText: 'Category Name',
                    border: OutlineInputBorder(),
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
                  ),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: brandColor),
                    onPressed: isSaving ? null : () async {
                      final newName = editController.text.trim();
                      if (newName.isEmpty || newName == currentName) {
                        Navigator.pop(context);
                        return;
                      }

                      setDialogState(() => isSaving = true);
                      try {
                        await FirebaseFirestore.instance.collection('categories').doc(docId).update({
                          'name': newName,
                          'updatedAt': FieldValue.serverTimestamp(),
                        });

                        if (context.mounted) {
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Category updated successfully!'), backgroundColor: Colors.green)
                          );
                        }
                      } catch (e) {
                        setDialogState(() => isSaving = false);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Error updating category: $e'), backgroundColor: Colors.red)
                          );
                        }
                      }
                    },
                    child: isSaving
                        ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : const Text('Save Changes', style: TextStyle(color: Colors.white)),
                  ),
                ],
              );
            }
        );
      },
    );
  }

  // --- DELETE CATEGORY ---
  void _deleteCategory(String docId, String categoryName) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.red),
            SizedBox(width: 8),
            Text('Delete Category?', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
          ],
        ),
        content: Text('Are you sure you want to delete "$categoryName"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              try {
                await FirebaseFirestore.instance.collection('categories').doc(docId).delete();
                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Category deleted'), backgroundColor: Colors.green));
                }
              } catch (e) {
                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
                }
              }
            },
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Add Category Input Area
        Container(
          padding: const EdgeInsets.all(20),
          color: Colors.white,
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _categoryController,
                  decoration: const InputDecoration(
                    labelText: 'New Category Name',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 0),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              SizedBox(
                height: 48,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: brandColor,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  onPressed: _isAdding ? null : _addCategory,
                  icon: _isAdding
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Icon(Icons.add, color: Colors.white),
                  label: const Text('Add', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              )
            ],
          ),
        ),

        // List of Categories
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('categories').orderBy('createdAt', descending: true).snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return Center(child: CircularProgressIndicator(color: brandColor));
              }
              if (snapshot.hasError) {
                return Center(child: Text("Error: ${snapshot.error}"));
              }

              // 1. Map static categories into the combined list
              List<Map<String, dynamic>> combinedCategories = _staticCategories.map((cat) => {
                'name': cat,
                'isStatic': true,
                'docId': null,
              }).toList();

              // 2. Map dynamic categories from Firestore into the combined list
              if (snapshot.hasData) {
                for (var doc in snapshot.data!.docs) {
                  final data = doc.data() as Map<String, dynamic>;
                  final name = data['name'] ?? 'Unknown';

                  // Avoid adding duplicates if they accidentally exist in the DB
                  bool existsInStatic = _staticCategories.any((cat) => cat.toLowerCase() == name.toString().toLowerCase());

                  if (!existsInStatic) {
                    combinedCategories.add({
                      'name': name,
                      'isStatic': false,
                      'docId': doc.id,
                    });
                  }
                }
              }

              if (combinedCategories.isEmpty) {
                return const Center(child: Text('No categories found.', style: TextStyle(color: Colors.grey)));
              }

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: combinedCategories.length,
                itemBuilder: (context, index) {
                  final item = combinedCategories[index];
                  final String name = item['name'];
                  final bool isStatic = item['isStatic'];
                  final String? docId = item['docId'];

                  return Card(
                    elevation: 1,
                    margin: const EdgeInsets.only(bottom: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    child: ListTile(
                      title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
                      trailing: isStatic
                          ? const Tooltip(
                        message: 'System Default Category',
                        child: Padding(
                          padding: EdgeInsets.all(8.0),
                          child: Icon(Icons.lock_outline, color: Colors.grey, size: 20),
                        ),
                      )
                          : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Edit Button
                          IconButton(
                            icon: Icon(Icons.edit_outlined, color: brandColor),
                            tooltip: 'Edit Category',
                            onPressed: () => _editCategory(docId!, name),
                          ),
                          // Delete Button
                          IconButton(
                            icon: const Icon(Icons.delete_outline, color: Colors.red),
                            tooltip: 'Delete Category',
                            onPressed: () => _deleteCategory(docId!, name),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}