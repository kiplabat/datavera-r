# datavera 0.6.0

## Schema v2.1

* `dv_chart()` gains a `renderer_family` parameter (default `"vega"`), the
  required per-chart binding rendering contract introduced in schema v2.1.
  An unrecognised value produces a warning (see `.DV_VALID_RENDERER_FAMILIES`)
  rather than blocking submission.
* `chart_type` validation is relaxed from a hard `checkmate::assert_choice()`
  to an advisory warning — schema v2.1 accepts any `chart_type` string and
  stores it as-is; submission is no longer blocked by an unrecognised value.
* `dv_chart()` no longer special-cases `plotly` objects through
  `plotly::save_widget()`. All supported R visualisation objects (plotly,
  ggiraph, htmlwidgets) now serialise through `htmlwidgets::saveWidget()`
  uniformly.

> **Note on this entry:** it reflects only the confirmed difference between
> the previous and current `R/builders.R` (verified via a direct diff against
> a backup of the prior version). `DESCRIPTION`'s own description text also
> credits 0.6.0 with "open tag taxonomy, globally expanded currency support,
> and relaxed field limits with advisory soft thresholds" as part of the
> schema v2.1 upgrade — those weren't independently re-verified against a
> line-level diff for this entry and are included here on that basis. If
> there were other 0.6.0 changes not reflected in either source, please
> amend this entry directly rather than treat it as complete.

# datavera 0.5.1

## Bug fixes and documentation

* Added `purrr` to `Imports` — was used in `submit.R` but undeclared (#fix)
* Added `gapminder` to `Suggests` — used in examples (#fix)
* Removed duplicate `.DV_VALID_CHART_TYPES` definition in `constants.R`; the
  consolidated v1.5 list (including `live_snapshot` and `stream`) is now the
  single source of truth
* Fixed README `dv_auth()` example — `dv_auth()` takes no arguments; use
  `dv_set_api_key("dv_sk_...")` for programmatic key setting
* Updated `dv_set_api_key()` documentation to reflect actual default base URL
  (`https://datavera-api.onrender.com/v1`) rather than the intended production
  domain (`https://api.datavera.io/v1`) which is not yet live
* Added `subtitle`, `key_highlights`, and `cover_image` parameters to the
  `dv_submit.Rd` manual page — these were implemented in v0.4.0 but omitted
  from the generated documentation

# datavera (R package) — News

## datavera 0.4.0

### New features

* `dv_chart()` gains a `notes` parameter for technical data annotations — data
  caveats, term definitions, and methodology notes specific to a single chart.
  Distinct from `caption` (editorial explanation) and `analysis` (dataset-wide
  write-up). Max 2,000 characters.

* `dv_submit()` gains three new optional parameters:
  - `subtitle` — one-line elaboration shown below the dataset title on the
    dataset page and in feed cards. Max 200 characters.
  - `key_highlights` — a character vector of 1–7 scannable bullet-point
    insights displayed above the charts. Each highlight max 150 characters.
  - `cover_image` — file path to a PNG, JPEG, or WebP hero image shown at the
    top of the dataset page and in social sharing previews (Open Graph,
    Twitter Card). Max 5 MB. Minimum 1200×630 px recommended.

* New aspect ratio system enforced across all chart types. `aspect_ratio` now
  validates against a fixed set: `"16:9"`, `"4:3"`, `"1:1"`, `"3:4"`,
  `"9:16"`, `"auto"`. Previously, any string was accepted.

* `dv_image()` now maps pixel dimensions to the nearest standard aspect ratio
  instead of storing a raw pixel string (e.g. `"1600:900"`). A 1600×900 image
  now correctly produces `"16:9"`.

### Breaking changes

* `caption` fields are now unlimited in length. The previous 300-character
  limit has been removed across all content type constructors. Existing
  submissions are unaffected — this is an additive change.

* `aspect_ratio` now rejects arbitrary strings. Code passing custom ratios
  like `"1600:900"` must be updated to use the nearest standard ratio.

* `.DV_MAX_CAPTION_CHARS` has been removed from the package constants.
  Any code referencing this constant must be updated.

### New constants

* `.DV_VALID_ASPECT_RATIOS` — the six allowed aspect ratio values.
* `.DV_MAX_SUBTITLE_CHARS` — 200L
* `.DV_MAX_KEY_HIGHLIGHTS` — 7L
* `.DV_MAX_HIGHLIGHT_CHARS` — 150L
* `.DV_MAX_CHART_NOTES_CHARS` — 2000L
* `.DV_MAX_COVER_IMAGE_MB` — 5

---

## datavera 0.3.0

* Added live data support: `dv_stream_source()`, `dv_stream()`,
  `dv_live_snapshot()`, `dv_fetch()`, `dv_preview_stream()`, `dv_schema()`,
  `dv_set_stream_credential()`, `dv_known_sources()`.
* Added 10 curated free data sources accessible via `dv_known_sources()`.
* Schema version updated to v1.5.

## datavera 0.2.0

* Added content type constructors: `dv_table()`, `dv_image()`, `dv_map()`,
  `dv_animation()`, `dv_narrative()`, `dv_col()`.
* Added `TableColumn` support with 10 column types.
* Schema version updated to v1.4.

## datavera 0.1.0

* Initial release.
* Core functions: `dv_auth()`, `dv_chart()`, `dv_asset()`, `dv_submit()`,
  `dv_validate()`, `dv_update()`, `dv_publish()`, `dv_status()`.
