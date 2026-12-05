# Clean-start development policy

Oak and Iron targets newly created worlds. VoxeLibre and MineClone save files, inventories, entities and progression are not supported migration targets.

When a gameplay system is removed, delete its registrations, assets, callbacks, dependencies and recipes rather than preserving hidden content or adding save-conversion paths. Replace required inputs of retained gameplay systems with obtainable materials. Use regression tests to reject accidental reintroduction of removed content.

Retain ordinary save/load support for Oak and Iron itself, reusable engine integrations, and required upstream license and attribution notices. Existing internal namespaces are not a promise of upstream compatibility.
