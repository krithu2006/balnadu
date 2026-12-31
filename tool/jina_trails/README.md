# Jina Trails character production

The paintings in `art/` and the rig definitions in `rig/` are the editable source. Only the files under `assets/jina_trails/characters/` enter the Flutter bundle. This directory has no dependency on the existing story art or on a hosted service.

## Rebuild

Use Node 24 with the checked-in lock and Flutter on the project SDK. The only image processing dependency of the exporter is Sharp. No Node package is needed on a phone.

```powershell
npm.cmd ci --prefix tool/jina_trails/rig
node tool/jina_trails/rig/bake.cjs
node tool/jina_trails/rig/audit.cjs
flutter test --no-pub test/jina_trails
```

For motion edits alone, `node tool/jina_trails/rig/bake.cjs --motion minku mother` retains the existing texture layout. Run a full export after any paint, cut, registration or packing change. Review the resulting diffs and contact sheets.

* The source PNGs are flat RGBA sheets with separable paint islands. There is no dependency on a proprietary layered project. The compiler extracts connected islands by area. After changing silhouettes check their order with `node tool/jina_trails/rig/islands.cjs` and update `cuts` in `atlas.cjs` if needed.
* The face library registers brows, lids and muzzle to one skull. Check the 300 × 245 head-space coordinates with open, half and shut eyes. Keep the nose, chin and fur edge fixed. The four drawings on each mammal's pivot sheet are the runtime turns. The angle sheets preserve rear construction and Chikki's flight directions.
* `pose.cjs` contains bind transforms, two-pin limbs, chain weights, contact anchors and turning cels. `rabbit.cjs` shares a skeleton between two sets of artwork. `chintu.cjs`, `chikki.cjs` and `gajju.cjs` define their own anatomy, timings, draw order and markers. Coordinates increase rightward and down. Each actor's x and y origin is the ground anchor. Angles are in degrees in the painting plane.
* `bake.cjs` samples the authored motion. The binary starts with a little-endian 32-bit header length, padded UTF-8 JSON and fixed-stride signed 16-bit rows. The JTA1 header records sheet dimensions, texture regions, slot grids, socket order, clip lengths, transitions and cues. A row holds root x/y, shadow centre/width/clearance, a support bit mask, six x/y sockets, one sprite index per slot, then interleaved mesh coordinates in row-major slot order. A zero index hides the slot. Geometry uses sixteenths of a model pixel.
* `audit.cjs` checks rest-pose joins, within-layer foldovers, contact pins, root displacement and fruit clearance. The Flutter tests cover the actual binary reader, controller, renderer and Flame lifecycle. Include model and motion changes in the same review.

## Integration

Use `lib/features/jina_trails/characters/characters.dart`. Create one library for the scene or session. Await loading before adding an actor to its parent. Use the same reference height for all actors on a depth plane. The default is 96 logical pixels for Minku. The component owns the ground translation, facing and animation clock.

```dart
final library = CharacterLibrary();
final actor = await TrailCharacter.load(
  library, TrailAnimal.minku, position: Vector2(168, 310),
  reducedMotion: reduceMotion,
);
await world.add(actor);
final landing = actor.displacement(TrailMotion.hop);
// Check the intended route and reserve the landing before requesting the hop.
if (routeAllows(landing)) {
  actor.play(TrailMotion.hop, onComplete: onStepFinished);
}
```

The host supplies the world, controls, collision policy and decision logic. Use the existing fixed-step clock once. A mounted actor already updates through Flame. Do not add the returned displacement again. Keep the actor's own scale and angle at identity. Use the camera or a parent for global transforms. Change depth and draw priority at the ground plane.

* Check `motions` and `MotionResult`. A playing one-shot has one pending request. A safe stop takes priority over a transfer, which takes priority over movement and ambient requests. An invalid request leaves the current action alone. `face` coalesces duplicate requests and reverses at a boundary.
* `markerSocket` predicts an exchange in parent space from the current ground point. Use `parentSocket` or `localSocket` during playback. Validated game state owns every item. At the visual grasp or release signal attach or detach a `TrailAttachment`. Animation alone must never create a reward or change a save. An optional `TrailItems` atlas supplies the plum, basket, twig and pocket. A joint carry can use a single shared prop drawn between two socket positions.
* `collect` leads to the carrying loop. Use `carryHop` for loaded movement. Minku and Chintu share a 0.67 s beat and a stride of 0.57 times the reference height. At the same depth, start both on the same tick for a joint carry. `face` automatically chooses `carryTurn` while loaded. `place`, `offer`, `pile` or `share` release as supported by that actor. For sustained cooperation request `brace` with `holdSupport: true` and later call `releaseSupport()`. Chikki lands into `rest` and leaves it with `rise`. Her flight paths can change the destination height. Choose a support plane that matches the intended perch.
* A completion callback fires once, including the first full cycle of an explicitly requested loop. Superseded pending requests get cancellation. A callback may request a successor. Never call update recursively. `pause()` freezes the cursor and queue. Resume with fresh elapsed time. Reduced motion retains markers, direction and displacement with static endpoints.
* Ground contact bits 0 and 1 mean near hind and fore contact. Gajju uses bits 2 and 3 for far contacts during walking. Chintu bears weight on his hind feet. An airborne actor has mask zero. Derive a separate footprint for routing and hit testing. The sprite's nominal bounds are not a clearance test.
* Removing a mounted component releases its lease. Call `dispose()` if an async result is no longer needed before mount. A removed component is terminal. Dispose items after the last attachment and close the library when the host leaves. No global image cache is cleared.

## Internal capture

The review target is isolated from the app entry point. It refuses release execution. No review exports belong under the repository. Set output variables to local directories outside the checkout. Supply a path to a local FFmpeg with H.264 support and a 16:9 test backdrop for a recorded take.

```powershell
flutter build apk --profile --no-pub --target-platform android-x64 --target=tool/jina_trails/device_review.dart --dart-define=JINA_REVIEW=true
flutter test --no-pub --dart-define=JINA_OUTPUT="$frames" --dart-define=JINA_STEPS=12 tool/jina_trails/pose_export_test.dart
flutter test --no-pub --dart-define=JINA_MOVIES="$movies" --dart-define=JINA_FFMPEG="$ffmpeg" --dart-define=JINA_BACKGROUND="$backdrop" tool/jina_trails/recording_test.dart
```

Use `JINA_ACTORS` with comma-separated ids to isolate performers, `JINA_PREVIEW=4` for a four-second recording check and `JINA_REDUCED=true` on the profile target for reduced motion. Full recordings verify that the scripted sequence visits every exported action. Offline captures use a 60 Hz clock. Live profile timing is emitted separately with the tag `JINA_MEASURE`. The arrays report median, 90th, 95th, 99th and maximum microseconds per window.

## Neutral layer documents

For a paint-over or registration check, choose two local folders outside the checkout. The export test renders each visible neutral slot separately and compares the recomposed result with a single production draw. The Python 3 packer uses only the standard library and copies the PNGs unchanged into one [OpenRaster archive](https://wiki.freedesktop.org/www/Specifications/OpenRaster/Draft/FileLayout/) per actor.

```powershell
flutter test --no-pub --dart-define=JINA_LAYERS="$passes" tool/jina_trails/layer_export_test.dart
python tool/jina_trails/pack_layers.py "$passes" "$documents"
```

These documents retain individual near and far limbs, ears or wings in neutral registration. They are derived layers. Apply lasting edits to the source paint islands and binding in `art/` and `rig/` before rebaking. A merged painting cannot represent the hidden pose data, alternate mouths or turn drawings.

