# Philosopher emblem

Master asset: [philosopher-mark.png](philosopher-mark.png).

Created with the built-in imagegen tool and imagegen skill on 2026-09-14.
Original generation followed by a targeted cleanup; neither is a third-party logo.
The generated master is preserved. The asset is also used by BrandMark in the app.
Android launcher PNGs are mechanical size exports of this master, not new designs.
Regenerate these with `dart run tool/export_launcher_icons.dart`.

## E-ink display

`BrandMark` reuses the master as a black-ink alpha mask: the ivory paper becomes
transparent, including the internal negative spaces. A thin rounded outline is
drawn by Flutter, without a filled background. The colour launcher is unchanged.
The rendered mask and frame are verified by pixel/alpha tests in
`test/brand_mark_test.dart`.

A built-in imagegen transparent variant was evaluated but rejected because it
baked a checkerboard into RGB instead of providing an alpha channel. It is not
an application asset; no fake transparency or extra generated artwork is shipped.

## Original prompt

> Use case: logo-brand. Asset: finished square app icon and in-app emblem for Linguo, an elegant ebook reader and vocabulary-learning app. Create ONE original standalone emblem with NO TEXT. Subject: the bust of a thoughtful classical Greek philosopher in side profile, head bowed slightly toward an open book; simplify the book into two flowing page shapes at the base of the bust. A tiny restrained laurel detail may be integrated into the hair, not a surrounding wreath. Style: refined ancient Greek coin cameo meets contemporary literary publisher's woodcut logo, strong sculptural silhouette, very few purposeful thick carved lines, calm and intelligent rather than stern or heroic. Flat two-colour print: solid very dark forest green #285749 on a solid warm ivory #F7F5EF background. No gradients, no shadows, no paper texture, no realistic shading, no fine hatching or tiny decorative details. Designed to remain immediately readable at 48x48 pixels and on a black-and-white e-ink reader. Center the complete emblem within the central 72% of a square 1024x1024 canvas, with balanced comfortable blank margins on all sides; keep head, bust and book fully inside the margins. No enclosing circle or frame, no rounded-square icon container baked into the image, no other objects, no mockup, no device, no letters, initials, words, numbers, logos of existing brands or watermark.

## Final cleanup prompt

> Use case: precise-object-edit. Image 1 is the edit target: keep this exact Greek philosopher and open-book emblem, its identity, profile direction, overall composition and silhouette. Produce the final app icon artwork. Clean up the noisy/speckled partially transparent patches on the shoulder and book into crisp solid shapes. Make every green area uniformly solid dark forest green #285749 and every light area uniformly solid warm ivory #F7F5EF. IMPORTANT: the whole square canvas must have a fully OPAQUE warm ivory #F7F5EF background, including every corner and all negative spaces; no transparency anywhere, no black background. Simplify minor hair/beard interior cuts slightly so it reads at 48 pixels, while preserving the face and book. No gradients, texture, noise, shadows, lettering or new elements. Keep comfortable margins around the entire emblem. One flat square production icon, not a mockup.
