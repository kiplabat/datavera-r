# datavera_submission_template_v0.6.0.R
# ========================================
# Submission template for the Datavera R package v0.6.0 / schema v2.1.
#
# Copy this file, fill in every section marked TODO, and source it.
# The script validates locally before making any network call.
#
# Install
# -------
#   remotes::install_github("kiplabat/datavera-r")
#
#   # Chart libraries — install what you need:
#   install.packages(c(
#     "vegawidget",   # Vega-Lite declarative charts  ← STRONGLY RECOMMENDED
#     "ggplot2",      # cover image + static chart export (always install)
#     "scales",       # axis formatting for cover images (always install)
#     "maps",         # US/world map polygons for ggplot2 choropleth covers
#     "dplyr",        # data manipulation (always install)
#     "plotly",       # interactive charts — only if you confirm plotly over Vega
#     "htmlwidgets",  # save htmlwidgets as self-contained HTML
#     "leaflet",      # interactive maps
#     "gganimate",    # animated charts → GIF/MP4
#     "tidyr"         # data reshaping
#   ))
#   # D3.js charts are submitted as self-contained HTML files:
#   #   renderer_family = "html_widget", file = "output/my_d3_chart.html"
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
# │ "vega"          │ vegawidget or raw Vega-Lite spec list  ← RECOMMENDED     │
# │ "plotly_html"   │ plot_ly(), ggplotly(), or any plotly figure               │
# │ "html_widget"   │ D3.js, leaflet, Folium, or any self-contained HTML file    │
# │ "image"         │ Saved PNG / JPG / SVG / WebP (ggplot2 ggsave, etc.)      │
# │ "table"         │ Interactive table — must use dv_table() (see Step 4E)    │
# │ "animation"     │ Animated GIF or MP4 (gganimate export)                   │
# │ "narrative"     │ Markdown text panel — methodology, context, story         │
# │ "stream"        │ Live-updating chart from a real-time data source          │
# │ "custom"        │ Anything else — the platform stores it as-is              │
# └─────────────────┴──────────────────────────────────────────────────────────┘
#
# NOTE ON CHART RENDERER — confirm your choice before building charts:
#
#   OPTION 1 (DEFAULT — RECOMMENDED): Vega-Lite via vegawidget
#     renderer_family = "vega"
#     Vega charts are smaller (~5-50 KB vs ~3.8 MB), load faster, render
#     more sharply, and support the full Datavera design system out of the box.
#     Use for: bar, line, area, scatter, dot plot, heatmap, and most standard
#     chart types. This template defaults to Vega examples.
#
#   OPTION 2: Plotly HTML  (only if you need zoom / linked brushing)
#     renderer_family = "plotly_html"
#     Use when interactive drill-down or Plotly-specific chart types are needed.
#     Apply DV_LAYOUT to every figure (see conventions below).
#
#   OPTION 3: D3.js (advanced — full custom control)
#     renderer_family = "html_widget"
#     Build your chart as a self-contained HTML file with D3 inlined.
#     Save with htmlwidgets::saveWidget() or write the file directly.
#     Apply the Datavera CSS tokens (see DV_CSS_TOKENS below) inside the HTML.
#
#   → TODO: confirm which renderer you are using and delete the others.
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


# ── DATAVERA CHART CONVENTIONS (ALL RENDERERS) ───────────────────────────────
#
# These rules apply to every chart — Vega, Plotly, D3, or image.
# The platform enforces them visually; violating them creates inconsistency.
#
# 1. NO title on the plot  — use `label` in dv_chart() instead.
#    The platform renders the label above the chart.
#
# 2. TRANSPARENT background — MANDATORY.
#    paper_bgcolor = "rgba(0,0,0,0)", plot_bgcolor = "rgba(0,0,0,0)" (Plotly)
#    background = "transparent" (Vega config)
#    The platform card supplies the background. Never hard-code a colour.
#
# 3. Legend at the BOTTOM, HORIZONTAL — MANDATORY.
#    Frees horizontal width for the chart area.
#    Plotly: legend(orientation="h", x=0.5, xanchor="center", y=-0.22)
#    Vega:   config.legend = list(orient="bottom", direction="horizontal")
#
# 4. Vertical x-axis tick labels — MANDATORY (set tickangle = -90).
#    Prevents label collisions. Exception: very few x categories (≤4).
#
# 5. Short y-axis labels — max 3-4 words. Abbreviate units.
#    Bad: "Unemployment rate (%)"   Good: "Rate (%)"
#
# 6. Compact y-axis numbers — abbreviate large values. Keep ≤5 tick marks.
#    Bad: 20000, 500000   Good: 20K, 500K  (tickformat = "~s" or ".2s")
#    Fewer y-axis ticks = more horizontal plot area.
#
# 7. Maximise chart width — use width="container" (Vega) with a fixed integer
#    height (e.g. height=340L). Never height="container" — it is unreliable.
#    Compact margins: l=48, r=16, t=16, b=64 (Plotly).
#
# 8. Datavera colour palette — always use these tokens:
#    --coral:  #E8633A   primary series, single-colour charts
#    --amber:  #D4A853   second series
#    --sage:   #4A8C6F   third series
#    --sky:    #4A7FA8   fourth series
#    --ink:    #1A1A1A   axis labels (light mode)
#    --border: #E2DDD8   grid lines
#    Multi-series: c("#E8633A","#D4A853","#4A8C6F","#4A7FA8","#8A6A9E")
#
# The helpers below encode rules 1-7 for Plotly. See DV_VEGA_CONFIG for Vega.
#
# ─────────────────────────────────────────────────────────────────────────────

# ── Datavera Plotly layout defaults ──────────────────────────────────────────
DV_LAYOUT <- list(
  title         = NULL,                       # no title — use dv_chart() label
  paper_bgcolor = "rgba(0,0,0,0)",            # transparent — MANDATORY
  plot_bgcolor  = "rgba(0,0,0,0)",            # transparent — MANDATORY
  legend = list(
    orientation = "h",                        # horizontal — MANDATORY
    x           = 0.5,
    xanchor     = "center",
    y           = -0.25,                      # below x-axis
    yanchor     = "top",
    font        = list(size = 11)
  ),
  margin = list(l = 48, r = 16, t = 16, b = 64)  # b=64 gives legend room
)

# dv_xaxis(): vertical tick labels (rule 4) — always pass to layout()
dv_xaxis <- function(...) {
  modifyList(
    list(tickangle = -90, automargin = TRUE),
    list(...)
  )
}

# dv_yaxis(): compact tick count (rule 6) — abbreviate large values
dv_yaxis <- function(...) {
  modifyList(
    list(automargin = TRUE, nticks = 5),     # ≤5 ticks maximises plot width
    list(...)
  )
}

# ── Datavera Vega-Lite config defaults ────────────────────────────────────────
# Apply as config = modifyList(DV_VEGA_CONFIG, list(...your overrides...))
#
# to_values(): converts a data.frame to the list-of-lists format Vega expects.
# drop = FALSE prevents single-column frames from collapsing to a vector.
to_values <- function(df) {
  lapply(seq_len(nrow(df)), function(i) as.list(df[i, , drop = FALSE]))
}

DV_VEGA_CONFIG <- list(
  background = "transparent",                 # transparent — MANDATORY
  autosize   = list(                          # fit-x: width fills container,
    type     = "fit-x",                       # height is fixed by spec integer
    contains = "padding",
    resize   = TRUE                           # re-renders on container resize
  ),
  view       = list(stroke = "transparent"),
  axis = list(
    labelColor    = "#8A7F76",                # --ink-soft
    titleColor    = "#4A4A4A",                # --ink-mid
    gridColor     = "#E2DDD8",                # --border
    domainColor   = "#E2DDD8",
    tickColor     = "#E2DDD8",
    labelAngle    = -90,                      # vertical x-axis labels — MANDATORY
    labelFont     = "DM Sans",                # platform typeface
    titleFont     = "DM Sans",
    labelFontSize = 12L,
    tickCount     = 5L                        # ≤5 y-axis ticks — MANDATORY
  ),
  legend = list(
    orient        = "bottom",                 # bottom — MANDATORY
    direction     = "horizontal",             # horizontal — MANDATORY
    columns       = 4L,                       # wrap after 4 items; set 2 for
                                              # two-category legends
    labelColor    = "#4A4A4A",
    titleColor    = "#4A4A4A",
    labelFont     = "DM Sans",
    titleFont     = "DM Sans",
    labelFontSize = 12L,
    symbolSize    = 180L,                     # larger symbol — easier to read
    padding       = 10L,
    columnPadding = 18L,
    rowPadding    = 6L
  ),
  mark  = list(tooltip = TRUE),
  range = list(
    category = list(                          # Datavera multi-series palette
      "#E8633A", "#D4A853", "#4A8C6F",
      "#4A7FA8", "#8A6A9E", "#C0392B"
    )
  )
)

# ── Datavera CSS tokens for D3.js / HTML widget charts ───────────────────────
# Paste this <style> block inside your self-contained HTML file so D3 charts
# use the same design tokens as the rest of the platform.
#
# DV_CSS_TOKENS <- "
#   :root {
#     --dv-coral:      #E8633A;
#     --dv-amber:      #D4A853;
#     --dv-sage:       #4A8C6F;
#     --dv-sky:        #4A7FA8;
#     --dv-ink:        #1A1A1A;
#     --dv-ink-mid:    #4A4A4A;
#     --dv-ink-soft:   #8A7F76;
#     --dv-border:     #E2DDD8;
#     --dv-surface:    #F7F5F2;
#   }
#   html, body, svg { background: transparent !important; }
# "


# ── A: Line chart (Vega-Lite — PRIMARY) ──────────────────────────────────────
# Best for: time series, trends over time, comparisons across categories.
# Requires: library(vegawidget)

library(vegawidget)

vega_line <- list(
  `$schema` = "https://vega.github.io/schema/vega-lite/v5.json",
  width     = "container",                    # fills platform card width
  height    = 340L,                           # fixed integer — MANDATORY (not "container")
  mark      = list(
    type        = "line",
    point       = list(filled = TRUE, color = "#E8633A", size = 60L),
    color       = "#E8633A",                  # --coral
    strokeWidth = 2.5,
    tooltip     = TRUE
  ),
  encoding  = list(
    x = list(
      field = "year",
      type  = "ordinal",
      title = "Year",
      axis  = list(
        labelAngle = -90,                     # vertical — MANDATORY
        labelColor = "#8A7F76",
        titleColor = "#4A4A4A"
      )
    ),
    y = list(
      field = "value",
      type  = "quantitative",
      title = "Rate (%)",                     # short label — max 3-4 words
      axis  = list(
        format     = ".1f",
        tickCount  = 5L,                      # ≤5 ticks — MANDATORY
        labelColor = "#8A7F76",
        titleColor = "#4A4A4A"
      )
    ),
    # For multi-series charts: add color encoding here with inline legend.
    # Single-series charts (one colour) do not need color or legend.
    # Example multi-series color encoding:
    # color = list(
    #   field  = "region",
    #   type   = "nominal",
    #   title  = "Region",
    #   legend = list(orient = "bottom", direction = "horizontal", columns = 4L)
    # )
  ),
  data   = list(values = to_values(df)),      # to_values() defined above
  config = DV_VEGA_CONFIG
)

chart_line <- dv_chart(
  viz             = vega_line,                # pass raw list — no as_vegaspec() needed
  order           = 1L,
  label           = "TODO: Trend headline — what does this line show?",
  renderer_family = "vega",
  chart_type      = "line",
  caption         = paste(
    "TODO: Describe the trend. What happened and when? What drove the change?",
    "What should the reader take away? No character limit."
  ),
  notes        = "TODO: Optional technical notes — definitions, caveats, units.",
  aspect_ratio = "16:9"
)


# ── B: Bar chart (Vega-Lite — PRIMARY) ───────────────────────────────────────
# Best for: ranking, comparing values across categories, survey results.

vega_bar <- list(
  `$schema` = "https://vega.github.io/schema/vega-lite/v5.json",
  width     = "container",
  height    = 300L,                           # fixed integer — adjust for row count
  mark      = list(type = "bar", color = "#E8633A",
                   cornerRadiusEnd = 4L,      # subtle rounded bar ends
                   tooltip = TRUE),
  encoding  = list(
    x = list(
      field = "value",
      type  = "quantitative",
      title = "Value (%)",                    # short label
      axis  = list(
        format     = ".1f",
        tickCount  = 5L,                      # ≤5 ticks
        labelColor = "#8A7F76",
        titleColor = "#4A4A4A"
      )
    ),
    y = list(
      field = "region",
      type  = "nominal",
      title = "",
      sort  = "-x"                            # descending by value
    )
    # For multi-series charts: add color encoding with inline legend.
    # Example:
    # , color = list(
    #   field  = "category",
    #   type   = "nominal",
    #   title  = "Category",
    #   legend = list(orient = "bottom", direction = "horizontal", columns = 4L)
    # )
  ),
  data   = list(values = to_values(df)),      # to_values() defined above
  config = DV_VEGA_CONFIG
)

chart_bar <- dv_chart(
  viz             = vega_bar,                 # pass raw list — no as_vegaspec() needed
  order           = 2L,
  label           = "TODO: Bar chart headline",
  renderer_family = "vega",
  chart_type      = "bar",
  caption         = "TODO: What do these bars show? Which values stand out and why?",
  aspect_ratio    = "4:3"
)


# ── A★: Plotly line chart (alternative — use only if zoom/brush needed) ───────
# Only use plotly_html when Vega cannot meet your interactivity requirements.
# Apply DV_LAYOUT to every figure.

# library(plotly)
#
# fig_line <- plot_ly(
#   df, x = ~year, y = ~value, type = "scatter", mode = "lines+markers",
#   line = list(color = "#E8633A", width = 2.5)
# ) |>
#   layout(
#     xaxis = dv_xaxis(title = "Year"),
#     yaxis = dv_yaxis(title = "Rate (%)", tickformat = ".1f"),
#     paper_bgcolor = DV_LAYOUT$paper_bgcolor,
#     plot_bgcolor  = DV_LAYOUT$plot_bgcolor,
#     legend        = DV_LAYOUT$legend,
#     margin        = DV_LAYOUT$margin
#   )
#
# chart_line <- dv_chart(
#   viz             = fig_line,
#   order           = 1L,
#   label           = "TODO: Trend headline",
#   renderer_family = "plotly_html",
#   chart_type      = "line",
#   caption         = "TODO: Caption.",
#   aspect_ratio    = "16:9"
# )


# ── B★: Plotly bar chart (alternative) ────────────────────────────────────────

# fig_bar <- plot_ly(
#   df |> arrange(value), x = ~value, y = ~region,
#   type = "bar", orientation = "h",
#   marker = list(color = "#E8633A")
# ) |>
#   layout(
#     xaxis      = dv_xaxis(title = "Value (%)", tickangle = 0, tickformat = ".1f"),
#     yaxis      = dv_yaxis(title = ""),
#     showlegend = FALSE,
#     paper_bgcolor = DV_LAYOUT$paper_bgcolor,
#     plot_bgcolor  = DV_LAYOUT$plot_bgcolor,
#     margin        = DV_LAYOUT$margin
#   )
#
# chart_bar <- dv_chart(
#   viz             = fig_bar,
#   order           = 2L,
#   label           = "TODO: Bar chart headline",
#   renderer_family = "plotly_html",
#   chart_type      = "bar",
#   caption         = "TODO: Caption.",
#   aspect_ratio    = "4:3"
# )


# ── C: Choropleth map (Vega-Lite — PRIMARY for geographic data) ───────────────
#
# Datavera choropleth maps use Vega-Lite with TopoJSON boundaries fetched from
# the jsdelivr CDN (always permitted by the platform's Content Security Policy).
#
# PROVEN PATTERN — follow these rules exactly:
#
#  1. map_config (not DV_VEGA_CONFIG) — maps use a stripped config with NO
#     autosize. autosize interferes with the projection fitting algorithm.
#
#  2. Single geoshape layer + two inline text layers for labels.
#     Text layers use pre-computed lon/lat centroids passed as inline values —
#     NOT the Vega centroid transform (unreliable on the platform runtime).
#
#  3. Inline data key must be named "id" and match the TopoJSON feature id.
#     For US states (us-atlas@3):  zero-padded 2-digit FIPS strings ("01","06")
#     For world countries:         ISO 3166-1 numeric strings ("036","840")
#
#  4. default = list(field = NULL, ...) IS valid — restores on lookup miss.
#
#  5. height is a fixed integer (380L for maps). width = "container".
#     projection = list(type = "albersUsa") is at the TOP-LEVEL spec, not inside
#     a layer.
#
# TopoJSON sources (all on cdn.jsdelivr.net — CSP-safe):
#   US states (unprojected):  "https://cdn.jsdelivr.net/npm/us-atlas@3/states-10m.json"
#   US counties:              "https://cdn.jsdelivr.net/npm/us-atlas@3/counties-10m.json"
#   World countries:          "https://cdn.jsdelivr.net/npm/world-atlas@2/countries-110m.json"
#
# Projection options:
#   albersUsa    — US states + AK/HI insets (use with us-atlas)
#   naturalEarth1 — world maps (use with world-atlas)
#   mercator, equirectangular, orthographic — alternatives
#
# ─────────────────────────────────────────────────────────────────────────────

# ── map_config: stripped Vega config for choropleth specs ────────────────────
# Use this instead of DV_VEGA_CONFIG for every geoshape/map chart.
map_config <- list(
  background = "transparent",          # transparent — MANDATORY
  view       = list(stroke = "transparent")
  # NO autosize — omitting it is mandatory for maps
)


# ── Pre-computed state centroids (geographic lon/lat) ─────────────────────────
# Used as inline values in the text label layers.
# Covers all 50 US states + DC. Filter to your subset before use.
#
# HOW TO USE:
#   df_labels <- merge(df_centroids_us, your_df[, c("abbr","value")], by = "abbr")
#   df_labels$label <- sprintf("%.1f", df_labels$value)
#   # Then pass to_values(df_labels) in the text layer (see below)
#
# For world maps: build a similar table with ISO alpha-2 codes + lon/lat.

df_centroids_us <- data.frame(
  abbr = c(
    "AL","AK","AZ","AR","CA","CO","CT","DE","FL","GA","HI","ID",
    "IL","IN","IA","KS","KY","LA","ME","MD","MA","MI","MN","MS",
    "MO","MT","NE","NV","NH","NJ","NM","NY","NC","ND","OH","OK",
    "OR","PA","RI","SC","SD","TN","TX","UT","VT","VA","WA","WV",
    "WI","WY","DC"
  ),
  lon = c(
    -86.7,-153.4,-111.6,-92.4,-119.4,-105.5,-72.7,-75.5,-81.5,-83.4,
    -157.5,-114.5,-89.2,-86.1,-93.5,-98.4,-84.3,-92.0,-69.2,-76.6,
    -71.8,-84.5,-94.3,-89.7,-92.5,-110.5,-99.9,-116.8,-71.6,-74.5,
    -106.1,-75.5,-79.4,-100.5,-82.8,-97.5,-120.5,-77.2,-71.5,-80.9,
    -100.2,-86.4,-99.3,-111.1,-72.7,-78.5,-120.5,-80.6,-89.8,-107.6,-77.0
  ),
  lat = c(
    32.8,64.2,34.3,34.9,37.2,39.0,41.6,39.0,27.8,32.7,
    20.3,44.4,40.0,40.3,42.1,38.5,37.5,31.2,45.4,39.1,
    42.3,44.3,46.4,32.7,38.4,47.0,41.5,39.5,43.7,40.1,
    34.4,43.0,35.6,47.4,40.4,35.5,44.0,40.9,41.7,33.9,
    44.4,35.9,31.5,39.3,44.0,37.5,47.5,38.6,44.5,43.0,38.9
  ),
  stringsAsFactors = FALSE
)

# ── Build label data: merge centroids with your values ───────────────────────
# TODO: replace df[, c("abbr","value")] with your actual data columns
# The "abbr" column must match the abbr values in df_centroids_us.
# The "id" column must match the FIPS code used in the TopoJSON lookup.

df_map <- df_states_example  # TODO: your state-level data frame

# Rename your FIPS column to "id" so lookup key = "id" (required)
# names(df_map)[names(df_map) == "fips"] <- "id"

df_labels_map <- merge(df_centroids_us, df_map[, c("abbr","value")], by = "abbr")
df_labels_map$label <- sprintf("%.1f", df_labels_map$value)


# ── Choropleth spec — US states ───────────────────────────────────────────────

US_TOPO <- "https://cdn.jsdelivr.net/npm/us-atlas@3/states-10m.json"

spec_map <- list(
  `$schema`  = "https://vega.github.io/schema/vega-lite/v5.json",
  width      = "container",
  height     = 380L,                            # fixed integer — MANDATORY
  projection = list(type = "albersUsa"),        # at top level, not inside layer

  layer = list(

    # ── Layer 1: Choropleth fill ────────────────────────────────────────────
    list(
      data = list(
        url    = US_TOPO,
        format = list(type = "topojson", feature = "states")
      ),
      transform = list(list(
        lookup = "id",                           # TopoJSON geometry id field
        from   = list(
          data   = list(values = to_values(
            df_map[, c("id","value")]           # TODO: your id + measure columns
          )),
          key    = "id",                         # must match field name above
          fields = list("value")                 # TODO: your measure field(s)
        ),
        default = list(value = NULL)             # states with no data → null
      )),
      mark = list(
        type        = "geoshape",
        stroke      = "rgba(255,255,255,0.4)",  # white state borders
        strokeWidth = 0.5
      ),
      encoding = list(
        color = list(
          field = "value", type = "quantitative",
          title = "TODO: Legend title, e.g. 'Rate (%)'",
          scale = list(
            scheme = "oranges",                  # oranges|reds|blues|purples|greens
            domain = list(0, 100)                # TODO: set your min/max
          ),
          condition = list(
            test  = "datum.value === null",
            value = "#D1D5DB"                    # grey fill for missing states
          ),
          legend = list(
            orient            = "bottom",
            direction         = "horizontal",
            gradientLength    = 300L,
            gradientThickness = 14L,
            labelFont         = "DM Sans",
            titleFont         = "DM Sans",
            labelColor        = "#4A4A4A",
            titleColor        = "#4A4A4A"
          )
        ),
        tooltip = list(
          list(field = "value", title = "TODO: Tooltip label", format = ".1f")
        )
      )
    ),

    # ── Layer 2: State abbreviation labels (bold, upper) ────────────────────
    # Positioned at pre-computed centroids — NO centroid transform used.
    list(
      data = list(values = to_values(df_labels_map)),
      mark = list(
        type       = "text",
        font       = "DM Sans",
        fontSize   = 6.5,
        fontWeight = "bold",
        color      = "#1A1A1A",
        dy         = -5L,                        # shift up: above the value
        opacity    = 0.85
      ),
      encoding = list(
        longitude = list(field = "lon",  type = "quantitative"),
        latitude  = list(field = "lat",  type = "quantitative"),
        text      = list(field = "abbr", type = "nominal")
      )
    ),

    # ── Layer 3: Value labels (normal weight, lower) ─────────────────────────
    list(
      data = list(values = to_values(df_labels_map)),
      mark = list(
        type     = "text",
        font     = "DM Sans",
        fontSize = 6L,
        color    = "#1A1A1A",
        dy       = 6L,                           # shift down: below the abbr
        opacity  = 0.75
      ),
      encoding = list(
        longitude = list(field = "lon",   type = "quantitative"),
        latitude  = list(field = "lat",   type = "quantitative"),
        text      = list(field = "label", type = "nominal")  # "13.2", "7.8", …
      )
    )
  ),

  config = map_config                            # NOT DV_VEGA_CONFIG
)

# Append to the spec AFTER building it — this is the cleanest pattern
# when adding label layers to an already-defined spec:
#   spec_map$layer[[2]] <- list(...)
#   spec_map$layer[[3]] <- list(...)

chart_map <- dv_chart(
  viz             = spec_map,
  order           = 1L,
  label           = "TODO: Map headline — what does the colour show?",
  renderer_family = "vega",
  chart_type      = "choropleth",
  caption         = paste(
    "TODO: What geographic pattern stands out? Name the highest and lowest states.",
    "What structural factors explain the pattern? 2-4 sentences."
  ),
  aspect_ratio    = "16:9"
)


# ── World map variant (swap TopoJSON and projection) ──────────────────────────
# For a world choropleth, replace the spec above with:
#
# WORLD_TOPO <- "https://cdn.jsdelivr.net/npm/world-atlas@2/countries-110m.json"
#
# spec_world_map <- list(
#   `$schema`  = "https://vega.github.io/schema/vega-lite/v5.json",
#   width      = "container",
#   height     = 380L,
#   projection = list(type = "naturalEarth1"),   # ← naturalEarth1 for world maps
#   layer = list(
#     list(
#       data = list(url = WORLD_TOPO,
#                   format = list(type = "topojson", feature = "countries")),
#       transform = list(list(
#         lookup  = "id",
#         from    = list(
#           data   = list(values = to_values(df_world[, c("id","value")])),
#           key    = "id",                       # ISO 3166-1 numeric string, e.g. "840"
#           fields = list("value")
#         ),
#         default = list(value = NULL)
#       )),
#       mark     = list(type = "geoshape",
#                       stroke = "rgba(255,255,255,0.18)", strokeWidth = 0.3),
#       encoding = list(
#         color = list(
#           field = "value", type = "quantitative",
#           scale = list(scheme = "oranges", domain = list(0, 100)),
#           legend = list(orient = "bottom", direction = "horizontal",
#                         gradientLength = 300L, gradientThickness = 14L,
#                         labelFont = "DM Sans", titleFont = "DM Sans",
#                         labelColor = "#4A4A4A", titleColor = "#4A4A4A")
#         ),
#         tooltip = list(list(field = "value", format = ".1f"))
#       )
#     )
#     # No label layers for world maps — too many countries, too small
#   ),
#   config = map_config
# )


# ── C: ggplot2 via ggplotly ───────────────────────────────────────────────────
# Best for: publication-quality charts that you also want interactive.
# Uncomment if using ggplot2.

# library(ggplot2)
# p <- ggplot(df, aes(x = year, y = value, colour = region)) +
#   geom_line(linewidth = 1.2) +
#   geom_point(size = 3) +
#   labs(
#     x      = "Year",
#     y      = "Rate (%)",      # short label; no title — label goes in dv_chart()
#     colour = "Region"
#   ) +
#   scale_x_continuous(labels = scales::label_number()) +
#   scale_y_continuous(labels = scales::label_number(suffix = "%")) +
#   theme_minimal(base_size = 14) +
#   scale_colour_manual(values = c(
#     "#E8633A", "#D4A853", "#4A8C6F", "#4A7FA8"  # coral, amber, sage, sky
#   )) +
#   theme(legend.position = "bottom")  # legend at the bottom
#
# fig_ggplotly <- ggplotly(p) |>
#   layout(
#     paper_bgcolor = "rgba(0,0,0,0)",
#     plot_bgcolor  = "rgba(0,0,0,0)",
#     legend        = DV_LAYOUT$legend,
#     margin        = DV_LAYOUT$margin
#   )
#
# chart_ggplotly <- dv_chart(
#   viz             = fig_ggplotly,
#   order           = 5L,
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
#   order         = 6L,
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


# ── E: Interactive data table (DT) ───────────────────────────────────────────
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
#
# ── DT STYLING HELPER ─────────────────────────────────────────────────────────
# When submitting DT htmlwidgets directly (instead of dv_table()), inject the
# CSS below so the table uses Datavera design tokens and hides ugly scrollbars.
#
# Usage:
#   dt_widget <- DT::datatable(df, ...) |>
#     datavera_dt_style()
#   htmlwidgets::saveWidget(dt_widget, "output/table.html", selfcontained = TRUE)
#   chart_table <- dv_chart(viz = "output/table.html", renderer_family = "table", ...)
#
# ─────────────────────────────────────────────────────────────────────────────

datavera_dt_style <- function(dt_widget) {
  # Datavera design tokens — must stay in sync with globals.css
  css <- "
    /* ── Datavera DT table styles ───────────────────────────────────────── */
    :root {
      --dv-bg:          #0E0804;
      --dv-surface:     #1A1008;
      --dv-elevated:    #2C1C0E;
      --dv-border:      rgba(255,92,58,0.14);
      --dv-border-mid:  rgba(255,92,58,0.24);
      --dv-ink:         #FFF0E6;
      --dv-ink-mid:     #D4B8A0;
      --dv-ink-soft:    #8A6A55;
      --dv-coral:       #FF5C3A;
      --dv-amber:       #FFAB40;
    }

    html, body {
      background: transparent !important;
      color: var(--dv-ink);
      font-family: system-ui, -apple-system, sans-serif;
      font-size: 13px;
      margin: 0;
      padding: 0;
    }

    /* Hide all native scrollbars — the platform iframe handles scrolling */
    ::-webkit-scrollbar { display: none; }
    * { scrollbar-width: none; -ms-overflow-style: none; }

    /* ── DataTables wrapper ─────────────────────────────────────────────── */
    .dataTables_wrapper {
      padding: 12px;
      color: var(--dv-ink);
    }

    /* ── Table chrome ───────────────────────────────────────────────────── */
    table.dataTable {
      border-collapse: collapse;
      width: 100% !important;
      background: transparent;
      color: var(--dv-ink);
    }

    /* Header */
    table.dataTable thead th,
    table.dataTable thead td {
      background: var(--dv-elevated);
      color: var(--dv-ink-mid);
      border-bottom: 1px solid var(--dv-border-mid);
      padding: 8px 12px;
      font-size: 11px;
      font-weight: 600;
      letter-spacing: 0.04em;
      text-transform: uppercase;
      white-space: nowrap;
    }

    /* Sort arrows */
    table.dataTable thead .sorting:after,
    table.dataTable thead .sorting_asc:after,
    table.dataTable thead .sorting_desc:after {
      color: var(--dv-coral);
      opacity: 0.7;
    }
    table.dataTable thead .sorting_asc:after  { opacity: 1; }
    table.dataTable thead .sorting_desc:after { opacity: 1; }

    /* Body rows */
    table.dataTable tbody tr {
      background: transparent;
      border-bottom: 1px solid var(--dv-border);
    }
    table.dataTable tbody tr:last-child {
      border-bottom: none;
    }
    table.dataTable tbody tr.odd  { background: rgba(255,92,58,0.03); }
    table.dataTable tbody tr.even { background: transparent; }
    table.dataTable tbody tr:hover {
      background: var(--dv-elevated) !important;
    }

    table.dataTable tbody td {
      padding: 7px 12px;
      color: var(--dv-ink);
      border: none;
      vertical-align: middle;
    }

    /* ── Controls row (search + info) ───────────────────────────────────── */
    .dataTables_filter label,
    .dataTables_length label,
    .dataTables_info {
      color: var(--dv-ink-soft);
      font-size: 12px;
    }

    .dataTables_filter input {
      background: var(--dv-elevated);
      border: 1px solid var(--dv-border-mid);
      border-radius: 6px;
      color: var(--dv-ink);
      padding: 4px 8px;
      outline: none;
      font-size: 12px;
    }
    .dataTables_filter input:focus {
      border-color: var(--dv-coral);
    }

    .dataTables_length select {
      background: var(--dv-elevated);
      border: 1px solid var(--dv-border-mid);
      border-radius: 6px;
      color: var(--dv-ink);
      padding: 2px 6px;
      font-size: 12px;
    }

    /* ── Pagination ─────────────────────────────────────────────────────── */
    .dataTables_paginate {
      margin-top: 8px;
    }
    .dataTables_paginate .paginate_button {
      background: transparent;
      border: 1px solid var(--dv-border);
      border-radius: 6px;
      color: var(--dv-ink-mid) !important;
      padding: 3px 8px;
      margin: 0 2px;
      font-size: 12px;
      cursor: pointer;
      display: inline-block;
    }
    .dataTables_paginate .paginate_button:hover {
      background: var(--dv-elevated) !important;
      border-color: var(--dv-border-mid);
      color: var(--dv-ink) !important;
    }
    .dataTables_paginate .paginate_button.current,
    .dataTables_paginate .paginate_button.current:hover {
      background: var(--dv-coral) !important;
      border-color: var(--dv-coral);
      color: #fff !important;
      font-weight: 600;
    }
    .dataTables_paginate .paginate_button.disabled,
    .dataTables_paginate .paginate_button.disabled:hover {
      opacity: 0.35;
      cursor: default;
    }
  "

  dt_widget |>
    DT::formatStyle(columns = names(dt_widget$x$data), color = "#FFF0E6") |>
    htmlwidgets::prependContent(
      htmltools::tags$style(css)
    )
}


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
# STEP 5 — Build cover image  (strongly recommended — +5 quality score)
#
# The cover image is the OG image shown when this dataset is shared on
# WhatsApp, Twitter/X, Slack, iMessage, and LinkedIn, and displayed as the
# hero image on the dataset card before the first chart renders.
#
# Rules (apply to ALL cover types):
#   • Mirror chart 1 — the cover previews the key insight of the first chart.
#   • Aspect ratio: 16:9 → width=12, height=6.3 in at 150 dpi (1800×1013 px).
#                   4:3  → width=12, height=9.0 in at 150 dpi.
#   • Background = "#F7F5F2" (DV_SURFACE) — solid, not transparent.
#     OG images require a solid background. This is the ONE exception to the
#     platform transparency rule.
#   • Use the Datavera palette (DV_CORAL, DV_AMBER, DV_SAGE, DV_SKY).
#   • Save to tempdir() — no hardcoded paths.
#   • Font: "sans" (always available, no install) in ggplot2 base theme.
#
# → TODO: choose PATH A (chart cover) or PATH B (map cover) and delete the other.
# ─────────────────────────────────────────────────────────────────────────────

# Shared palette constants (used by both cover paths)
DV_SURFACE  <- "#F7F5F2"
DV_BORDER   <- "#E2DDD8"
DV_INK      <- "#1A1A1A"
DV_INK_MID  <- "#4A4A4A"
DV_INK_SOFT <- "#8A7F76"
DV_CORAL    <- "#E8633A"
DV_AMBER    <- "#D4A853"
DV_SAGE     <- "#4A8C6F"
DV_SKY      <- "#4A7FA8"

library(ggplot2)
library(scales)

cover_dir  <- file.path(tempdir(), "datavera_covers")
dir.create(cover_dir, showWarnings = FALSE, recursive = TRUE)
cover_path <- file.path(cover_dir, "cover.png")   # TODO: rename descriptively


# ════════════════════════════════════════════════════════════════════════════
# PATH A — Chart cover (bar, line, scatter, dot plot, etc.)
# Use when chart 1 is NOT a map.
# ════════════════════════════════════════════════════════════════════════════

p_cover <- ggplot(df |> arrange(desc(value)),
                  aes(x = reorder(region, value), y = value, fill = region)) +
  geom_col(width = 0.65, show.legend = FALSE) +
  geom_text(
    aes(label = paste0(value, "%")),
    hjust = -0.1, size = 3.5, colour = DV_INK_MID, family = "sans"
  ) +
  scale_fill_manual(values = rep(c(DV_CORAL, DV_AMBER, DV_SAGE, DV_SKY),
                                 length.out = nrow(df))) +
  scale_y_continuous(
    expand = expansion(mult = c(0, 0.15)),
    labels = label_number(suffix = "%")
  ) +
  coord_flip() +
  labs(
    title    = "TODO: Cover title — mirrors dataset title",
    subtitle = "TODO: Subtitle — mirrors dataset subtitle",
    x        = NULL,
    y        = "TODO: Short axis label",
    caption  = "Source: TODO · datavera.io"
  ) +
  theme_minimal(base_size = 13, base_family = "sans") +
  theme(
    plot.background    = element_rect(fill = DV_SURFACE, colour = NA),
    panel.background   = element_rect(fill = DV_SURFACE, colour = NA),
    panel.grid.major.y = element_blank(),
    panel.grid.major.x = element_line(colour = DV_BORDER, linewidth = 0.4),
    panel.grid.minor   = element_blank(),
    axis.text          = element_text(colour = DV_INK_SOFT, size = 11),
    axis.title.x       = element_text(colour = DV_INK_MID, size = 11,
                                      margin = margin(t = 6)),
    plot.title         = element_text(colour = DV_INK, size = 16, face = "bold",
                                      margin = margin(b = 4)),
    plot.subtitle      = element_text(colour = DV_INK_SOFT, size = 12,
                                      margin = margin(b = 14)),
    plot.caption       = element_text(colour = DV_INK_SOFT, size = 9,
                                      margin = margin(t = 8)),
    plot.margin        = margin(20, 28, 16, 20)
  )

ggsave(cover_path, plot = p_cover, width = 12, height = 6.3,
       dpi = 150, bg = DV_SURFACE)
cat("Cover image saved to:", cover_path, "\n")


# ════════════════════════════════════════════════════════════════════════════
# PATH B — Map cover (choropleth)
# Use when chart 1 IS a choropleth map. Produces a ggplot2 static US map
# coloured by the same measure as chart 1, with state abbreviation + value
# labels. Mirrors the Vega choropleth exactly so the cover and in-feed map
# tell the same story.
#
# Requires: library(maps)   — install.packages("maps")
# ════════════════════════════════════════════════════════════════════════════

# library(maps)
#
# # Pull CONUS polygon data and join your values
# us_map      <- map_data("state")               # lower-48 state polygons
# df_map_join <- your_df |>                      # TODO: your state data frame
#   mutate(region = tolower(state)) |>           # maps pkg uses lowercase state names
#   select(region, value)                        # TODO: your measure column
# map_joined  <- left_join(us_map, df_map_join, by = "region")
#
# # Label data: use df_centroids_us (defined in the map chart section above).
# # Filter out AK, HI, DC — maps::map_data("state") is CONUS only.
# df_lab_cover <- df_labels_map |>               # TODO: built in the map chart section
#   filter(!abbr %in% c("AK", "HI", "DC"))
#
# p_cover <- ggplot() +
#   # Choropleth fill — use the same colour scheme as your Vega spec
#   geom_map(
#     data = map_joined, map = us_map,
#     aes(map_id = region, fill = value),
#     colour = "white", linewidth = 0.3
#   ) +
#   expand_limits(x = us_map$long, y = us_map$lat) +
#   scale_fill_gradientn(
#     colours = c("#FFF3E0","#FFCC80","#FF9800","#E65100","#BF360C"),  # oranges
#     # TODO: match these stops to your Vega scale domain
#     values  = scales::rescale(c(0, 30, 50, 70, 100)),               # TODO: your range
#     limits  = c(0, 100),                                             # TODO: your min/max
#     name    = "TODO: Legend label",
#     guide   = guide_colourbar(
#       direction      = "horizontal",
#       barwidth       = unit(120, "pt"),
#       barheight      = unit(7, "pt"),
#       title.position = "top",
#       title.hjust    = 0.5,
#       label.theme    = element_text(size = 7, colour = DV_INK_MID, family = "sans"),
#       title.theme    = element_text(size = 8, colour = DV_INK_MID, family = "sans")
#     )
#   ) +
#   # State abbreviation labels (bold, above centroid)
#   geom_text(
#     data = df_lab_cover,
#     aes(x = lon, y = lat, label = abbr),
#     size = 1.9, fontface = "bold", colour = "#1A1A1A",
#     family = "sans", nudge_y = 0.45, alpha = 0.9
#   ) +
#   # Value labels (normal weight, below abbr)
#   geom_text(
#     data = df_lab_cover,
#     aes(x = lon, y = lat, label = paste0(label, "%")),  # label = "13.2" etc.
#     size = 1.65, colour = "#1A1A1A",
#     family = "sans", nudge_y = -0.45, alpha = 0.75
#   ) +
#   coord_map("albers", lat0 = 29.5, lat1 = 45.5) +      # Albers equal-area projection
#   labs(
#     title    = "TODO: Cover title — mirrors dataset title",
#     subtitle = "TODO: Key insight sentence — e.g. highest vs lowest state",
#     caption  = "Source: TODO · datavera.io"
#   ) +
#   theme_void(base_family = "sans") +
#   theme(
#     plot.background = element_rect(fill = DV_SURFACE, colour = NA),
#     panel.background= element_rect(fill = DV_SURFACE, colour = NA),
#     plot.title      = element_text(colour = DV_INK, size = 16, face = "bold",
#                                    margin = margin(b = 4, l = 4), hjust = 0),
#     plot.subtitle   = element_text(colour = DV_INK_SOFT, size = 10,
#                                    margin = margin(b = 10, l = 4), hjust = 0),
#     plot.caption    = element_text(colour = DV_INK_SOFT, size = 8,
#                                    margin = margin(t = 6, r = 4), hjust = 1),
#     plot.margin     = margin(16, 20, 12, 16),
#     legend.position = "bottom",
#     legend.margin   = margin(t = 4)
#   )
#
# ggsave(cover_path, plot = p_cover, width = 12, height = 6.3,
#        dpi = 150, bg = DV_SURFACE)
# cat("Cover image (map) saved to:", cover_path, "\n")


# ─────────────────────────────────────────────────────────────────────────────
# STEP 6 — Build downloadable assets  (optional)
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
# STEP 7 — Validate locally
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
  # NOTE: table_summary is REQUIRED — every dataset must include at least one
  # dv_table() so readers can explore the underlying data in the feed card.
  charts   = list(chart_line, chart_bar, table_summary, narrative_context),
  # assets = list(asset_csv, asset_pdf),  # uncomment if you built assets
  analysis = "TODO: Your analysis write-up. Adds +20 to quality score.",
  raise_on_error = TRUE
)


# ─────────────────────────────────────────────────────────────────────────────
# STEP 8 — Submit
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
  # table_summary MUST be in this list — every dataset requires a data table.
  charts  = list(chart_line, chart_bar, table_summary, narrative_context),

  # ── Recommended  (+quality score, +discoverability) ─────────────────────────
  subtitle       = "TODO: One-line elaboration below the title.",
  cover_image    = cover_path,               # OG image for social sharing (+5 score)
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
  draft = TRUE   # DEFAULT: always start as draft. Review at datavera.io/account
                 # then call dv_publish(result$dataset_id) when ready.
)


# ─────────────────────────────────────────────────────────────────────────────
# STEP 9 — Review the result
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
