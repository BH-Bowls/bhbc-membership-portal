-- =====================================================================================
-- HONOURS BOARDS — READY-MADE SET-UPS
-- =====================================================================================
-- Copy ONE section at a time into the Supabase SQL Editor (Dev or Prod) and run it.
-- Each section is self-contained and wrapped in begin/commit, so it either all happens
-- or none of it does. Nothing is cached: reload Print Honours Boards
-- (/admin/website/honours-boards) and the change shows straight away.
--
-- The layout sections start with "delete from honours_boards", so the SQL Editor shows a
-- "Potential issue detected — destructive operation" box. Choose "Run this query" to go
-- ahead; closing the box runs nothing at all. Check the project name at the top of the
-- SQL Editor (Dev or Prod) before running.
--
-- There are two independent choices:
--
--   LAYOUT  (pick one)  — which boards there are, their columns, how the sheets hang,
--                         and the row control (rows per set, which sets the text size).
--       Section 1: THREE stacks — each an A2 portrait sheet with an A3 landscape sheet
--                  below (what Production has today).
--       Section 2: TWO stacks   — each two A2 landscape sheets, one above the other.
--
--   STYLE   (pick one)  — the colours, crest/pin, alignment and fonts. Shared by every
--                         board, the external honours board and the photo plaques.
--       Section 3: Navy and gold      (the style saved today)
--       Section 4: Chair blue, white names  (lighter background, matched to the chairs)
--       Section 5: Chair blue, gold names   (for comparison — gold is borderline on this blue)
--     Light (off-white) sheets — dark text, gold only for bands and lines:
--       Section 6: Ivory and navy       (warm off-white, navy names, navy band with gold headings)
--       Section 7: Cream and chair blue (creamier, chair-blue title and band, white headings)
--       Section 8: Stone and green      (a touch greyer, club green — the original default look)
--       Section 9: Pale blue and navy   (cool off-white tinted towards the chairs)
--
-- THE EXTERNAL HONOURS BOARD has nothing of its own to set. It always uses the style and
-- row control saved here (or changed on the page for one print), and its title, layout,
-- years and sheet are chosen on the page each time it's printed. So for a matching
-- external board, choose the same layout on the page as the internal boards use:
--   three stacks -> "One A2 portrait sheet (or two A3s), with an A3 continuation sheet below"
--   two stacks   -> "Two A2 landscape sheets, one above the other"
--
-- Section 10 shows what's set now.
--
-- Colour reference (hex, as used in the style):
--   Navy            #1b2a4a      Chair blue (royal)   #23489a
--   Lighter navy    #22345a      Chair-blue stripe    #2c55ad
--   Kit gold        #f2b33d      Pale gold            #f7d98b
--   Bright kit gold #f6c453      White                #ffffff
-- Readability on chair blue: white 8.5:1, pale gold 6.2:1, bright gold 5.2:1,
-- kit gold 4.6:1 (4.5:1 is the usual minimum; 7:1+ is easy for everyone).
--
-- Off-whites (backgrounds), each with a matching slightly darker stripe for alternate years:
--   Ivory      #faf7f0  stripe #f1ebdf   warm, the closest to white
--   Cream      #fdf6e3  stripe #f5ebcf   yellower, "old paper"
--   Linen      #f7f2e8  stripe #eee6d6   between ivory and stone
--   Stone      #f2eee6  stripe #e8e2d6   greyer and quieter
--   Parchment  #f3ead6  stripe #e9dcc0   the most traditional, but the darkest
--   Cool grey  #f3f4f6  stripe #e5e7eb   neutral, no warmth
--   Pale blue  #eef3fb  stripe #e2eaf7   cool, picks up the chairs and the navy
-- Text on any of these: navy 12–13:1, near black #111827 15–17:1, chair blue 7–8:1,
-- club green #14532d 7.6–8.5:1 — all very easy to read. Dark gold #8a6d1f is only
-- 4.1–4.6:1, and kit gold 1.7:1 (unreadable): on a light sheet keep gold to bands and lines.
-- Bands: navy with kit-gold text 7.6:1, chair blue with white 8.5:1, kit gold with navy 7.6:1.
-- To try another off-white in sections 6–9, swap its "background" and "stripes" for a pair above.
--
-- Off-white sheets need "bleed": true as well, or the print shop's white edge shows round the
-- tinted sheet. (Printing on cream card instead? Use a white background and no bleed.)
-- =====================================================================================


-- =====================================================================================
-- SECTION 1 — LAYOUT: THREE STACKS (A2 portrait + A3 landscape below), row control 58
-- =====================================================================================
-- Three boards, each an A2 portrait sheet (title, headings, 1976 onwards — never changes)
-- with an A3 landscape sheet in its own frame below (reprinted each year). Both sheets are
-- 420mm wide so the columns line up. Matches Production as of November 2026.
-- Widths are relative: 1 suits a single name, ~1.5 a pair, ~2 a triple.

begin;

delete from honours_boards;

insert into honours_boards (name, display_order, layout, columns) values
  ('Club Officers & Championships', 1, 'a2_plus_a3', '[
    {"field": "president",         "heading": "President",          "width": 1},
    {"field": "mens_captain",      "heading": "Men''s Captain",      "width": 1},
    {"field": "ladies_captain",    "heading": "Ladies Captain",     "width": 1},
    {"field": "mens_championship", "heading": "Men''s Championship", "width": 1},
    {"field": "ladies_maynard",    "heading": "Ladies Maynard",     "width": 1}
  ]'::jsonb),
  ('Singles', 2, 'a2_plus_a3', '[
    {"field": "mens_two_woods",   "heading": "Men''s Two Woods",  "width": 1},
    {"field": "ladies_two_woods", "heading": "Ladies Two Woods", "width": 1},
    {"field": "mixed_handicap",   "heading": "Mixed Handicap",   "width": 1},
    {"field": "oldland",          "heading": "Oldland",          "width": 1},
    {"field": "veterans_cup",     "heading": "Veterans Cup",     "width": 1},
    {"field": "centenary_cup",    "heading": "Centenary Cup",    "width": 1}
  ]'::jsonb),
  ('Pairs & Triples', 3, 'a2_plus_a3', '[
    {"field": "drawn_pairs",      "heading": "Drawn Pairs",      "width": 1.5},
    {"field": "australian_pairs", "heading": "Australian Pairs", "width": 1.5},
    {"field": "married_pairs",    "heading": "Married Pairs",    "width": 1.2},
    {"field": "drawn_triples",    "heading": "Drawn Triples",    "width": 2}
  ]'::jsonb);

-- Shared by every board: first year on the boards, row control, line spacing
insert into config (key, value) values
  ('honours_board_start_year',   '1976'),
  ('honours_board_years_per_set', '58'),     -- row control: higher = more rows, smaller text
  ('honours_board_line_spacing', 'snug')     -- snug | comfortable | generous
on conflict (key) do update set value = excluded.value;

commit;


-- =====================================================================================
-- SECTION 2 — LAYOUT: TWO STACKS (two A2 landscape sheets, one above the other), row control 62
-- =====================================================================================
-- Two boards, each a pair of A2 landscape sheets in their own frames: the top sheet has
-- the title and headings, the bottom sheet is reprinted each year. Wider sheets, so more
-- columns per board. As trialled on Dev in November 2026 (widths tuned for the names).

begin;

delete from honours_boards;

insert into honours_boards (name, display_order, layout, columns) values
  ('Club Officers, Championships & Singles', 1, 'stacked', '[
    {"field": "president",         "heading": "President",          "width": 1},
    {"field": "mens_captain",      "heading": "Men''s Captain",      "width": 1.2},
    {"field": "ladies_captain",    "heading": "Ladies Captain",     "width": 1.3},
    {"field": "mens_championship", "heading": "Men''s Championship", "width": 1.1},
    {"field": "ladies_maynard",    "heading": "Ladies Maynard",     "width": 1.1},
    {"field": "mens_two_woods",    "heading": "Men''s Two Woods",    "width": 1.1},
    {"field": "ladies_two_woods",  "heading": "Ladies Two Woods",   "width": 1.1},
    {"field": "mixed_handicap",    "heading": "Mixed Handicap",     "width": 1.1},
    {"field": "oldland",           "heading": "Oldland",            "width": 1.1}
  ]'::jsonb),
  ('Veterans, Centenary, Pairs & Triples', 2, 'stacked', '[
    {"field": "veterans_cup",     "heading": "Veterans Cup",     "width": 1},
    {"field": "centenary_cup",    "heading": "Centenary Cup",    "width": 1.1},
    {"field": "drawn_pairs",      "heading": "Drawn Pairs",      "width": 2},
    {"field": "australian_pairs", "heading": "Australian Pairs", "width": 2},
    {"field": "married_pairs",    "heading": "Married Pairs",    "width": 1.4},
    {"field": "drawn_triples",    "heading": "Drawn Triples",    "width": 2.7}
  ]'::jsonb);

insert into config (key, value) values
  ('honours_board_start_year',   '1976'),
  ('honours_board_years_per_set', '62'),
  ('honours_board_line_spacing', 'snug')
on conflict (key) do update set value = excluded.value;

commit;


-- =====================================================================================
-- SECTION 3 — STYLE: NAVY AND GOLD (the style saved today)
-- =====================================================================================
-- Navy sheet with 3mm bleed (the colour runs to the edge; the print shop trims it),
-- kit-gold names, bright-gold years and title, a gold heading band with navy text,
-- crest on the left and the centenary pin on the right of the title, names left-aligned.
-- No stripes or fine lines.
--
-- Every style key, for reference:
--   background   sheet colour                 bleed       true = 3mm bleed for the print shop
--   stripes      alternate-year tint (null = none)
--   yearLines    fine line between years (null = none)
--   decadeLines  stronger line every 10 years (null = none)
--   text         names                        years       the year column
--   title        club name and board title    underline   short line under the title (null = none)
--   headingBand  column-heading band          headingText column-heading text
--   logo         none | left | both | crest_pin   (crest_pin = crest left, centenary pin right)
--   logoPanel    true = white panel behind the crest/pin
--   nameAlign    left | center | right
--   printNote    true = test prints carry a line of print settings at the foot
--   fonts        titles / headings (and years) / names: lora, atkinson, … ; bold true/false

begin;

insert into config (key, value) values ('honours_board_style', '{
  "background": "#1b2a4a",
  "bleed": true,
  "stripes": null,
  "yearLines": null,
  "decadeLines": null,
  "text": "#f2b33d",
  "years": "#f6c453",
  "title": "#f6c453",
  "underline": "#f2b33d",
  "headingBand": "#f2b33d",
  "headingText": "#1b2a4a",
  "logo": "crest_pin",
  "logoPanel": false,
  "nameAlign": "left",
  "printNote": false,
  "fonts": {
    "titles":   {"font": "lora",     "bold": true,  "customName": ""},
    "headings": {"font": "lora",     "bold": true,  "customName": ""},
    "names":    {"font": "atkinson", "bold": false, "customName": ""}
  }
}')
on conflict (key) do update set value = excluded.value;

commit;


-- =====================================================================================
-- SECTION 4 — STYLE: CHAIR BLUE, WHITE NAMES (recommended lighter option)
-- =====================================================================================
-- The royal blue of the clubhouse chairs (#23489a, measured from the wall photos — hold a
-- printed proof against a chair before ordering the full set). White names (8.5:1, very
-- easy to read), pale-gold years so they stand apart from the names, bright-gold title,
-- the same gold heading band with navy text, and a slightly lighter blue stripe on
-- alternate years. Same crest/pin, alignment and fonts as today.
-- For no stripes, change "stripes" to null.

begin;

insert into config (key, value) values ('honours_board_style', '{
  "background": "#23489a",
  "bleed": true,
  "stripes": null,
  "yearLines": null,
  "decadeLines": null,
  "text": "#f1ebdf",
  "years": "#f7d98b",
  "title": "#f6c453",
  "underline": "#f2b33d",
  "headingBand": "#f2b33d",
  "headingText": "#1b2a4a",
  "logo": "crest_pin",
  "logoPanel": false,
  "nameAlign": "left",
  "printNote": false,
  "fonts": {
    "titles":   {"font": "lora",     "bold": true,  "customName": ""},
    "headings": {"font": "lora",     "bold": true,  "customName": ""},
    "names":    {"font": "atkinson", "bold": false, "customName": ""}
  }
}')
on conflict (key) do update set value = excluded.value;

commit;


-- =====================================================================================
-- SECTION 5 — STYLE: Crest BLUE, PIN NAMES (for comparison)
-- =====================================================================================
-- As section 4 but keeping today's gold names — closest to the current look on the
-- lighter blue. Kit gold on chair blue is 4.6:1, only just readable, so the names are
-- bold here to help; try it side by side with section 4 at a distance.

begin;

insert into config (key, value) values ('honours_board_style', '{
  "background": "#002576",
  "bleed": true,
  "stripes": null,
  "yearLines": null,
  "decadeLines": null,
  "text": "#D3A400",
  "years": "#D3A400",
  "title": "#D3A400",
  "underline": "#D3A400",
  "headingBand": "#f2b33d",
  "headingText": "#002576",
  "logo": "crest_pin",
  "logoPanel": false,
  "nameAlign": "left",
  "printNote": false,
  "fonts": {
    "titles":   {"font": "lora",     "bold": true, "customName": ""},
    "headings": {"font": "lora",     "bold": true, "customName": ""},
    "names":    {"font": "atkinson", "bold": true, "customName": ""}
  }
}')
on conflict (key) do update set value = excluded.value;

commit;


-- =====================================================================================
-- SECTION 6 — STYLE: IVORY AND NAVY (light)
-- =====================================================================================
-- Warm ivory sheet, faint ivory stripes on alternate years, navy names (13:1), chair-blue
-- years, navy title with a gold line under it, a navy heading band with gold headings, and
-- a gold line every ten years. Crisp and traditional, and the lightest of the four.

begin;

insert into config (key, value) values ('honours_board_style', '{
  "background": "#faf7f0",
  "bleed": true,
  "stripes": "#f1ebdf",
  "yearLines": null,
  "decadeLines": "#f2b33d",
  "text": "#1b2a4a",
  "years": "#23489a",
  "title": "#1b2a4a",
  "underline": "#f2b33d",
  "headingBand": "#1b2a4a",
  "headingText": "#f2b33d",
  "logo": "crest_pin",
  "logoPanel": false,
  "nameAlign": "left",
  "printNote": false,
  "fonts": {
    "titles":   {"font": "lora",     "bold": true,  "customName": ""},
    "headings": {"font": "lora",     "bold": true,  "customName": ""},
    "names":    {"font": "atkinson", "bold": false, "customName": ""}
  }
}')
on conflict (key) do update set value = excluded.value;

commit;


-- =====================================================================================
-- SECTION 7 — STYLE: CREAM AND CHAIR BLUE (light)
-- =====================================================================================
-- Creamier sheet with cream stripes, navy names (13:1), chair-blue years and title, a
-- chair-blue heading band with white headings, a gold line under the title and chair-blue
-- decade lines. Brighter and friendlier than navy, still clearly the club's colours.

begin;

insert into config (key, value) values ('honours_board_style', '{
  "background": "#fdf6e3",
  "bleed": true,
  "stripes": "#f5ebcf",
  "yearLines": null,
  "decadeLines": "#23489a",
  "text": "#1b2a4a",
  "years": "#23489a",
  "title": "#23489a",
  "underline": "#f2b33d",
  "headingBand": "#23489a",
  "headingText": "#ffffff",
  "logo": "crest_pin",
  "logoPanel": false,
  "nameAlign": "left",
  "printNote": false,
  "fonts": {
    "titles":   {"font": "lora",     "bold": true,  "customName": ""},
    "headings": {"font": "lora",     "bold": true,  "customName": ""},
    "names":    {"font": "atkinson", "bold": false, "customName": ""}
  }
}')
on conflict (key) do update set value = excluded.value;

commit;


-- =====================================================================================
-- SECTION 8 — STYLE: STONE AND GREEN (light)
-- =====================================================================================
-- Stone sheet (a touch greyer than ivory), near-black names (15:1), club-green years,
-- title, decade lines and heading band with white headings, and a gold line under the
-- title. The portal's original default look, with the crest and pin added.

begin;

insert into config (key, value) values ('honours_board_style', '{
  "background": "#f2eee6",
  "bleed": true,
  "stripes": "#e8e2d6",
  "yearLines": null,
  "decadeLines": "#14532d",
  "text": "#111827",
  "years": "#14532d",
  "title": "#14532d",
  "underline": "#f2b33d",
  "headingBand": "#14532d",
  "headingText": "#ffffff",
  "logo": "crest_pin",
  "logoPanel": false,
  "nameAlign": "left",
  "printNote": false,
  "fonts": {
    "titles":   {"font": "lora",     "bold": true,  "customName": ""},
    "headings": {"font": "lora",     "bold": true,  "customName": ""},
    "names":    {"font": "atkinson", "bold": false, "customName": ""}
  }
}')
on conflict (key) do update set value = excluded.value;

commit;


-- =====================================================================================
-- SECTION 9 — STYLE: PALE BLUE AND NAVY (light)
-- =====================================================================================
-- A cool off-white tinted towards the chairs, with pale-blue stripes, navy names (13:1),
-- chair-blue years and title, a navy heading band with gold headings, chair-blue decade
-- lines and a gold line under the title. Sits well against the blue chairs and carpet.

begin;

insert into config (key, value) values ('honours_board_style', '{
  "background": "#eef3fb",
  "bleed": true,
  "stripes": "#e2eaf7",
  "yearLines": null,
  "decadeLines": "#23489a",
  "text": "#1b2a4a",
  "years": "#23489a",
  "title": "#23489a",
  "underline": "#f2b33d",
  "headingBand": "#1b2a4a",
  "headingText": "#f2b33d",
  "logo": "crest_pin",
  "logoPanel": false,
  "nameAlign": "left",
  "printNote": false,
  "fonts": {
    "titles":   {"font": "lora",     "bold": true,  "customName": ""},
    "headings": {"font": "lora",     "bold": true,  "customName": ""},
    "names":    {"font": "atkinson", "bold": false, "customName": ""}
  }
}')
on conflict (key) do update set value = excluded.value;

commit;


-- =====================================================================================
-- SECTION 10 — WHAT'S SET NOW (read only)
-- =====================================================================================

select display_order, name, layout,
       (select string_agg(c->>'heading' || ' (' || (c->>'width') || ')', ', ')
          from jsonb_array_elements(columns) c) as columns
from honours_boards
order by display_order;

select key, value from config where key like 'honours_board%' order by key;
