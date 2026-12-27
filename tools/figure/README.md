# The body with muscles

Makes the two files the iPhone app plays, `iOSApp/Figure/figure-body.bin` (shape, skin, muscle map) and `figure-motions.bin`
(every exercise worked out bone by bone). Runs on any computer with Node 22; nothing here is part of the app or of CI.

The shape starts from MakeHuman's base mesh, skin weights and body targets, released as CC0 (their `LICENSE.ASSETS.md`). None of
MakeHuman's program code (AGPL) is used. The muscle map, the closed hand, the rig and the renderer are our own.

1. Put MakeHuman's `base.obj`, `default.mhskel`, `default_weights.mhw` and the targets listed at the top of `build.mjs` in `mh/`.
2. `node build.mjs && node sculpt.mjs 1 1024 && node export.mjs 1024 && node pack-body.mjs`: the body. Only when its shape changes.
3. `FIGURE_POSES=<this folder>/poses.raw.json swift test --filter writeFigurePoses` in `Packages/AppCore`: the drawings' key poses.
4. `node fixposes.mjs && node check.mjs && node bake.mjs`: the motions. After every change of an `ExerciseAnimation`;
   `FigureMotionsTests` fails when this was forgotten.
5. Copy both `.bin` files to `iOSApp/Figure/`.

`check.mjs` lists what to look at: hands that miss the bar, a bar inside the body, sudden jumps. Fast movements (jumps, throws) are
listed too and are fine. `muscle-use.json` says which muscles are coloured: our own reading of each movement, not a measurement.
