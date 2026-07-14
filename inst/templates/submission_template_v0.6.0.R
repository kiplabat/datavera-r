# datavera_submission_template_v0.6.0.R
# ========================================
# Submission template for the Datavera R package v0.6.0 / schema v2.1.
#
# Copy this file, fill in every section marked TODO, and source it.
# The script validates locally before making any network call.
#
# Install
# -------
#   install.packages("datavera-r-0.6.0.tar.gz", repos = NULL, type = "source")
#
#   # Chart libraries — install what you need:
#   install.packages(c(
#     "plotly",       # interactive charts (plot_ly, ggplotly)
#     "ggplot2",      # static charts → image export
#     "htmlwidgets",  # save any htmlwidget as self-contained HTML
#     "DT",           # interactive DataTable
#     "reactable",    # alternative interactive table
#     "gt",           # publication-quality static tables
#     "leaflet",      # interactive maps
#     "gganimate",    # animated charts → GIF/MP4
#     "dplyr",        # data manipulation
#     "tidyr"         # data reshaping
#   ))
#
# Authentication
# --------------
# Store your key in ~/.Renviron — never hard-code it in your script:
#
#   # ~/.Renviron  (never commit this file)
#   DATAVERA_API_KEY=dv_sk_your_key_here
#
# Restart R or run: readRenviron("~/.Renviron")
# Obtain a key at: https://datavera.io/settings/api
#
# Workflow
# --------
# 1. Build charts and assets
# 2. Call dv_validate() — catches all errors offline, no API call
# 3. Call dv_submit(draft = TRUE) — saves without entering moderation
# 4. Review your dataset at datavera.io/dashboard
# 5. Call dv_publish(dataset_id) when ready to submit for review
#
# Quality score guide (0-100, drives feed ranking)
# -------------------------------------------------
# +20  analysis field is non-empty
# +15  methodology field is present
# +10  citation field is present
# +10  key_highlights has 3+ items
# +10  subtitle is present
# +10  source_url is present
# +10  all charts have captions
# +5   cover_image is set
# +5   geo_scope and time_period are both set
# +5   dataset has 2+ charts


# ── STEP 1: Load packages ─────────────────────────────────────────────────────

library(datavera)
library(plotly)
library(dplyr)


# ── STEP 2: Authenticate ──────────────────────────────────────────────────────
# Reads DATAVERA_API_KEY from ~/.Renviron

dv_auth()
# To override for this call only: dv_set_api_key("dv_sk_your_key_here")


# ── STEP 3: Load your data ────────────────────────────────────────────────────

# TODO: replace with your own data
df <- data.frame(
  year   = 2020:2024,
  value  = c(10.1, 7.7, 4.5, 4.7, 5.3),
  region = c("North", "North", "South", "South", "West")
)


# ─────────────────────────────────────────────────────────────────────────────
# STEP 4 — Build charts
#
# Every chart requires:
#   order           — integer, display position (1 = first). Must be unique.
#   label           — short headline above the chart (<=80 chars recommended)
#   renderer_family — the binding rendering contract (see table below)
#   caption         — explains what the chart shows and why it matters.
#                     No character limit. Good captions are 2-5 sentences.
#
# renderer_family — what to use when:
# ┌─────────────────┬──────────────────────────────────────────────────────────┐
# │ "vega"          │ vegawidget or raw Vega-Lite spec list                    │
# │ "plotly_html"   │ plot_ly(), ggplotly(), or any plotly figure               │
# │ "image"         │ Saved PNG / JPG / SVG / WebP (ggplot2 ggsave, etc.)      │
# │ "table"         │ Interactive table — DT, reactable, gt, or DataFrame      │
# │ "html_widget"   │ leaflet, custom self-contained HTML files                 │
# │ "animation"     │ Animated GIF or MP4 (gganimate export)                   │
# │ "narrative"     │ Markdown text panel — methodology, context, story         │
# │ "stream"        │ Live-updating chart from a real-time data source          │
# │ "custom"        │ Anything else — the platform stores it as-is              │
# └─────────────────┴──────────────────────────────────────────────────────────┘
#
# chart_type — advisory only, any string accepted, improves discoverability:
#   bar | line | scatter | area | pie | donut | histogram | heatmap | treemap
#   map | choropleth | bubble_map | table | narrative | image | animation
#   live_snapshot | stream | sankey | chord | network | radar | funnel |
#   waterfall | gantt | candlestick | slope | dot_plot | lollipop | custom
#
# aspect_ratio:
#   "16:9"  — landscape standard (most charts, maps, timeseries)
#   "4:3"   — compact landscape (tables, dense charts)
#   "1:1"   — square (scatter, bubble)
#   "3:4"   — portrait (ranked lists, long tables)
#   "9:16"  — full portrait (stories format, mobile-first)
#   "auto"  — content controls height (narrative, stream, custom)
# ─────────────────────────────────────────────────────────────────────────────

# ── A: Line chart (plotly) ────────────────────────────────────────────────────
# Best for: time series, trends over time, comparisons across categories.

fig_line <- plot_ly(
  df,
  x    = ~year,
  y    = ~value,
  type = "scatter",
  mode = "lines+markers",
  line = list(color = "#C04B1E", width = 2.5)
) |>
  layout(
    title = list(text = "TODO: Your chart title"),
    xaxis = list(title = "Year"),
    yaxis = list(title = "TODO: Y-axis label")
  )

chart_line <- dv_chart(
  viz             = fig_line,
  order           = 1L,
  label           = "TODO: Trend headline — what does this line show?",
  renderer_family = "plotly_html",
  chart_type      = "line",
  caption         = paste(
    "TODO: Describe the trend. What happened and when? What drove the change?",
    "What should the reader take away? No character limit."
  ),
  notes           = paste(
    "TODO: Optional technical notes. Use for: data definitions, unit clarifications,",
    "seasonal adjustment notes, methodology caveats specific to this chart."
  ),
  aspect_ratio    = "16:9"
)


# ── B: Bar chart (plotly) ─────────────────────────────────────────────────────
# Best for: ranking, comparing values across categories, survey results.

fig_bar <- plot_ly(
  df |> arrange(value),
  x           = ~value,
  y           = ~region,
  type        = "bar",
  orientation = "h",
  marker      = list(color = ~value, colorscale = "Reds")
) |>
  layout(
    title  = list(text = "TODO: Bar chart title"),
    xaxis  = list(title = "TODO: Value label"),
    yaxis  = list(title = ""),
    showlegend = FALSE
  )

chart_bar <- dv_chart(
  viz             = fig_bar,
  order           = 2L,
  label           = "TODO: Bar chart headline",
  renderer_family = "plotly_html",
  chart_type      = "bar",
  caption         = "TODO: What do these bars show? Which values stand out and why?",
  aspect_ratio    = "4:3"
)


# ── C: ggplot2 via ggplotly ───────────────────────────────────────────────────
# Best for: publication-quality charts that you also want interactive.
# Uncomment if using ggplot2.

# library(ggplot2)
# p <- ggplot(df, aes(x = year, y = value, colour = region)) +
#   geom_line(linewidth = 1.2) +
#   geom_point(size = 3) +
#   labs(
#     title  = "TODO: Chart title",
#     x      = "Year",
#     y      = "TODO: Y label",
#     colour = "Region"
#   ) +
#   theme_minimal(base_size = 14) +
#   scale_colour_brewer(palette = "Set1")
#
# chart_ggplotly <- dv_chart(
#   viz             = plotly::ggplotly(p),
#   order           = 3L,
#   label           = "TODO: ggplot2 chart headline",
#   renderer_family = "plotly_html",
#   chart_type      = "line",
#   caption         = "TODO: Caption.",
#   aspect_ratio    = "16:9"
# )


# ── D: Static image (ggplot2 ggsave, base R, external tool) ──────────────────
# Best for: complex visualisations that don't export well interactively,
# or charts produced in other tools.
# Uncomment if submitting a saved image file.

# chart_img <- dv_image(
#   path          = "output/your_chart.png",   # TODO: path to saved PNG/SVG/JPG
#   order         = 4L,
#   label         = "TODO: Image chart headline",
#   alt_text      = paste(
#     "TODO: Describe the image in detail for screen readers.",
#     "e.g. 'Bar chart showing GDP growth rates by country.",
#     "Germany leads at 4.2%, followed by France at 3.8%.'",
#     "Be specific — this is what assistive technology reads."
#   ),
#   caption       = "TODO: Caption.",
#   source_credit = "TODO: 'Chart: Your Name · Source: World Bank 2024'",
#   width_px      = 1600L,   # TODO: actual pixel width
#   height_px     = 900L,    # TODO: actual pixel height
#   dpi           = 150L
# )


# ── E: Interactive data table ─────────────────────────────────────────────────
# Best for: reference tables, full datasets, detailed breakdowns.
# Supports search, sort, pagination. Readers can filter the data themselves.
#
# Use dv_table() when you want the data to be explorable, not just readable.
# You can include multiple tables in one dataset submission — for example:
#   table_summary (order=5) — aggregated top-level view
#   table_detail  (order=6) — full granular data behind the charts
#   table_codebook (order=7) — variable definitions and sources
#
# Column types:
#   "text"      — plain string (default)
#   "number"    — right-aligned numeric
#   "integer"   — integer, no decimals
#   "percent"   — number with % suffix
#   "currency"  — number with currency symbol
#   "date"      — formatted date string
#   "datetime"  — formatted datetime
#   "boolean"   — checkmark / cross icons
#   "badge"     — colour-coded category label
#   "sparkline" — inline mini chart (requires list column)

table_summary <- dv_table(
  data    = df,          # TODO: your data.frame or tibble
  order   = 5L,
  label   = "TODO: Table headline — what does this table show?",
  caption = paste(
    "TODO: Explain what the table contains and how to use it.",
    "Mention sort/search functionality.",
    "e.g. 'Full dataset — sort by any column, search by region.",
    "Source: World Bank WDI 2024.'"
  ),
  columns = list(
    dv_col("year",   label = "Year",       type = "integer"),
    dv_col("region", label = "Region",     type = "badge",   sticky = TRUE),
    dv_col("value",  label = "Value (%)",  type = "percent", align = "right")
  ),
  style             = "striped",  # default | minimal | striped | compact | branded
  paginate          = TRUE,
  page_size         = 20L,        # rows per page
  searchable        = TRUE,       # show global search box
  sortable          = TRUE,       # column headers clickable to sort
  allow_data_download = TRUE      # show CSV/XLSX download button to readers
)

# Second table — detailed breakdown
# Remove the comment block below to include a second table.

# table_detail <- dv_table(
#   data    = df,          # TODO: full granular data.frame
#   order   = 6L,
#   label   = "TODO: Detailed data table headline",
#   caption = "TODO: Full underlying data. All figures as published.",
#   columns = list(
#     dv_col("year",   label = "Year",    type = "integer", sticky = TRUE),
#     dv_col("value",  label = "Value",   type = "number",  align = "right"),
#     dv_col("region", label = "Region",  type = "text")
#   ),
#   style     = "default",
#   page_size = 50L
# )


# ── F: Narrative text panel ───────────────────────────────────────────────────
# Best for: methodology notes, editorial context between charts,
# background explanation, definitions, caveats.
#
# Renders as a styled article section in the dataset carousel.
# Appears at the position set by `order`.

narrative_context <- dv_narrative(
  body  = "
## TODO: Panel heading

TODO: Write 1-3 paragraphs of context here in Markdown.

Use this panel to:
- **Provide background** the reader needs before interpreting the charts
- **Explain a key event** that shows up as a spike or break in the data
- **Connect charts** to each other

Markdown formatting is fully supported:

- `**bold**`, `*italic*`, `[links](https://example.com)`
- Numbered and bullet lists
- `## Headings` and `### Sub-headings`
",
  order      = 7L,
  label      = "TODO: Short navigation label (shown in the chart carousel)",
  # pull_quote = "TODO: Optional highlighted callout, displayed prominently.",
  # layout     = "text-only"  # text-only | text-image-right | text-image-left | full-width
)


# ── G: Leaflet interactive map ────────────────────────────────────────────────
# Best for: geographic distributions, location markers, regional comparisons.
# Uncomment if using leaflet.

# library(leaflet)
# m <- leaflet() |>
#   addProviderTiles(providers$CartoDB.Positron) |>
#   setView(lng = -98.5, lat = 39.5, zoom = 4)  # TODO: your centre coordinates
# # TODO: add markers, circles, polygons, or choropleth layers
#
# chart_map <- dv_map(
#   data       = m,
#   order      = 8L,
#   label      = "TODO: Map headline",
#   caption    = "TODO: Caption.",
#   bbox       = c(-124.8, 24.4, -66.9, 49.4),  # c(lon_min, lat_min, lon_max, lat_max)
#   centre     = c(-98.5, 39.5),                 # c(longitude, latitude)
#   zoom       = 4L,
#   base_layer = "carto-light"  # openstreetmap | carto-light | carto-dark | esri-world
# )


# ── H: Animation (gganimate → GIF or MP4) ────────────────────────────────────
# Best for: change over time, animated transitions, racing bar charts.
# Uncomment if submitting a pre-rendered animation.

# chart_anim <- dv_animation(
#   data         = "output/your_animation.gif",  # TODO: path to GIF or MP4
#   order        = 9L,
#   label        = "TODO: Animation headline",
#   caption      = "TODO: Caption.",
#   fps          = 10L,          # frames per second (informational)
#   duration_sec = 15.0,         # total duration in seconds
#   loop         = TRUE,
#   autoplay     = TRUE
# )


# ── I: Live streaming chart ───────────────────────────────────────────────────
# Best for: real-time prices, live sensor data, updating feeds.
# Uncomment if connecting to a live data source.

# source <- dv_stream_source(
#   url         = "https://api.open-meteo.com/v1/forecast?latitude=40.7&longitude=-74.0&current_weather=true",
#   protocol    = "rest_poll",    # rest_poll | websocket | sse
#   frequency_s = 900L,           # poll every 15 minutes
#   auth_type   = "none",         # none | api_key | bearer | basic
#   field_map   = list(
#     y     = "current_weather.temperature",
#     label = "current_weather.time"
#   ),
#   description = "TODO: what this source provides"
# )
#
# chart_stream <- dv_stream(
#   source            = source,
#   order             = 10L,
#   label             = "TODO: Stream headline",
#   caption           = "TODO: Caption.",
#   chart_type        = "line",   # how the live data is visualised
#   history_window    = 48L,      # rolling window of data points kept
#   show_last_updated = TRUE
# )


# ─────────────────────────────────────────────────────────────────────────────
# STEP 5 — Build downloadable assets  (optional)
#
# Assets are files readers can download from the dataset page.
# Each asset has its own access level and optional price.
#
# access:
#   "free"        — anyone downloads immediately, no login required
#   "attribution" — free, but requires login and auto-cites the author
#   "paid"        — requires purchase (set price_usd, min 0.99)
#   "restricted"  — you manually approve each download request
#
# asset_type:
#   "raw_data"    — original source data (CSV, XLSX, JSON, Shapefile, etc.)
#   "analysis"    — analysis document, notebook, or report (PDF, HTML, DOCX)
#   "viz_bundle"  — bundle of chart files for reuse
#   "viz_single"  — single chart file for reuse
#   "full_package"— everything: data + charts + analysis in a ZIP
#   "custom"      — anything else
#
# currency: USD | EUR | GBP | KES | JPY | AUD | CAD | CHF | CNY | INR | BRL | ZAR
# ─────────────────────────────────────────────────────────────────────────────

# asset_csv <- dv_asset(
#   file             = "data/your_data.csv",
#   asset_type       = "raw_data",
#   label            = "TODO: Download button label, e.g. 'Full dataset CSV'",
#   access           = "attribution",
#   attribution_text = "TODO: Citation shown on download. e.g. 'World Bank 2024 · CC-BY-4.0'"
# )

# asset_pdf <- dv_asset(
#   file       = "output/analysis.pdf",
#   asset_type = "analysis",
#   label      = "Full analysis (PDF)",
#   access     = "paid",
#   price_usd  = 2.99,
#   currency   = "USD"
# )

# asset_zip <- dv_asset(
#   file       = "output/full_package.zip",
#   asset_type = "full_package",
#   label      = "Complete package (data + charts + analysis)",
#   access     = "paid",
#   price_usd  = 9.99,
#   currency   = "USD"
# )


# ─────────────────────────────────────────────────────────────────────────────
# STEP 6 — Validate locally
#
# Runs all schema checks offline. No network call is made.
# Errors must be fixed before submitting. Warnings are advisory.
# ─────────────────────────────────────────────────────────────────────────────

dv_validate(
  title    = "TODO: Your dataset title",
  tag      = "TODO: Economy",
  # Suggested tags: Economy | Climate | Health | Tech | Society | Maps |
  # Science | Sport | Culture | Education | Environment | Politics |
  # Demographics | Finance | Infrastructure | Agriculture | Energy | Trade
  # Any other string is accepted — non-suggested tags generate an advisory warning.
  source   = "TODO: Source name and year, e.g. 'World Bank Open Data 2024'",
  summary  = "TODO: 1-2 sentences shown in the feed card preview.",
  charts   = list(chart_line, chart_bar, table_summary, narrative_context),
  # assets = list(asset_csv, asset_pdf),  # uncomment if you built assets
  analysis = "TODO: Your analysis write-up. Adds +20 to quality score.",
  raise_on_error = TRUE
)


# ─────────────────────────────────────────────────────────────────────────────
# STEP 7 — Submit
#
# Set draft = TRUE to save without entering the moderation queue.
# Call dv_publish(result$dataset_id) when ready.
#
# access_tier controls who can view the full dataset:
#   "free"         — all users including anonymous visitors (default)
#   "subscription" — users with a paid subscription to your channel
#   "private"      — only you (useful for staging before going public)
#
# visibility controls discoverability (does not affect content access):
#   "public"   — appears in feed and search
#   "unlisted" — accessible via direct link only
#   "private"  — visible to you only
# ─────────────────────────────────────────────────────────────────────────────

result <- dv_submit(

  # ── Required ────────────────────────────────────────────────────────────────
  title   = "TODO: Your dataset title",
  tag     = "TODO: Economy",
  source  = "TODO: Source name and year",
  summary = "TODO: 1-2 sentence feed card description.",
  charts  = list(chart_line, chart_bar, table_summary, narrative_context),

  # ── Recommended  (+quality score, +discoverability) ─────────────────────────
  subtitle       = "TODO: One-line elaboration below the title.",
  analysis       = paste(
    "TODO: Full editorial write-up. Markdown supported. No hard limit.\n\n",
    "Write at least 2-3 paragraphs covering:\n",
    "- What the data shows and why it matters\n",
    "- Key trends, turning points, or comparisons\n",
    "- Limitations or important caveats\n\n",
    "This is the most impactful single field for quality score (+20)."
  ),
  key_finding    = "TODO: The single most important insight, max 300 chars.",
  key_highlights = c(
    "TODO: First insight — specific, data-grounded, one sentence",
    "TODO: Second insight",
    "TODO: Third insight"
    # Add up to 10 (soft limit). These appear above the charts in the feed.
  ),

  # ── Provenance ──────────────────────────────────────────────────────────────
  source_url             = "TODO: https://direct-link-to-source-data.gov",
  geo_scope              = "TODO: Global | United States | Europe | etc.",
  time_period            = "TODO: 2020-2024",
  methodology            = paste(
    "TODO: Describe how the data was collected and processed.",
    "Include: sampling method, geographic coverage, time resolution,",
    "any adjustments (seasonal, inflation, PPP), and known gaps."
  ),
  data_collection_method = "TODO: e.g. 'Monthly household survey (CPS) + admin records'",
  source_formats         = c("CSV", "XLSX"),  # TODO: original file formats
  qa_procedure           = "TODO: How you verified data quality.",
  caveats                = paste(
    "TODO: Known limitations. e.g.: 'Figures are preliminary and subject",
    "to revision. Small-population areas have wider confidence intervals.'"
  ),
  citation               = paste(
    "TODO: Preferred citation string. e.g.",
    "'World Bank. GDP Growth Annual %. World Development Indicators, 2024.",
    "https://data.worldbank.org. License: CC-BY-4.0.'"
  ),
  author_affiliation     = "TODO: Your organisation or institution (optional).",
  funding                = "TODO: Funding sources, if any.",
  related_publications   = c("TODO: https://doi.org/... or URL to related paper"),
  further_reading        = c("TODO: https://... related article or report"),
  codebook_url           = "TODO: https://... link to data dictionary (optional)",

  # ── Classification ──────────────────────────────────────────────────────────
  tags        = c("TODO: tag1", "TODO: tag2", "TODO: tag3"),
  # Any strings. Suggested: unemployment | GDP | labor | climate | health | etc.
  license     = "CC-BY-4.0",
  # CC-BY-4.0 | CC-BY-SA-4.0 | CC0 | ODbL | Custom
  # Use CC0 for US government data (public domain).
  visibility  = "public",    # public | unlisted | private
  access_tier = "free",      # free | subscription | private

  # ── Assets ──────────────────────────────────────────────────────────────────
  # assets = list(asset_csv, asset_pdf),

  # ── Submission mode ─────────────────────────────────────────────────────────
  draft = TRUE  # TODO: change to FALSE when ready to submit for moderation
)


# ─────────────────────────────────────────────────────────────────────────────
# STEP 8 — Review the result
# ─────────────────────────────────────────────────────────────────────────────

cat("\n\u2714  Dataset saved!\n")
cat("   ID:            ", result$dataset_id, "\n")
cat("   Status:        ", result$status, "\n")
cat("   Quality score: ", result$quality_score, "/ 100\n")
cat("   URL:           ", result$dataset_url, "\n")

if (length(result$warnings) > 0) {
  cat(sprintf("\n   Advisory warnings (%d):\n", length(result$warnings)))
  for (w in result$warnings) cat("     !", w, "\n")
}

if (length(result$next_actions) > 0) {
  cat("\n   Suggested next actions:\n")
  for (a in result$next_actions) cat("     ->", a, "\n")
}


# ─────────────────────────────────────────────────────────────────────────────
# LIFECYCLE REFERENCE
# ─────────────────────────────────────────────────────────────────────────────

dataset_id <- result$dataset_id

# ── Draft → published ─────────────────────────────────────────────────────────
# dv_publish(dataset_id)            # submit draft for moderation review

# ── Check status ─────────────────────────────────────────────────────────────
# info <- dv_status(dataset_id)
# cat("Status:", info$status, "\n")  # draft|pending_review|published|rejected
# if (!is.null(info$rejection_reason))
#   cat("Rejected:", info$rejection_reason, "\n")

# ── Appeal a rejection ────────────────────────────────────────────────────────
# dv_appeal(dataset_id, "I have corrected the source attribution and added ...")

# ── View engagement metrics ───────────────────────────────────────────────────
# stats <- dv_dashboard(dataset_id)
# cat(sprintf("Views: %d  Downloads: %d  Earnings: $%.2f\n",
#             stats$total_views, stats$total_downloads, stats$creator_earnings))

# ── Update metadata ───────────────────────────────────────────────────────────
# dv_update(dataset_id, analysis = "Updated write-up with 2025 figures.")
# NOTE: changing title, analysis, or source on a PUBLISHED dataset
#       triggers re-moderation (status -> under_review).

# ── Update a single chart ─────────────────────────────────────────────────────
# dv_update_chart(dataset_id, chart_id = "ch_abc123", caption = "Revised.")

# ── Reorder charts ────────────────────────────────────────────────────────────
# dv_reorder_charts(dataset_id, c(2, 1, 3, 4))

# ── Update asset pricing ──────────────────────────────────────────────────────
# dv_update_asset(dataset_id, asset_id = "ast_abc123", price_usd = 4.99)
# dv_update_asset(dataset_id, asset_id = "ast_abc123", access = "free")

# ── Lifecycle transitions ─────────────────────────────────────────────────────
# dv_unpublish(dataset_id)          # published -> draft
# dv_archive(dataset_id)            # published -> archived (reversible)
# dv_unarchive(dataset_id)          # archived -> published
# dv_delete(dataset_id, confirm = TRUE)  # permanent (irreversible after 30 days)
