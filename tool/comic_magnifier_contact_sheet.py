"""Compose review sheets exclusively from actual captured app frames."""
from pathlib import Path
import json
import sys
from PIL import Image, ImageDraw, ImageFont, ImageOps

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / '.codex-review/comic_liquid_magnifier'
INK = '#32271f'
GOLD = '#967132'
PAPER = '#f6f1e8'


def font(size, bold=False):
    return ImageFont.truetype(f'C:/Windows/Fonts/{"segoeuib" if bold else "segoeui"}.ttf', size)


def sheet(name, title, subtitle, entries, columns=4, width=280):
    gap, margin, top = 24, 32, 138
    height = round(width * 900 / 430)
    row_height = height + 86
    rows = (len(entries) + columns - 1) // columns
    result = Image.new('RGB', (margin * 2 + width * columns + gap * (columns - 1),
                               top + rows * row_height + 48), PAPER)
    draw = ImageDraw.Draw(result)
    draw.text((margin, 23), 'BALNADU  /  COMIC READER', fill=GOLD, font=font(16, True))
    draw.text((margin, 48), title, fill=INK, font=font(32, True))
    draw.text((margin, 94), subtitle, fill=INK, font=font(16))
    for index, (path, label, detail) in enumerate(entries):
        x = margin + index % columns * (width + gap)
        y = top + index // columns * row_height
        source = Image.open(OUT / path).convert('RGB')
        preview = ImageOps.contain(source, (width, height), Image.Resampling.LANCZOS)
        result.paste(preview, (x + (width - preview.width) // 2, y))
        draw.rectangle((x - 1, y - 1, x + width, y + height), outline='#d8cab5')
        draw.text((x, y + height + 12), label, fill=GOLD, font=font(18, True))
        draw.text((x, y + height + 40), detail, fill=INK, font=font(15))
    draw.text((margin, result.height - 30),
              'Actual Flutter web captures. Labels are outside the app. No generated artwork or simulated UI.',
              fill=GOLD, font=font(14))
    result.save(OUT / name)


def main():
    sheet('interaction_contact_sheet.png', 'Hold, explore, read, release',
          'One continuous drag selects sharp comic text. Lifting the finger removes the lens and resets the handle.', [
        ('01_resting_button.png', 'STEP 1 — Normal comic page', 'The handle rests; the lens is hidden.'),
        ('02_drag_started.png', 'STEP 2 — Drag magnifier', 'The original handle follows the gesture.'),
        ('03_caption_detected.png', 'STEP 3 — Detect caption', 'The nearby caption gets a fine gold rim.'),
        ('03b_magnified_caption.png', 'STEP 4 — Magnified caption', 'Clear glass shows the original wording.'),
        ('04_dialogue_detected.png', 'STEP 5 — Move to dialogue', 'The selection changes within the drag.'),
        ('10_english_magnification.png', 'STEP 6 — Magnified dialogue', 'The speaker label remains readable.'),
        ('07_released_reset.png', 'STEP 7 — Lift finger and reset', 'The lens vanishes; the handle returns.'),
    ], width=300)
    sheet('language_theme_contact_sheet.png', 'Readable in every selected language',
          'Real Kannada, Hindi and English text, using the reader’s fonts and theme palette.', [
        ('08_kannada_magnification.png', 'KANNADA', 'Noto Sans Kannada; original text.'),
        ('09_hindi_magnification.png', 'HINDI', 'Noto Sans Devanagari; original text.'),
        ('10_english_magnification.png', 'ENGLISH', 'Nunito; speaker name retained.'),
        ('12_dark_theme.png', 'DARK THEME', 'Clear glass with a restrained rim.'),
    ], width=300)
    sheet('navigation_edge_contact_sheet.png', 'Stable selection and safe boundaries',
          'The production reader keeps its artwork, navigation, page indicator and progress handling.', [
        ('05_moving_between_text_boxes.png', 'CHANGE TARGET', 'A new caption replaces the dialogue.'),
        ('06_edge_position.png', 'NEAR THE EDGE', 'The lens stays inside the reader.'),
        ('11_comic_page_turn_after_drag.png', 'TURN AFTER RELEASE', 'Page 3 is reached through page curl.'),
    ], columns=3, width=320)
    # Preserve the genuine before capture. It records the baseline appearance;
    # the old tap toggle was identified in source, not reconstructed in an image.
    before = Image.open(OUT / '00_before_resting.jpg').convert('RGB')
    # Crop the centred 430 × 900 production viewport out of the browser's
    # surrounding white canvas. Preserve the original full browser JPEG too.
    left = (before.width - 430) // 2
    top = (before.height - 900) // 2
    before = before.crop((left, top, left + 430, top + 900))
    before.save(OUT / '00_before_existing_reader.png')
    sheet('before_after_comparison.png', 'Existing reader, new reading gesture',
          'Before: tap toggled page zoom. After: hold and drag selects text. Artwork pinch zoom remains available.', [
        ('00_before_existing_reader.png', 'BEFORE — Existing reader', 'Genuine baseline browser screenshot.'),
        ('03_caption_detected.png', 'AFTER — Text magnifier', 'Genuine running-app drag capture.'),
    ], columns=2, width=360)


def refinement():
    global OUT
    before_root = OUT
    OUT = OUT / 'final_refinement'
    evidence = json.loads((OUT / 'refinement_interaction_en.json').read_text())
    bounds = evidence['captures']['03_liquid_lens_full_frame.png']['lens']
    x, y, w, h = bounds
    source = Image.open(OUT / '03_liquid_lens_full_frame.png').convert('RGB')
    closeup = source.crop((int(x * 2 - 12), int(y * 2 - 12), int((x + w) * 2 + 12), int((y + h) * 2 + 12)))
    closeup.save(OUT / '03_liquid_lens_closeup.png')
    sheet('interaction_steps.png', 'Drag, discover, read, lift',
          'Seven steps from one continuous real gesture in the production Comic Reader.', [
        ('01_idle.png', 'STEP 1 — Floating handle', 'The lens is hidden at rest.'),
        ('02_drag_start.png', 'STEP 2 — Start dragging', 'The handle follows the finger.'),
        ('03_liquid_lens_full_frame.png', 'STEP 3 — Target detected', 'The source gets a fine gold outline.'),
        ('04_magnified_dialogue.png', 'STEP 4 — Clear lens appears', 'The glass keeps the artwork visible.'),
        ('11_english.png', 'STEP 5 — Enlarged dialogue', 'Sharp text, with its speaker label.'),
        ('step_06_switch.png', 'STEP 6 — Move to a caption', 'The selection changes during the drag.'),
        ('13_release_reset.png', 'STEP 7 — Lift and reset', 'The lens vanishes; the handle returns.'),
    ], width=300)
    sheet('scenes_languages_themes.png', 'Three scenes, three languages, both themes',
          'Actual release web captures: short dialogue, longer Kannada caption and a prominent portrait.', [
        ('04_magnified_dialogue.png', 'SHORT DIALOGUE / PAGE 2', 'The lens uses clear space above the panel.'),
        ('05_magnified_caption.png', 'KANNADA CAPTION / PAGE 1', 'Original Kannada text at reading size.'),
        ('06_character_safe_placement.png', 'PORTRAIT / PAGE 11', 'Reviewed geometry protects the expression.'),
        ('10_hindi.png', 'HINDI / PAGE 2', 'Devanagari shaping and natural wrapping.'),
        ('08_navigation_avoidance.png', 'CONTROLS REMAIN CLEAR', 'The whole lens stays above navigation.'),
        ('12_dark_theme.png', 'DARK THEME / PAGE 11', 'Clear glass; light text with a fine dark rim.'),
    ], columns=3, width=340)
    # Identical source text, with both crops kept at the same source pixel scale.
    old = Image.open(before_root / '04_dialogue_detected.png').convert('RGB')
    old_lens = old.crop((44, 1442, 560, 1634))
    result = Image.new('RGB', (1220, 1320), PAPER)
    draw = ImageDraw.Draw(result)
    draw.text((30, 25), 'BALNADU / LIQUID GLASS REFINEMENT', fill=GOLD, font=font(18, True))
    draw.text((30, 58), 'Same dialogue, clearer glass, safer placement', fill=INK, font=font(32, True))
    draw.text((30, 106), 'Genuine Flutter frames. Lens crops have the same scale; labels sit outside the application.', fill=INK, font=font(17))
    for i, (crop, frame, title, detail) in enumerate([
        (old_lens, old, 'BEFORE', 'Rounded bubble in the navigation lane.'),
        (closeup, source, 'AFTER', 'Tapered glass lens above its source panel.'),
    ]):
        left = 30 + i * 600
        draw.text((left, 158), title, fill=GOLD, font=font(24, True))
        draw.text((left, 195), detail, fill=INK, font=font(18))
        preview = crop.resize((round(crop.width * .95), round(crop.height * .95)), Image.Resampling.LANCZOS)
        result.paste(preview, (left, 235))
        full = frame.resize((380, round(frame.height * 380 / frame.width)), Image.Resampling.LANCZOS)
        result.paste(full, (left + 85, 470))
    result.save(OUT / 'before_after_lens.png')
    recording = OUT / 'demo_recording.json'
    if recording.exists():
        frames = json.loads(recording.read_text())['frames']
        images = [Image.open(OUT / f['name']).convert('RGB') for f in frames]
        durations = [max(20, frames[i+1]['elapsed_ms'] - frames[i]['elapsed_ms']) for i in range(len(frames)-1)] + [500]
        images[0].save(OUT / 'real_drag_demo.gif', save_all=True, append_images=images[1:], duration=durations, loop=0, disposal=2)


if __name__ == '__main__':
    refinement() if '--refinement' in sys.argv else main()
