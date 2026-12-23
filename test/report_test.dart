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

    test('also reports when nobody listens above the change', () {
      final other = node('other')..addListener((_) {});
      final lonely = node('lonely')
        ..set('#a', 1, extend: true)
        ..key = 'renamed';
      expect(lonely.key, 'renamed');
      expect(other.isRoot, isTrue);
      expect(changes, isEmpty);
    });
  });

  group('Tree.removeListener(listener)', () {
    test('stops the reports', () {
      root.removeListener(changes.add);
      me.set('#me', 'x');
      me.parent = null;
      expect(changes, isEmpty);
    });

    test('does nothing when the listener is unknown', () {
      root.removeListener((_) {});
      me.set('#me', 'x');
      expect(changes, hasLength(1));
    });
  });
}
