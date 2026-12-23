// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'dart:async';

import 'package:gg_json/gg_json.dart';
import 'package:gg_tree/gg_tree.dart';
import 'package:test/test.dart';

void main() {
  late Tree<ExampleData> root;
  late Tree<ExampleData> grandpa;
  late Tree<ExampleData> dad;
  late Tree<ExampleData> me;
  late Tree<ExampleData> brother;
  late Tree<ExampleData> sister;
  late Tree<ExampleData> child;
  late List<TreeChange<ExampleData>> changes;

  List<String> texts() => changes.map((e) => '$e').toList();

  Tree<ExampleData> node(String key) =>
      Tree<ExampleData>(key: key, data: ExampleData({}));

  setUp(() {
    (root, grandpa, dad, me, brother, sister, child, _) = Tree.exampleNodes();
    changes = [];
    root.addListener(changes.add);
  });

  tearDown(() => root.removeListener(changes.add));

  group('Tree.addListener(listener)', () {
    group('reports data', () {
      test('written with set(query, value)', () {
        me.set('#me', 'you');
        me.set('./#a/b', 5, extend: true);
        me.set('../#isAncestor', true);

        expect(texts(), [
          '/grandpa/dad/me#me: me -> you',
          '/grandpa/dad/me#a/b: null -> 5',
          '/grandpa/dad#isAncestor: false -> true',
        ]);
        expect((changes.last as TreeDataChange).node, same(dad));
      });

      test('removed with remove(query)', () {
        me.remove('#me');
        me.remove('#unknown');
        expect(texts(), ['/grandpa/dad/me#me: me -> null']);
      });

      test('removed the way remove(query) does it: a segment is a key', () {
        me.data['list'] = [1, 2, 3];
        me.data['a[x]'] = 1;

        me.remove('#list[0]');
        expect(me.data['list'], [1, 2, 3]);
        expect(changes, isEmpty);

        me.remove('#a[x]');
        expect(me.data.containsKey('a[x]'), isFalse);
        expect(texts(), ['/grandpa/dad/me#a[x]: 1 -> null']);
      });

      test('without changing how set and remove fail', () {
        String errorOf(void Function() action) {
          try {
            action();
          } catch (error) {
            return '$error';
          }
          return '';
        }

        // Nobody listens to this node
        final quiet = Tree.example();

        for (final action in <void Function(Tree<ExampleData>)>[
          (node) => node.set('#me/x', 1),
          (node) => node.remove('#me/x'),
        ]) {
          expect(errorOf(() => action(me)), isNotEmpty);
          expect(errorOf(() => action(me)), errorOf(() => action(quiet)));
        }
        expect(changes, isEmpty);
      });

      test('replaced as a whole', () {
        final data = ExampleData({'a': 1});
        me.data = data;
        me.set('./#', {'b': 2});
        me.remove('./#');

        final [first, second, third] = changes.cast<TreeDataChange>();
        expect(first.dataPath, isEmpty);
        expect((first.oldValue as Json)['me'], 'me');
        expect(first.newValue, same(data));
        expect(second.oldValue, {'a': 1});
        expect(second.newValue, {'b': 2});
        expect(third.oldValue, {'b': 2});
        expect(third.newValue, isNull);
      });

      test('but no primitive that stays the same', () {
        me.set('#me', 'me');
        expect(changes, isEmpty);
      });

      test('and a map that is written again, since it may differ', () {
        final map = {'x': 1};
        me.set('#map', map, extend: true);
        map['x'] = 2;
        me.set('#map', map);
        expect(changes, hasLength(2));
      });
    });

    group('reports keys', () {
      test('that are set', () {
        me.key = 'you';
        me.key = 'you';
        expect(texts(), ['/grandpa/dad/you: key me -> you']);
      });

      test('that a constructor changes to be unique, at once', () {
        Tree<ExampleData>(
          key: 'new',
          parent: root,
          data: ExampleData({}),
          children: [node('a'), node('a')],
        );
        expect(texts(), [
          '/: + new at 1',
          '/new/a0: key a -> a0',
          '/new/a1: key a -> a1',
        ]);
      });

      test('that are changed to be unique', () {
        dad.addChildren([node('me')]);
        expect(texts(), [
          '/grandpa/dad: + me1 at 3',
          '/grandpa/dad/me0: key me -> me0',
          '/grandpa/dad/me1: key me -> me1',
        ]);
      });
    });

    group('reports the structure', () {
      test('when a node is created with a parent', () {
        Tree<ExampleData>(key: 'new', parent: me, data: ExampleData({}));
        expect(texts(), ['/grandpa/dad/me: + new at 1']);
      });

      test('when a parent is set', () {
        brother.parent = null;
        brother.parent = me;
        brother.parent = root;
        brother.parent = root;

        expect(texts(), [
          '/grandpa/dad: - brother at 1',
          '/grandpa/dad/me: + brother at 1',
          '/grandpa/dad/me: - brother at 1',
          '/: + brother at 1',
        ]);
      });

      test('when the same parent is set again', () {
        me.parent = dad;
        expect(texts(), ['/grandpa/dad: me from 0 to 2']);
      });

      test('when children are added', () {
        dad.addChildren([me, node('new')]);
        expect(texts(), [
          '/grandpa/dad: me from 0 to 2',
          '/grandpa/dad: + new at 3',
        ]);
      });

      test('when a child is inserted', () {
        dad.insertChild(0, sister);
        dad.insertChild(1, node('new'));
        dad.insertChild(1, dad.childByKey('new')!);
        expect(texts(), [
          '/grandpa/dad: sister from 2 to 0',
          '/grandpa/dad: + new at 1',
        ]);
      });

      test('when a constructor takes a node over', () {
        Tree<ExampleData>(
          key: 'other',
          data: ExampleData({}),
          children: [sister],
        );
        expect(texts(), ['/grandpa/dad: - sister at 2']);
      });

      test('with a new node as a whole, and not child by child', () {
        Tree<ExampleData>(
          key: 'new',
          parent: root,
          data: ExampleData({}),
          children: [sister, node('fresh')],
        );
        expect(texts(), ['/grandpa/dad: - sister at 2', '/: + new at 1']);
      });

      test('with the place a child has in the end, if it is given twice', () {
        final atSister = <String>[];
        void listener(TreeChange<ExampleData> change) =>
            atSister.add('$change');
        sister.addListener(listener);

        final other = Tree<ExampleData>(
          key: 'other',
          data: ExampleData({}),
          children: [sister, brother, sister],
        );

        expect(other.children, [brother, sister]);
        expect(atSister, ['/grandpa/dad: - sister at 2', '/: + sister at 1']);
        sister.removeListener(listener);
      });

      test('when a constructor fails after it has taken a node over', () {
        brother.isReadOnly = true;
        expect(
          () => Tree<ExampleData>(
            key: 'other',
            data: ExampleData({}),
            children: [sister, brother],
          ),
          throwsException,
        );
        expect(texts(), ['/grandpa/dad: - sister at 2']);
      });
    });

    group('calls the listeners', () {
      test('of the node and the nodes above only', () {
        final atMe = <TreeChange<ExampleData>>[];
        final atBrother = <TreeChange<ExampleData>>[];
        me.addListener(atMe.add);
        brother.addListener(atBrother.add);

        child.set('#me', 'x');
        dad.set('#me', 'y');

        expect(atMe, hasLength(1));
        expect(atBrother, isEmpty);
        expect(changes, hasLength(2));

        me.removeListener(atMe.add);
        brother.removeListener(atBrother.add);
      });

      test('of a node that is removed or added itself', () {
        final atMe = <TreeChange<ExampleData>>[];
        me.addListener(atMe.add);
        me.parent = null;
        me.parent = grandpa;
        expect(atMe.map((e) => e.runtimeType.toString().split('<').first), [
          'TreeRemoveChange',
          'TreeAddChange',
        ]);
        me.removeListener(atMe.add);
      });

      test('with all changes in the order they have happened', () {
        void answer(TreeChange<ExampleData> change) {
          if (change is TreeDataChange<ExampleData> && change.dataPath == 'a') {
            me.set('#b', 1, extend: true);
          }
        }

        me.addListener(answer);
        me.set('#a', 1, extend: true);
        expect(texts(), [
          '/grandpa/dad/me#a: null -> 1',
          '/grandpa/dad/me#b: null -> 1',
        ]);
        me.removeListener(answer);
      });

      test('but not a listener another one has removed meanwhile', () {
        final calls = <String>[];
        void second(TreeChange<ExampleData> _) => calls.add('second');
        void first(TreeChange<ExampleData> _) {
          calls.add('first');
          me.removeListener(second);
        }

        me
          ..addListener(first)
          ..addListener(second)
          ..set('#me', 'x');

        expect(calls, ['first']);
        me.removeListener(first);
      });

      test('but not a listener added after the change has happened', () {
        final heard = <TreeChange<ExampleData>>[];
        void first(TreeChange<ExampleData> change) {
          if (change is TreeDataChange<ExampleData> && change.dataPath == 'a') {
            me
              ..set('#b', 1, extend: true)
              ..addListener(heard.add);
          }
        }

        me
          ..addListener(first)
          ..set('#a', 1, extend: true);
        expect(heard, isEmpty);

        me.set('#c', 1, extend: true);
        expect(heard, hasLength(1));
        me
          ..removeListener(first)
          ..removeListener(heard.add);
      });

      test('and reports their errors to the zone', () {
        void fail(TreeChange<ExampleData> _) => throw StateError('failed');
        final errors = <Object>[];

        runZonedGuarded(() {
          me.addListener(fail);
          me.set('#me', 'x');
          me.removeListener(fail);
        }, (error, _) => errors.add(error));

        expect(errors.single, isA<StateError>());
        expect(changes, hasLength(1));
      });
    });

    test('does not notice changes made in the data map directly', () {
      me.data['me'] = 'x';
      expect(changes, isEmpty);
    });

    test('is not copied by deepCopy()', () {
      root.deepCopy().set('#me', 'x');
      expect(changes, isEmpty);
    });

    test('reports nothing when nobody listens above the change', () {
      void ignore(TreeChange<ExampleData> _) {}
      final other = node('other')..addListener(ignore);
      final lonely = node('lonely')
        ..set('#a', 1, extend: true)
        ..key = 'renamed';
      expect(lonely.key, 'renamed');
      expect(changes, isEmpty);
      other.removeListener(ignore);
    });
  });

  group('Tree.removeListener(listener)', () {
    test('stops the reports', () {
      root.removeListener(changes.add);
      me.set('#me', 'x');
      me.parent = null;
      Tree<ExampleData>(
        key: 'other',
        data: ExampleData({}),
        children: [sister],
      );
      expect(sister.parent!.key, 'other');
      expect(changes, isEmpty);
    });

    test('does nothing when the listener is unknown', () {
      root.removeListener((_) {});
      me.set('#me', 'x');
      expect(changes, hasLength(1));
    });
  });
}
