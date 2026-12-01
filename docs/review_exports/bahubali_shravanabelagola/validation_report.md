# Kannada review export validation

| Edition | A4 pages | Story pages | Comic pages | Image placements |
| --- | ---: | ---: | ---: | ---: |
| Combined review | 57 | 20 | 35 | 112 |
| Story | 22 | 20 | 0 | 42 |
| Comic | 36 | 0 | 35 | 71 |

The combined and story editions include a cover and a concluding moral. The comic edition includes a cover. The 20 story pages preserve all 40 original Kannada passages. The 35 comic pages preserve 69 captioned source panels in app order and add the original Balnadu Shravanabelagola banner as the Kannada section transition. Its source title card contains embedded English and is listed in the artwork inventory.

## Layout and text

- Story text is 18 pt with 27 pt lines. Comic captions and dialogue are 17 pt and are set in cream boxes inside the lower part of each illustration. Headings are 25 pt with a separate bold font.
- The exporter checks page geometry, two separate image objects per content page, one image on each cover and moral page, and available space for the story paragraphs and comic boxes.
- The bottom row of original comic JPEG 04 contains a diagonal split. The PDF uses the right side showing Bahubali, which corresponds to the Kannada caption for that position.
- The Kannada Dart map passes local static analysis. The PDFs use embedded Noto Sans Kannada with HarfBuzz shaping. The automated audit records the display bounds and source for each image.

## Watermark

- The supplied review copy contains 181 page marks. All exported pages match its page mark positions and rotation, using the same exporter method, Helvetica and 12% opacity.
- Each displayed image receives one clipped two-line illustration mark, using the reference Helvetica Bold placement method, 35° rotation and 18% opacity. The exporter validates each printed word and opacity.
- The originals show no existing confidentiality mark in the artwork used.

## Content and art limitations

- Twelve passages have their own original prose illustrations. The remainder use related original comic scenes or an original location photograph. The passage about Bharata’s liberation has a thematic image of Bharata before Bahubali. The local archive contains no scene that directly depicts Bharata’s liberation.
- The comic retains the app’s lettering assigned to each source row. Several source images are approximate matches, including the end of the staring contest, start of the water contest, and Kalaladevi hearing the story. The source comic also moves from Bharata’s reflection to Shravanabelagola without separate panels for Bahubali’s liberation or a later celebration in the present day.
- Balnadu’s text and original art do not depict every requested religious and historical detail. There is no separate source scene for Bahubali’s moksha or the formal initiation rite. Some source depictions of newly renouncing brothers include light cloth and the illustrations vary in facial styling. These are characteristics of the original assets. See the sources file for the difference between the sisters’ story and Jinasena’s account, and the scope of the Chandragiri material.
- This is an illustrated review edition using the project’s original artwork. Existing location illustrations are artistic interpretations. The original Gommateshwara photograph appears on the cover and in the story. No external photographs or generated artwork appear in the PDFs.

## Application integrity

Git shows no changes to the app source, original asset directories, dependencies, or web client. The exporter checked the original artwork hashes before and after PDF generation. No database writes or deployment were performed. Flutter regression tests could not start with `--no-pub` because the checkout did not have a resolved `flutter_test` dependency. The repository and asset integrity checks above passed.

