import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shopping_list/data/categories.dart';
import 'package:shopping_list/models/grocery_item.dart';
import 'package:shopping_list/widgets/new_item.dart';

class GroceryList extends StatefulWidget {
  const GroceryList({super.key});
  @override
  State<StatefulWidget> createState() {
    // TODO: implement createState
    return _GroceryListState();
  }
}

class _GroceryListState extends State<GroceryList> {
  List<GroceryItem> _groceryItems = [];
  var _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadItems();
  }

  void _loadItems() async {
    final url = Uri.https(
      'grocery-list-96d2d-default-rtdb.firebaseio.com',
      'shopping-list.json',
    );
    final response = await http.get(url);
    if (!context.mounted) {
      return;
    }
    if (response.statusCode >= 400) {
      setState(() {
        _isLoading = false;
        _error = 'Failed to fetch data. Try again later.';
      });
      return;
    }

    final List<GroceryItem> loadedItems = [];
    if (response.body != 'null') {
      final Map<String, dynamic> listData = json.decode(response.body);
      for (final item in listData.entries) {
        final currentCat = categories.entries.firstWhere(
          (catItem) => catItem.value.title == item.value['category'],
        ).value;
        loadedItems.add(
          GroceryItem(
            id: item.key,
            name: item.value['name'],
            quantity: item.value['quantity'],
            category: currentCat,
          ),
        );
      }
    }
    setState(() {
      _groceryItems = loadedItems;
      _isLoading = false;
    });
  }

  void _addItem() async {
    final newItem = await Navigator.of(
      context,
    ).push<GroceryItem>(MaterialPageRoute(builder: (ctx) => const NewItem()));
    if (!context.mounted || newItem == null) {
      return;
    } else {
      setState(() {
        _groceryItems.add(newItem);
      });
    }
  }

  void _removeItem(GroceryItem item) async {
    final index = _groceryItems.indexOf(item);
    setState(() {
      _groceryItems.remove(item);
    });

    final url = Uri.https(
      'grocery-list-96d2d-default-rtdb.firebaseio.com',
      'shopping-list/${item.id}.json',
    );
    final response = await http.delete(url);
    if (!context.mounted) {
      return;
    }
    if (response.statusCode >= 400) {
      setState(() {
        if (index > _groceryItems.length) {
          _groceryItems.add(item);
        } else {
          _groceryItems.insert(index, item);
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to delete item. Try again.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget content = const Center(
      child: Text("Please click the + to add your First Item!"),
    );
    if (_groceryItems.isNotEmpty) {
      content = ListView.builder(
        itemCount: _groceryItems.length,
        itemBuilder: (ctx, index) {
          final item = _groceryItems[index];
          return Dismissible(
            onDismissed: (direction) {
              _removeItem(item);
            },
            key: ValueKey(item.id),
            child: ListTile(
              leading: Container(
                width: 24,
                height: 24,
                color: item.category.color,
              ),
              title: Text(item.name),
              trailing: Text(item.quantity.toString()),
            ),
          );
        },
      );
    }
    if (_isLoading) {
      content = const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      content = Center(child: Text(_error!));
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text("Your Grocery List"),
        actions: [
          IconButton(
            onPressed: _isLoading || _error != null ? null : _addItem,
            icon: Icon(Icons.add_box),
          ),
        ],
      ),
      body: content,
    );
  }
}