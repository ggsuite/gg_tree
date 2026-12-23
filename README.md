# gg_tree

gg_tree organizes data in a tree and allows to search or reference other tree items

## Inherit values

A node without a value of its own gets the one of its nearest ancestor:

```dart
final app = Tree<Json>(
  key: 'app',
  data: {'color': 'blue'},
  children: [Tree<Json>(key: 'page', data: {})],
);

final page = app.childByPath('page');
page.get<String>('#color'); // blue
page.getWithOriginOrNull<String>('#color')!.origin; // app
```

## Listen to changes

A listener hears everything that happens at its node and below:

```dart
app.addListener((change) {
  switch (change) {
    case TreeDataChange(:final node, :final dataPath, :final newValue):
      print('${node.path}#$dataPath is $newValue now');
    case TreeAddChange(:final node, :final parent):
      print('${node.key} was added to ${parent.path}');
    case TreeRemoveChange() || TreeMoveChange() || TreeKeyChange():
      print('$change');
  }
});

page.set('#color', 'red', extend: true); // /page#color is red now
```

Changes made directly in `node.data` are not noticed. Use `set` and `remove`.
