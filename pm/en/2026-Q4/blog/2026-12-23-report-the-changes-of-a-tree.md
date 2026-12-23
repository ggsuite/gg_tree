<!--
@license
Copyright (c) ggsuite

Use of this source code is governed by terms that can be
found in the LICENSE file in the root of this package.
-->

# Report the changes of a tree

## Motivation

- A `Tree` could be changed by anybody, but nobody was told. Whoever showed
  or processed its content had to read it again and again, or be called by
  the code that made the change
- A value may be inherited from an ancestor. The tree returned the value but
  not where it comes from, so an own value could not be told from an
  inherited one
- Three methods did not do what their names and parameters promise

## Strategy

- Report changes from the few methods that make them, not from the data
- Say exactly what has changed, so that a listener can decide quickly
  whether it is concerned, and can take the change back
- Cost nothing while nobody listens
- Prove each suspected bug with a failing test before fixing it

## Listen to changes

- `addListener` and `removeListener` can be used on every node. A listener
  hears its node and everything below
- A change is a sealed class: `TreeDataChange`, `TreeKeyChange`,
  `TreeAddChange`, `TreeRemoveChange` and `TreeMoveChange`. A `switch` over
  it is checked by the compiler
- A data change names the path within the data, the old and the new value.
  `touches(path)` tells whether it concerns a certain value
- Listeners are called right after the change. Changes made by a listener are
  queued, so all listeners get everything in the order it has happened
- An error in a listener goes to the current zone. It breaks neither the
  change nor the other listeners

## Ask for the origin of a value

- `getWithOriginOrNull` returns a value together with the node it is stored
  in

## Put children where they belong

- `insertChild` inserts a node at a position, or moves it there. Before,
  children could only be appended

## Fixes

- `setReadOnly(false, recursive: true)` made the children read-only instead
  of writable
- `visit(topDown: false)` ignored `where`
- `findNode` with an absolute path failed at the root and for nodes in other
  branches
- `set` and `remove` wrote into read-only nodes when they were addressed by a
  query
- The rule that keys must not start with an underscore was applied even with
  a key validator of one's own

## Performance

- The list of listeners is created with the first one. A tree without
  listeners is as fast as before within the noise of the benchmark

## Open Points

- Changes made directly in the map returned by `data` are not noticed. Use
  `set` and `remove`
