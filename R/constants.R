# ── datavera/R/constants.R ────────────────────────────────────────────────────
# Schema-level constants — single source of truth (schema v2.1).
#
# Schema v2.1 changes (Wave 1A/1B/1C)
# -------------------------------------
# - .DV_SUGGESTED_TAGS replaces .DV_VALID_TAGS (kept for back-compat)
#   Any string now accepted as tag; suggested tags listed for guidance
# - .DV_VALID_RENDERER_FAMILIES added — required per chart (binding contract)
# - .DV_VALID_CHART_TYPES expanded to 30+ known types (advisory only)
# - .DV_VALID_ACCESS_TIERS added — free | subscription | private
# - .DV_VALID_CURRENCIES expanded globally
# - Soft limits added: warnings generated but submission not blocked
# - Hard limits raised for most text fields
# - .DV_MAX_CHARTS raised to 50 (hard); soft ideal is .DV_SOFT_IDEAL_CHARTS
# - .DV_MAX_TAGS raised to 50 (hard); soft limit is .DV_SOFT_MAX_TAGS
# ─────────────────────────────────────────────────────────────────────────────

# ── Category tags (open taxonomy) ─────────────────────────────────────────────
# Any string is accepted as a tag. Suggested tags improve discoverability.

.DV_SUGGESTED_TAGS <- c(
  "Economy", "Climate", "Health", "Tech", "Society",
  "Maps", "Science", "Sport", "Culture", "Education",
  "Environment", "Politics", "Demographics", "Finance",
  "Infrastructure", "Agriculture", "Energy", "Trade"
)

# Backward compatibility alias — kept so existing code does not break
.DV_VALID_TAGS <- .DV_SUGGESTED_TAGS

# ── Renderer families (required per chart — binding rendering contract) ────────

.DV_VALID_RENDERER_FAMILIES <- c(
  "vega",         # Vega / Vega-Lite spec in data_ref$spec
  "plotly_html",  # Plotly HTML widget (uploaded file)
  "image",        # Static image — PNG, JPG, GIF, WebP, SVG
  "table",        # Tabular data in data_ref$rows / data_ref$columns
  "html_widget",  # Self-contained HTML widget (sandboxed iframe)
  "animation",    # Animated GIF or MP4
  "narrative",    # Inline Markdown in data_ref$body
  "stream",       # Live data source via stream_config
  "custom"        # Caller-specified rendering
)

# ── Chart / content types (advisory — any string accepted) ───────────────────

.DV_VALID_CHART_TYPES <- c(
  # Standard charts
  "bar", "line", "scatter", "area", "pie", "donut",
  "histogram", "box_plot", "heatmap", "treemap", "sunburst",
  "funnel", "waterfall", "bullet", "gantt", "candlestick",
  "radar", "sankey", "chord", "network",
  # Specialised
  "slope", "dot_plot", "lollipop", "ridge", "bump",
  # Geographic
  "map", "choropleth", "bubble_map", "flow_map",
  # Tabular / text
  "table", "narrative",
  # Media
  "image", "animation",
  # Live data
  "live_snapshot", "stream",
  # Catch-all
  "custom"
)

# ── Access tiers (dataset-level) ──────────────────────────────────────────────

.DV_VALID_ACCESS_TIERS <- c("free", "subscription", "private")

# ── Licensing ─────────────────────────────────────────────────────────────────

.DV_VALID_LICENSES <- c(
  "CC-BY-4.0", "CC-BY-SA-4.0", "CC0", "ODbL", "Custom"
)

# ── Visibility ────────────────────────────────────────────────────────────────

.DV_VALID_VISIBILITY <- c("public", "unlisted", "private")

# ── Asset types ───────────────────────────────────────────────────────────────

.DV_VALID_ASSET_TYPES <- c(
  "raw_data", "analysis", "viz_bundle", "viz_single", "full_package", "custom"
)

# ── Access control ────────────────────────────────────────────────────────────

.DV_VALID_ACCESS <- c("free", "attribution", "paid", "restricted")

# ── Currencies (global) ───────────────────────────────────────────────────────

.DV_VALID_CURRENCIES <- c(
  "USD", "EUR", "GBP", "KES",
  "JPY", "AUD", "CAD", "CHF", "CNY", "INR", "BRL", "ZAR"
)

# ── Table styles ──────────────────────────────────────────────────────────────

.DV_VALID_TABLE_STYLES <- c(
  "default", "minimal", "striped", "compact", "branded"
)

# ── Image formats ─────────────────────────────────────────────────────────────

.DV_VALID_IMAGE_FORMATS <- c(
  "png", "jpeg", "jpg", "svg", "webp", "pdf", "gif"
)

# ── Animation formats ─────────────────────────────────────────────────────────

.DV_VALID_ANIM_FORMATS <- c("html", "gif", "mp4", "webm")

# ── Narrative layouts ─────────────────────────────────────────────────────────

.DV_VALID_NARRATIVE_LAYOUTS <- c(
  "text-only", "text-image-right", "text-image-left", "full-width"
)

# ── Map base-layer providers ───────────────────────────────────────────────────

.DV_VALID_MAP_PROVIDERS <- c(
  "openstreetmap", "carto-light", "carto-dark", "stamen-toner",
  "esri-world", "mapbox-streets", "mapbox-satellite", "custom"
)

# ── Table column types ────────────────────────────────────────────────────────

.DV_VALID_COL_TYPES <- c(
  "text", "number", "integer", "percent", "currency",
  "date", "datetime", "boolean", "badge", "sparkline"
)

# ── Aspect ratios ─────────────────────────────────────────────────────────────
# Known values; unknown values accepted with a warning

.DV_VALID_ASPECT_RATIOS <- c(
  "16:9",  # landscape standard — default for most charts
  "4:3",   # landscape compact — tables, dense charts
  "1:1",   # square — scatter, bubble
  "3:4",   # portrait — ranked lists, long tables
  "9:16",  # full portrait — stories format
  "auto",  # chart controls its own height
  "free"   # NEW in v2.1 — chart controls own dimensions
)

# ── Hard field length limits (block submission if exceeded) ───────────────────

.DV_MAX_TITLE_CHARS       <- 300L    # was 100 in v1.5
.DV_MAX_SUBTITLE_CHARS    <- 300L    # was 200
.DV_MAX_SUMMARY_CHARS     <- 2000L   # was 400
.DV_MAX_ANALYSIS_CHARS    <- 50000L  # was 5000
.DV_MAX_LABEL_CHARS       <- 200L    # was 60
.DV_MAX_CHART_NOTES_CHARS <- 10000L  # was 2000
.DV_MAX_ALT_TEXT_CHARS    <- 200L
.DV_MAX_NARRATIVE_CHARS   <- 10000L
.DV_MAX_APPEAL_CHARS      <- 2000L
.DV_MIN_APPEAL_CHARS      <- 10L

# ── Soft field length limits (generate warnings, do not block) ────────────────

.DV_SOFT_MAX_TITLE_CHARS    <- 100L
.DV_SOFT_MAX_SUBTITLE_CHARS <- 200L
.DV_SOFT_MAX_SUMMARY_CHARS  <- 400L
.DV_SOFT_MAX_ANALYSIS_CHARS <- 5000L
.DV_SOFT_MAX_LABEL_CHARS    <- 80L
.DV_SOFT_MAX_KEY_HIGHLIGHTS <- 10L   # was 7
.DV_SOFT_MAX_HIGHLIGHT_CHARS <- 200L  # was 150
.DV_SOFT_MAX_TAGS           <- 20L   # was 8
.DV_SOFT_IDEAL_CHARTS       <- 12L   # was hard max 12, now soft ideal

# ── Hard count limits ─────────────────────────────────────────────────────────

.DV_MAX_CHARTS <- 50L    # was 12; soft ideal is .DV_SOFT_IDEAL_CHARTS
.DV_MAX_TAGS   <- 50L    # was 8; soft limit is .DV_SOFT_MAX_TAGS
.DV_MAX_COLS   <- 50L

# ── File size limits ──────────────────────────────────────────────────────────

.DV_MAX_CHART_MB       <- 25
.DV_MAX_ASSET_MB       <- 100
.DV_MAX_IMAGE_MB       <- 10
.DV_MAX_ANIM_MB        <- 50
.DV_MAX_COVER_IMAGE_MB <- 5

# ── API ───────────────────────────────────────────────────────────────────────

.DV_API_BASE_URL       <- "https://datavera-api.onrender.com/v1"
.DV_API_KEY_PREFIX     <- "dv_sk_"
.DV_API_KEY_MIN_LENGTH <- 20L
.DV_SCHEMA_VERSION     <- "2.1"

# ── Stream protocols ──────────────────────────────────────────────────────────

.DV_VALID_STREAM_PROTOCOLS <- c("rest_poll", "websocket", "sse")
.DV_VALID_STREAM_AUTH      <- c("none", "api_key", "bearer", "basic")

.DV_MAX_SNAPSHOT_ROWS   <- 100000L
.DV_MAX_STREAM_FREQ_S   <- 86400L
.DV_MIN_STREAM_FREQ_S   <- 5L
.DV_MAX_TRANSFORM_CHARS <- 5000L

# ── Known curated live data sources ──────────────────────────────────────────

.DV_KNOWN_SOURCES <- list(
  list(id="open_meteo",    name="Open-Meteo Weather",      category="Climate",
       url="https://api.open-meteo.com/v1/forecast",
       protocol="rest_poll", auth="none",    frequency_s=900L,
       description="Free weather forecast. No API key. Worldwide coverage."),
  list(id="waqi_air_quality", name="World Air Quality Index", category="Climate",
       url="https://api.waqi.info/feed/",
       protocol="rest_poll", auth="api_key", frequency_s=1800L,
       description="Real-time PM2.5, PM10, AQI worldwide. Free tier with key from aqicn.org."),
  list(id="world_bank",    name="World Bank Open Data",    category="Economy",
       url="https://api.worldbank.org/v2/country/all/indicator/",
       protocol="rest_poll", auth="none",    frequency_s=86400L,
       description="GDP, inflation, population and 1,600+ indicators. No auth required."),
  list(id="coindesk_btc",  name="CoinDesk Bitcoin Price",  category="Economy",
       url="https://api.coindesk.com/v1/bpi/currentprice.json",
       protocol="rest_poll", auth="none",    frequency_s=60L,
       description="Real-time Bitcoin price in USD, EUR, GBP."),
  list(id="disease_sh",    name="Disease.sh Global Health",category="Health",
       url="https://disease.sh/v3/covid-19/all",
       protocol="rest_poll", auth="none",    frequency_s=3600L,
       description="Real-time global disease statistics. Free, no auth."),
  list(id="opensky_flights", name="OpenSky Network — Live Flights", category="Tech",
       url="https://opensky-network.org/api/states/all",
       protocol="rest_poll", auth="none",    frequency_s=10L,
       description="Live aircraft positions worldwide. Rate-limited to 10s."),
  list(id="reliefweb",     name="ReliefWeb Humanitarian Data", category="Society",
       url="https://api.reliefweb.int/v1/reports",
       protocol="rest_poll", auth="none",    frequency_s=3600L,
       description="Humanitarian reports and data. Fully open."),
  list(id="acled",         name="ACLED Conflict Data",     category="Society",
       url="https://api.acleddata.com/acled/read",
       protocol="rest_poll", auth="api_key", frequency_s=86400L,
       description="Armed conflict and protest data. Free for researchers with key."),
  list(id="nasa_firms",    name="NASA FIRMS — Active Fires", category="Climate",
       url="https://firms.modaps.eosdis.nasa.gov/api/area/csv/",
       protocol="rest_poll", auth="api_key", frequency_s=600L,
       description="Active fire detections. Updated every 10 minutes.")
)

# ── dv_tags() — public accessor for suggested tag list ────────────────────────

#' Return the list of suggested Datavera category tags
#'
#' @description
#' Returns the platform's curated list of suggested primary category tags.
#' Any string is accepted as a tag — this list is advisory only. Using a
#' suggested tag improves discoverability in the curated feed.
#'
#' @return A character vector of suggested tag names.
#'
#' @export
#'
#' @examples
#' dv_tags()
#' # [1] "Economy"  "Climate"  "Health"   "Tech"     ...
#'
#' # Use in a submission:
#' \dontrun{
#' result <- dv_submit(
#'   title  = "GDP Growth 2010-2024",
#'   tag    = dv_tags()[1],   # "Economy"
#'   ...
#' )
#' }
dv_tags <- function() {
  .DV_SUGGESTED_TAGS
}
