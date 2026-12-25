# VLC 3.0.x for macOS (Custom Build)

Custom build of VideoLAN **VLC 3.0.x** (based on upstream commit `73e3101`, imported as `8ff47e2`) with two targeted fixes for macOS:

1. **Subtitle placement decoupled from Crop and Aspect Ratio changes** (`fea15b9`)
2. **Native macOS Dark Mode enabled by default** (`4d8f2ac`)

The original upstream VideoLAN documentation is preserved in [`README`](README). VLC is licensed under the GPLv2+ (see [`COPYING`](COPYING) and [`COPYING.LIB`](COPYING.LIB)).

---

## Technical Write-Up

### Issue 1: Subtitle Placement Affected by Crop & Aspect Ratio (`fea15b9`)

#### Symptoms
When changing **Video → Crop** or **Video → Aspect Ratio** during playback on macOS:
- Subtitles shifted off-center or moved vertically (double-offset when crop offsets were non-zero).
- Subtitle glyphs stretched, shrank, or changed relative font size along with the cropped/aspect-ratio-modified video frame.
- Currently displayed text subtitles froze at stale pixel coordinates after a crop, aspect ratio, or window resize change.

#### Root Cause
In upstream VLC 3.0.x, direct-rendered subpictures (`do_dr_spu`) share the exact same coordinate space and OpenGL viewport as the video frame:

1. **Cropped / AR-modified formats passed to `spu_Render()`** (`src/video_output/video_output.c`):
   In `ThreadDisplayRenderPicture()`, `fmt_spu` was initialized from the mutated `vd->source` (which contains active crop offsets, cropped visible dimensions, and user-overridden SAR) and resized to the video's `place` rectangle without zeroing `i_x_offset` / `i_y_offset`. `spu_Render()` also received `&vd->source` as `fmt_src`, causing downstream renderers (`substext.h` relative font sizing and `libass.c` storage size / aspect ratio calculations) to react directly to crop and aspect-ratio changes.
2. **Shared OpenGL viewport** (`modules/video_output/opengl/vout_helper.c`, `caopengllayer.m`, `macosx.m`):
   `vout_display_opengl_Display()` drew subpicture quads into the active `glViewport`, which had been narrowed to the video's `place` rect. Any crop or aspect-ratio adjustment therefore transformed the subtitle rendering box along with the video texture.
3. **Uncropped buffer offsets & coordinate freezing in text subtitles** (`modules/codec/substext.h`):
   - `SubpictureTextUpdate()` computed `i_original_picture_width`/`height` from `fmt_dst->i_width`/`i_height` and added `i_x_offset`, `i_y_offset`, `outerright_h`, and `outerbottom_v` when calculating margins.
   - `SubpictureTextValidate()` converted non-absolute subtitles into `UPDT_REGION_FIXED_DONE` pixel coordinates and failed to release them when `fmt_dst` changed, freezing active subtitles at old positions.

#### Architecture of the Fix

```text
Before:
  vd->source (cropped + overridden SAR)
        │
        ├──► spu_Render(fmt_spu=place/source, fmt_src=&vd->source)
        └──► OpenGL glViewport(place) ──► draws video + subtitles together

After (when vout display sets has_display_spu_viewport = true):
  osys->source (uncropped original)   vd->source (cropped + overridden SAR)
        │                                   │
        ▼                                   ▼
  spu_Render(                         OpenGL glViewport(place)
    fmt_spu = full display WxH,             │  draws video
    fmt_src = original source)              ▼
        │                             save GL_VIEWPORT
        └───────────────────────────► glViewport(0, 0, display_w, display_h)
                                            │  draws subtitles
                                            ▼
                                      restore GL_VIEWPORT
```

#### Files Changed (9 files)

| File | Change |
| --- | --- |
| `include/vlc_vout_display.h` | Added `bool has_display_spu_viewport` to `vout_display_info_t`. |
| `src/video_output/display.h` | Declared `vout_GetDisplayOriginalSource(const vout_display_t *vd)`. |
| `src/video_output/display.c` | Initialized `has_display_spu_viewport = false` in `vout_display_New()` and implemented `vout_GetDisplayOriginalSource()` returning `&osys->source`. |
| `src/video_output/video_output.c` | In `ThreadDisplayRenderPicture()`, when `do_dr_spu && vd->info.has_display_spu_viewport` and display dimensions are valid, passed `vout_GetDisplayOriginalSource(vd)` as `spu_src` and built `fmt_spu` from the full display width/height and display SAR with zero crop offsets. Also zeroed `i_x_offset`/`i_y_offset` and guarded SAR values `> 0` in the fallback `do_dr_spu` branch. |
| `modules/video_output/opengl/vout_helper.h` | Declared `vout_display_opengl_SubpictureViewport()`. |
| `modules/video_output/opengl/vout_helper.c` | Stored an optional full-display `sub_viewport` and switched `glViewport` around subpicture rendering inside `vout_display_opengl_Display()`, restoring the saved video viewport afterward. |
| `modules/video_output/caopengllayer.m` | Enabled `has_display_spu_viewport` in `Open()` and set the subpicture viewport to the full layer size in `drawInCGLContext:`. |
| `modules/video_output/macosx.m` | Enabled `has_display_spu_viewport` in `Open()` and updated the subpicture viewport in `PictureDisplay()`, `Control()`, and `-reshape`. |
| `modules/codec/substext.h` | Tracked `b_initialized` / `b_initially_absolute` so non-absolute text subtitles reset `subpic->b_absolute = false` when `fmt_dst` changes instead of freezing into `UPDT_REGION_FIXED_DONE`. Switched non-gridmode sizing, margins, and `UPDT_REGION_FIXED_DONE` scaling to use visible dimensions without `outerright_h`, `outerbottom_v`, `i_x_offset`, or `i_y_offset`. |

> **Known minor edge case:** In `vout_display_opengl_Display()` (`vout_helper.c`), an early `VLC_ENOMEM` return during subpicture buffer reallocation skips restoring `saved_viewport`.

---

### Issue 2: macOS Dark Mode Not Working / Enabled by Default (`4d8f2ac`)

#### Symptoms
Even when **Dark** was selected in VLC preferences (or `macosx-interfacestyle=1` was set in `~/Library/Preferences/org.videolan.vlc/vlcrc`), the macOS interface rendered in Light (Aqua) mode. Switching the setting also did not update the running window immediately.

#### Root Cause
1. `share/Info.plist.in` set `<key>NSRequiresAquaSystemAppearance</key><true/>`, which instructs AppKit to opt out of macOS Dark Mode unconditionally.
2. `modules/gui/macosx/macosx.m` defaulted `"macosx-interfacestyle"` to `false` (Bright).
3. `modules/gui/macosx/VLCMain.m` only applied `NSAppearanceNameDarkAqua` when `"macosx-interfacestyle"` was true without explicitly setting `NSAppearanceNameAqua` when false.
4. `modules/gui/macosx/VLCSimplePrefsController.m` persisted `"macosx-interfacestyle"` without updating `[NSApplication sharedApplication].appearance` live.

#### Files Changed (4 files)

| File | Change |
| --- | --- |
| `share/Info.plist.in` | Changed `NSRequiresAquaSystemAppearance` from `<true/>` to `<false/>`. |
| `modules/gui/macosx/macosx.m` | Changed default of `"macosx-interfacestyle"` from `false` to `true`. |
| `modules/gui/macosx/VLCMain.m` | Explicitly applied `NSAppearanceNameDarkAqua` when `"macosx-interfacestyle"` is enabled and `NSAppearanceNameAqua` when disabled on macOS 10.14+. |
| `modules/gui/macosx/VLCSimplePrefsController.m` | Applied the selected appearance immediately to `[NSApplication sharedApplication].appearance` when saving preferences. |

---

## Building on macOS (Apple Silicon `arm64`)

### Full Build (with prebuilt VideoLAN 3.0.x contribs)

```sh
mkdir -p build && cd build
VLC_FORCE_KERNELVERSION=19 \
VLC_PREBUILT_CONTRIBS_URL="https://artifacts.videolan.org/vlc-3.0/macos-arm64/vlc-contrib-aarch64-apple-darwin19-91353d653eed67e656c61219881de3cef3aebd03.tar.zst" \
../extras/package/macosx/build.sh -a aarch64 \
  -k /Applications/Xcode.app/Contents/Developer/Platforms/MacOSX.platform/Developer/SDKs/MacOSX.sdk
```

To build contribs from source instead (takes longer), pass `-c` and omit `VLC_PREBUILT_CONTRIBS_URL`.

### Incremental Rebuild

After `extras/tools`, contribs, and `configure` have already run:

```sh
cd build
./config.status share/macosx/Info.plist   # only needed if Info.plist.in changed
make -j$(sysctl -n hw.ncpu) && make VLC.app
```

### Run

```sh
open -n build/VLC.app
```

---

## Commits on `3.0.x`

- `4d8f2ac` — `macosx: enable native dark mode by default`
- `fea15b9` — `macosx/vout: keep subtitle placement unaffected by crop and aspect ratio`
- `8ff47e2` — `Import VLC 3.0.x (upstream commit 73e3101)`
