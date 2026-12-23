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
void onChange(TreeChange<Json> change) {
  switch (change) {
    case TreeDataChange(:final node, :final dataPath, :final newValue):
      print('${node.path}#$dataPath is $newValue now');
    case TreeAddChange(:final node, :final parent):
      print('${node.key} was added to ${parent.path}');
    case TreeRemoveChange() || TreeMoveChange() || TreeKeyChange():
      print('$change');
  }
}

app.addListener(onChange);
page.set('#color', 'red', extend: true); // /page#color is red now
```

- Changes made directly in `node.data` are not noticed. Use `set` and
  `remove`
- `dataPath` is the path within the data, written like
  `TreeQuery.dataPath`: `a/b` for the query `#a.b`
- `change.touches('color')` tells whether a data change concerns a value:
  the value itself, a part of it, or something it is a part of
- `removeListener` ends the reports. Remove a listener before its tree is
  dropped

```dart
app.removeListener(onChange);
```

## Order the children

`insertChild` puts a node at a position, or moves it there:

```dart
app.insertChild(0, Tree<Json>(key: 'intro', data: {})); // intro, page
app.insertChild(1, app.childByPath('intro')); // page, intro
```

A node cannot become a child of itself or of a node below it.

## Name the nodes

A key is a JSON identifier. A node created without rules of its own must
not start with an underscore either. Pass `isValidJsonKey` to the
constructor for rules of your own; they are then the only ones that count.
