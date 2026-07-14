# ── datavera/R/streaming.R ───────────────────────────────────────────────────
# Live-data content types introduced in v0.3.0:
#
#   dv_stream_source()   — describe an upstream live endpoint
#   dv_stream()          — register a real-time streaming chart
#   dv_live_snapshot()   — fetch-now, build chart from live API response
#   dv_fetch()           — thin authenticated HTTP helper for live APIs
#   dv_preview_stream()  — poll a source locally and return collected frames
#   dv_schema()          — infer JSON schema from a list or data frame
#   dv_known_sources()   — list curated public live data sources
#
# Security notes:
#   - API keys passed via `credentials` are stored in the session env only.
#     They are NEVER embedded in chart metadata or sent to the Datavera API.
#   - The metadata records only the auth *type* ("api_key", "bearer", etc.)
#     and the key *name* / header name — never the value itself.
#   - All outbound fetch calls enforce HTTPS unless allow_http = TRUE is
#     explicitly set (useful for local development servers only).
# ─────────────────────────────────────────────────────────────────────────────

# Session store for user-supplied credentials (never serialised to disk).
.dv_creds <- new.env(parent = emptyenv())


# ══════════════════════════════════════════════════════════════════════════════
# dv_stream_source()
# ══════════════════════════════════════════════════════════════════════════════

#' Describe a live data source for a streaming chart
#'
#' @description
#' Creates a structured descriptor for an upstream live API endpoint.  Pass
#' the result to the `source` argument of [dv_stream()] to register a
#' real-time chart on Datavera, or to [dv_live_snapshot()] to fetch a
#' one-time snapshot from the same endpoint.
#'
#' ## Protocols
#'
#' | `protocol` | Description |
#' |---|---|
#' | `"rest_poll"` | Periodic HTTP GET — works with any REST API |
#' | `"websocket"` | Persistent WebSocket — low latency push data |
#' | `"sse"` | Server-Sent Events — one-way server push over HTTP |
#'
#' ## Authentication types
#'
#' | `auth_type` | How the credential is sent |
#' |---|---|
#' | `"none"` | No auth required |
#' | `"api_key"` | Key in query param or header (see `auth_param`) |
#' | `"bearer"` | `Authorization: Bearer <token>` header |
#' | `"basic"` | HTTP Basic auth (`username:password` base64) |
#'
#' ## Security
#'
#' Credentials are **never** embedded in chart metadata or transmitted to
#' the Datavera API.  The metadata stores only the `auth_type` and
#' `auth_param` (the header or query-param *name* — not the value).
#' Store the actual key using [dv_set_stream_credential()].
#'
#' @param url `character(1)`. Full HTTPS URL of the live data endpoint.
#'   Must begin with `"https://"` unless `allow_http = TRUE`.
#' @param protocol `character(1)`. Connection protocol.  One of
#'   `"rest_poll"`, `"websocket"`, `"sse"`.  Default `"rest_poll"`.
#' @param frequency_s `integer(1)`. How often the Datavera platform should
#'   poll or sample the source, in seconds.  Must be between
#'   `r .DV_MIN_STREAM_FREQ_S` and `r .DV_MAX_STREAM_FREQ_S` seconds.
#'   Minimum 5 s; maximum 86400 s (24 hours).
#' @param auth_type `character(1)`. Authentication method.  One of `"none"`,
#'   `"api_key"`, `"bearer"`, `"basic"`.  Default `"none"`.
#' @param auth_param `character(1)` or `NULL`. For `auth_type = "api_key"`:
#'   the query-parameter name (e.g. `"appid"`) or header name (e.g.
#'   `"X-API-Key"`) in which the key is sent.  For `"bearer"` and `"basic"`:
#'   leave `NULL` (standard headers are used automatically).
#' @param credential_id `character(1)` or `NULL`. A local identifier for
#'   the credential stored via [dv_set_stream_credential()].  If `NULL`, the
#'   `url` is used as the key.  Only relevant when `auth_type != "none"`.
#' @param response_schema `list` or `NULL`. Expected JSON schema of the
#'   endpoint's response.  Used by the platform to validate live data.
#'   Generate with [dv_schema()] or supply manually.  Optional but
#'   recommended for type-safe streaming.
#' @param field_map `list` or `NULL`. Named list mapping source JSON fields
#'   to Datavera chart fields, e.g.
#'   `list(x = "timestamp", y = "temperature_c", group = "station_id")`.
#'   Required for `dv_stream()`.  Optional for `dv_live_snapshot()`.
#' @param transform `character(1)` or `NULL`. An R expression (as a string)
#'   applied to each fetched response before charting.  Receives the parsed
#'   response as `x` and must return a data frame or list.  Example:
#'   `"x$list$main"` (to dig into nested JSON) or
#'   `"x[x$country == 'KE', ]"` (to filter rows).
#'   Max `r .DV_MAX_TRANSFORM_CHARS` characters.  **Never include secrets.**
#' @param allow_http `logical(1)`. Allow plain HTTP URLs.  Only for local
#'   development servers.  Default `FALSE`.
#' @param description `character(1)` or `NULL`. Human-readable description
#'   of what this source provides.  Shown in the Datavera dataset metadata.
#'
#' @return An S3 object of class `"dv_stream_source"`.
#'
#' @seealso [dv_stream()] to build a streaming chart,
#'   [dv_live_snapshot()] to build a snapshot chart,
#'   [dv_set_stream_credential()] to store a credential,
#'   [dv_known_sources()] for pre-built source descriptors.
#'
#' @export
#'
#' @examples
#' \dontrun{
#' ## ── Open-Meteo weather (no auth) ─────────────────────────────────────────
#' weather_src <- dv_stream_source(
#'   url         = paste0(
#'     "https://api.open-meteo.com/v1/forecast",
#'     "?latitude=-1.286&longitude=36.817",
#'     "&current_weather=true&hourly=temperature_2m"
#'   ),
#'   protocol    = "rest_poll",
#'   frequency_s = 900L,
#'   auth_type   = "none",
#'   field_map   = list(
#'     x = "hourly.time",
#'     y = "hourly.temperature_2m"
#'   ),
#'   description = "Nairobi hourly temperature from Open-Meteo"
#' )
#'
#' ## ── OpenWeatherMap (API key in query param) ───────────────────────────────
#' # Store credential first (done once per session):
#' dv_set_stream_credential("owm", Sys.getenv("OWM_API_KEY"))
#'
#' owm_src <- dv_stream_source(
#'   url           = "https://api.openweathermap.org/data/2.5/weather?q=Nairobi",
#'   protocol      = "rest_poll",
#'   frequency_s   = 600L,
#'   auth_type     = "api_key",
#'   auth_param    = "appid",
#'   credential_id = "owm",
#'   field_map     = list(y = "main.temp", label = "name"),
#'   transform     = "x$main",
#'   description   = "OpenWeatherMap current conditions — Nairobi"
#' )
#'
#' ## ── WebSocket feed ────────────────────────────────────────────────────────
#' ws_src <- dv_stream_source(
#'   url         = "wss://stream.example.com/prices",
#'   protocol    = "websocket",
#'   frequency_s = 5L,
#'   auth_type   = "bearer",
#'   field_map   = list(x = "timestamp", y = "price", group = "symbol")
#' )
#' }
dv_stream_source <- function(
    url,
    protocol      = "rest_poll",
    frequency_s   = 60L,
    auth_type     = "none",
    auth_param    = NULL,
    credential_id = NULL,
    response_schema = NULL,
    field_map     = NULL,
    transform     = NULL,
    allow_http    = FALSE,
    description   = NULL
) {
  checkmate::assert_string(url, min.chars = 8)
  if (!allow_http && !startsWith(url, "https://") &&
      !startsWith(url, "wss://")) {
    rlang::abort(c(
      "URL must use HTTPS or WSS (secure WebSocket).",
      "i" = "Set allow_http = TRUE only for local development servers.",
      "i" = glue::glue("Received: {url}")
    ))
  }
  checkmate::assert_choice(protocol, choices = .DV_VALID_STREAM_PROTOCOLS)
  checkmate::assert_int(as.integer(frequency_s),
                        lower = .DV_MIN_STREAM_FREQ_S,
                        upper = .DV_MAX_STREAM_FREQ_S)
  checkmate::assert_choice(auth_type, choices = .DV_VALID_STREAM_AUTH)
  if (auth_type != "none" && is.null(field_map) == FALSE) {
    # credential_id defaults to url slug
  }
  if (!is.null(auth_param))
    checkmate::assert_string(auth_param, min.chars = 1)
  if (!is.null(transform)) {
    checkmate::assert_string(transform, min.chars = 1,
                             max.chars = .DV_MAX_TRANSFORM_CHARS)
    # Attempt to parse — catch obvious syntax errors early
    tryCatch(
      parse(text = transform),
      error = function(e) rlang::abort(c(
        "transform contains invalid R syntax.",
        "x" = conditionMessage(e)
      ))
    )
  }
  if (!is.null(field_map) && !is.list(field_map))
    rlang::abort("field_map must be a named list, e.g. list(x='timestamp', y='value').")
  if (!is.null(response_schema) && !is.list(response_schema))
    rlang::abort("response_schema must be a list (use dv_schema() to generate it).")
  if (!is.null(description))
    checkmate::assert_string(description, min.chars = 1)

  structure(
    Filter(Negate(is.null), list(
      url             = url,
      protocol        = protocol,
      frequency_s     = as.integer(frequency_s),
      auth_type       = auth_type,
      auth_param      = auth_param,
      credential_id   = credential_id %||% url,
      response_schema = response_schema,
      field_map       = field_map,
      transform       = transform,
      description     = description
    )),
    class = "dv_stream_source"
  )
}

#' Print a dv_stream_source object
#'
#' @param x A `dv_stream_source` object.
#' @param ... Ignored.
#' @return Invisibly returns `x`.
#' @export
print.dv_stream_source <- function(x, ...) {
  cli::cli_h2("Datavera Stream Source")
  cli::cli_bullets(c(
    "*" = glue::glue("URL:       {.url_safe(x$url)}"),
    "*" = glue::glue("Protocol:  {x$protocol}"),
    "*" = glue::glue("Frequency: every {x$frequency_s}s"),
    "*" = glue::glue("Auth:      {x$auth_type}"),
    "*" = if (!is.null(x$description)) x$description else "(no description)"
  ))
  invisible(x)
}


# ══════════════════════════════════════════════════════════════════════════════
# dv_stream()
# ══════════════════════════════════════════════════════════════════════════════

#' Build a real-time streaming chart for Datavera
#'
#' @description
#' Creates a chart that the Datavera platform keeps updated in real time
#' after publication.  The platform maintains a connection to the upstream
#' endpoint described by `source` and pushes updates to all viewers.
#'
#' **What the platform does after you submit:**
#' 1. Reads the stream configuration from the chart metadata.
#' 2. Opens a connection to the upstream endpoint at the specified frequency.
#' 3. Applies the field mapping and optional transform to each response.
#' 4. Pushes updated data to all active viewers via WebSocket.
#' 5. Maintains a rolling history window (default: last 500 data points).
#'
#' **What happens if the upstream endpoint goes down:**
#' The platform shows the last known data with a "Data as of [timestamp]"
#' label.  It retries with exponential backoff up to 10 minutes.
#'
#' The `source` argument is a [dv_stream_source()] descriptor.  The actual
#' API credential is stored locally via [dv_set_stream_credential()] and
#' passed to the Datavera backend via an encrypted key reference at
#' submission time — it is **never** stored in chart metadata.
#'
#' @param source A `dv_stream_source` object from [dv_stream_source()] or
#'   one of the preset sources from [dv_known_sources()].
#' @param order `integer(1)`. Display order within the dataset (1-indexed).
#' @param label `character(1)`. Short label shown above the chart.
#'   Max 60 characters.
#' @param caption `character(1)` or `NULL`. Caption shown below the chart.
#' @param chart_type `character(1)`. How the live data is visualised.  One
#'   of the standard chart types (`"line"`, `"bar"`, `"scatter"`, `"map"`,
#'   etc.).  A live time-series typically uses `"line"`.  Default `"line"`.
#' @param history_window `integer(1)`. Number of data points to retain in
#'   the rolling display window.  Older points are dropped as new ones arrive.
#'   Default `500L`.  Max `5000L`.
#' @param show_last_updated `logical(1)`. Show a "Last updated: Xs ago" label
#'   in the chart.  Default `TRUE`.
#' @param aspect_ratio `character(1)`. Preferred display ratio.
#'   Default `"16:9"`.
#' @param allow_image_download `logical(1)`. Allow PNG export.
#'   Default `TRUE`.
#' @param download_access `character(1)` or `NULL`. Override download access.
#' @param download_price_usd `numeric(1)` or `NULL`. Override download price.
#'
#' @return An S3 object of class `"dv_chart"` with `chart_type = "stream"`.
#'   Pass to the `charts` argument of [dv_submit()].
#'
#' @seealso [dv_stream_source()], [dv_live_snapshot()],
#'   [dv_set_stream_credential()], [dv_preview_stream()]
#'
#' @export
#'
#' @examples
#' \dontrun{
#' ## ── Real-time Nairobi temperature ────────────────────────────────────────
#' weather_src <- dv_stream_source(
#'   url         = paste0(
#'     "https://api.open-meteo.com/v1/forecast",
#'     "?latitude=-1.286&longitude=36.817&current_weather=true"
#'   ),
#'   protocol    = "rest_poll",
#'   frequency_s = 900L,
#'   auth_type   = "none",
#'   field_map   = list(y = "current_weather.temperature",
#'                      label = "current_weather.weathercode"),
#'   transform   = "data.frame(temperature = x$current_weather$temperature,
#'                              time = Sys.time())",
#'   description = "Nairobi current temperature from Open-Meteo"
#' )
#'
#' # Preview locally for 30 seconds before submitting:
#' frames <- dv_preview_stream(weather_src, duration_s = 30)
#' str(frames[[1]])
#'
#' stream_chart <- dv_stream(
#'   source           = weather_src,
#'   order            = 1,
#'   label            = "Nairobi temperature — live",
#'   caption          = "Updated every 15 minutes from Open-Meteo. No API key required.",
#'   chart_type       = "line",
#'   history_window   = 96L,   # last 24 hours at 15-min intervals
#'   show_last_updated = TRUE
#' )
#'
#' dv_submit(
#'   title   = "Nairobi Weather — Live",
#'   tag     = "Climate",
#'   source  = "Open-Meteo (open-meteo.com)",
#'   summary = "Real-time temperature updated every 15 minutes.",
#'   charts  = list(stream_chart)
#' )
#'
#' ## ── Live Bitcoin price ───────────────────────────────────────────────────
#' btc_src <- dv_known_sources("coindesk_btc")
#' btc_src$field_map <- list(y = "bpi.USD.rate_float",
#'                            label = "time.updated")
#'
#' btc_chart <- dv_stream(
#'   source         = btc_src,
#'   order          = 1,
#'   label          = "Bitcoin price (USD) — live",
#'   chart_type     = "line",
#'   history_window = 1440L   # ~24 hours at 1-min intervals
#' )
#' }
dv_stream <- function(
    source,
    order,
    label,
    caption            = NULL,
    chart_type         = "line",
    history_window     = 500L,
    show_last_updated  = TRUE,
    aspect_ratio       = "16:9",
    allow_image_download = TRUE,
    download_access    = NULL,
    download_price_usd = NULL
) {
  if (!inherits(source, "dv_stream_source"))
    rlang::abort(c(
      "source must be a dv_stream_source object.",
      "i" = "Build one with dv_stream_source() or dv_known_sources()."
    ))
  checkmate::assert_number(order, lower = 1)
  checkmate::assert_string(label, min.chars = 1, max.chars = .DV_MAX_LABEL_CHARS)
  if (!is.null(caption))
    checkmate::assert_string(caption)  # no character limit
  # chart_type is advisory in v2.1 — any string accepted
  if (!chart_type %in% .DV_VALID_CHART_TYPES) {
    cli::cli_alert_warning(glue::glue(
      "chart_type {dQuote(chart_type)} is not in the known type list. ",
      "It will be accepted and stored as-is."
    ))
  }
  checkmate::assert_int(as.integer(history_window), lower = 1L, upper = 5000L)
  checkmate::assert_flag(show_last_updated)
  checkmate::assert_flag(allow_image_download)
  if (!is.null(download_access))
    checkmate::assert_choice(download_access, choices = .DV_VALID_ACCESS)
  if (!is.null(download_price_usd))
    checkmate::assert_number(download_price_usd, lower = 0.99)

  # Validate field_map is present for streaming
  if (is.null(source$field_map))
    rlang::warn(c(
      "stream source has no field_map.",
      "i" = "The platform needs field_map to know which fields to plot.",
      "i" = "Add field_map = list(x = 'timestamp', y = 'value') to dv_stream_source()."
    ))

  # Strip auth credentials from the source for metadata — keep type + param only
  safe_source <- .redact_source(source)

  data_ref <- list(
    format      = "stream_config",
    source      = safe_source,
    tool        = "datavera_stream"
  )

  stream_meta <- list(
    chart_type        = chart_type,
    history_window    = as.integer(history_window),
    show_last_updated = show_last_updated
  )

  structure(
    list(
      order        = as.integer(order),
      label        = label,
      caption      = caption,
      renderer_family = "stream",  # binding contract v2.1
    chart_type   = "stream",
      aspect_ratio = aspect_ratio,
      data_ref     = data_ref,
      stream_meta  = stream_meta,
      download_override = list(
        allow_image_download = allow_image_download,
        allow_data_download  = FALSE,
        access    = download_access,
        price_usd = download_price_usd
      )
    ),
    class = "dv_chart"
  )
}


# ══════════════════════════════════════════════════════════════════════════════
# dv_live_snapshot()
# ══════════════════════════════════════════════════════════════════════════════

#' Fetch live data from an API and build a chart from the response
#'
#' @description
#' Calls a live HTTP/HTTPS endpoint **right now**, parses the response,
#' applies an optional transform, and builds a standard chart from the
#' result.  The chart is frozen at submission — the values shown are those
#' returned by the API at the moment you call this function.
#'
#' Provenance metadata (URL, fetch timestamp, HTTP status code, and the
#' response schema) is recorded in `snapshot_meta` so viewers know exactly
#' when the data was captured and where it came from.
#'
#' For a chart that continues to update after publication, use [dv_stream()]
#' instead.
#'
#' @param source A `dv_stream_source` object or a plain URL string.  If a
#'   string is supplied, it is fetched as an unauthenticated GET request
#'   returning JSON.
#' @param viz_fn A function that takes the parsed API response (a list or
#'   data frame) and returns a chart object — e.g. a `plotly` figure, a
#'   `ggplot2` object passed through `ggplotly()`, or a data frame to be
#'   passed to `dv_table()`.  If `NULL`, the raw response is stored as a
#'   JSON table.
#' @param order `integer(1)`. Display order within the dataset (1-indexed).
#' @param label `character(1)`. Short label.  Max 60 characters.
#' @param caption `character(1)` or `NULL`. Caption.
#' @param chart_type `character(1)` or `NULL`. Chart type hint.  Inferred
#'   from the output of `viz_fn` where possible.
#' @param timestamp_field `character(1)` or `NULL`. Name of the field in the
#'   response that contains the data timestamp (for provenance display).
#' @param allow_image_download `logical(1)`. Default `TRUE`.
#' @param download_access `character(1)` or `NULL`. Override download access.
#' @param download_price_usd `numeric(1)` or `NULL`. Override download price.
#'
#' @return An S3 object of class `"dv_chart"` with
#'   `chart_type = "live_snapshot"`.
#'
#' @seealso [dv_stream()] for real-time updating charts,
#'   [dv_stream_source()], [dv_fetch()]
#'
#' @export
#'
#' @examples
#' \dontrun{
#' ## ── Open-Meteo snapshot (no auth, no viz_fn) ─────────────────────────────
#' snap1 <- dv_live_snapshot(
#'   source  = paste0(
#'     "https://api.open-meteo.com/v1/forecast",
#'     "?latitude=-1.286&longitude=36.817",
#'     "&hourly=temperature_2m,windspeed_10m&forecast_days=1"
#'   ),
#'   order   = 1,
#'   label   = "Nairobi forecast — snapshot",
#'   caption = glue::glue("Fetched {format(Sys.time(), '%d %b %Y %H:%M')} UTC")
#' )
#'
#' ## ── CoinDesk snapshot with Plotly chart ──────────────────────────────────
#' library(plotly)
#' snap2 <- dv_live_snapshot(
#'   source = "https://api.coindesk.com/v1/bpi/currentprice.json",
#'   viz_fn = function(resp) {
#'     rates <- data.frame(
#'       currency = names(resp$bpi),
#'       rate     = sapply(resp$bpi, function(x) x$rate_float)
#'     )
#'     plot_ly(rates, x = ~currency, y = ~rate, type = "bar",
#'             marker = list(color = "#FF5C3A"))
#'   },
#'   order      = 2,
#'   label      = "Bitcoin price — snapshot",
#'   chart_type = "bar"
#' )
#'
#' ## ── World Bank data with transform ───────────────────────────────────────
#' wb_src <- dv_stream_source(
#'   url       = paste0(
#'     "https://api.worldbank.org/v2/country/KE/indicator/",
#'     "NY.GDP.MKTP.CD?format=json&mrv=10"
#'   ),
#'   protocol  = "rest_poll",
#'   frequency_s = 86400L,
#'   auth_type = "none",
#'   transform = "x[[2]]",   # World Bank returns [metadata, data]
#'   field_map = list(x = "date", y = "value")
#' )
#'
#' snap3 <- dv_live_snapshot(
#'   source = wb_src,
#'   viz_fn = function(resp) {
#'     df <- data.frame(year  = resp[[2]]$date,
#'                      gdp   = resp[[2]]$value / 1e9)
#'     plot_ly(df, x = ~year, y = ~gdp, type = "bar") |>
#'       plotly::layout(yaxis = list(title = "GDP (USD billion)"))
#'   },
#'   order   = 3,
#'   label   = "Kenya GDP 2014–2023",
#'   caption = "Source: World Bank Open Data. Snapshot taken at submission."
#' )
#' }
dv_live_snapshot <- function(
    source,
    viz_fn             = NULL,
    order              = 1L,
    label,
    caption            = NULL,
    chart_type         = NULL,
    timestamp_field    = NULL,
    allow_image_download = TRUE,
    download_access    = NULL,
    download_price_usd = NULL
) {
  checkmate::assert_number(order, lower = 1)
  checkmate::assert_string(label, min.chars = 1, max.chars = .DV_MAX_LABEL_CHARS)
  if (!is.null(caption))
    checkmate::assert_string(caption)  # no character limit
  if (!is.null(viz_fn) && !is.function(viz_fn))
    rlang::abort("viz_fn must be a function or NULL.")

  # Normalise source to dv_stream_source
  if (is.character(source) && length(source) == 1) {
    source <- dv_stream_source(url = source, auth_type = "none")
  }
  if (!inherits(source, "dv_stream_source"))
    rlang::abort("source must be a dv_stream_source object or a URL string.")

  cli::cli_alert_info(glue::glue("Fetching snapshot from: {.url_safe(source$url)}"))
  fetch_start <- Sys.time()

  # Perform the fetch
  resp_raw <- tryCatch(
    dv_fetch(source),
    error = function(e) rlang::abort(c(
      "Failed to fetch snapshot from the live source.",
      "x" = conditionMessage(e),
      "i" = glue::glue("URL: {.url_safe(source$url)}")
    ))
  )

  fetch_end  <- Sys.time()
  fetch_ms   <- as.numeric(difftime(fetch_end, fetch_start, units = "secs")) * 1000

  cli::cli_alert_success(glue::glue(
    "Snapshot fetched in {round(fetch_ms)}ms. ",
    "Response type: {class(resp_raw)[1]}."))

  # Apply transform if specified
  resp <- if (!is.null(source$transform)) {
    tryCatch(
      eval(parse(text = source$transform), list(x = resp_raw)),
      error = function(e) rlang::abort(c(
        "transform expression failed.",
        "x" = conditionMessage(e)
      ))
    )
  } else {
    resp_raw
  }

  # Apply viz_fn if provided; otherwise build a table from the response
  viz_result <- if (!is.null(viz_fn)) {
    tryCatch(
      viz_fn(resp),
      error = function(e) rlang::abort(c(
        "viz_fn raised an error.",
        "x" = conditionMessage(e)
      ))
    )
  } else {
    # Flatten to data frame for table rendering
    if (is.data.frame(resp)) resp
    else if (is.list(resp))  .list_to_df(resp)
    else                     data.frame(value = as.character(resp))
  }

  # Build the inner chart from the result
  inner <- .resolve_data_ref(viz_result)

  inferred_ct <- if (!is.null(chart_type)) chart_type else
    if (is.data.frame(viz_result))  "table" else
    .infer_chart_type(viz_result, inner)

  checkmate::assert_choice(inferred_ct, choices = .DV_VALID_CHART_TYPES)

  snapshot_meta <- list(
    source_url     = source$url,
    fetch_time_utc = format(fetch_start, "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"),
    fetch_ms       = round(fetch_ms),
    auth_type      = source$auth_type,
    protocol       = source$protocol,
    response_schema = dv_schema(resp),
    field_map      = source$field_map
  )
  if (!is.null(timestamp_field))
    snapshot_meta$timestamp_field <- timestamp_field

  structure(
    list(
      order          = as.integer(order),
      label          = label,
      caption        = caption,
      chart_type     = "live_snapshot",
      aspect_ratio   = "16:9",
      data_ref       = inner,
      snapshot_meta  = snapshot_meta,
      download_override = list(
        allow_image_download = allow_image_download,
        allow_data_download  = FALSE,
        access    = download_access,
        price_usd = download_price_usd
      )
    ),
    class = "dv_chart"
  )
}


# ══════════════════════════════════════════════════════════════════════════════
# dv_fetch()
# ══════════════════════════════════════════════════════════════════════════════

#' Fetch data from a live API endpoint
#'
#' @description
#' A thin, authenticated HTTP wrapper for fetching data from live APIs.
#' Handles rate-limit retries (HTTP 429), JSON and CSV parsing, and
#' credential injection.  API keys are read from the session credential
#' store (set with [dv_set_stream_credential()]) and are **never** logged
#' or included in error messages.
#'
#' @param source A `dv_stream_source` object or a plain URL string
#'   (unauthenticated GET returning JSON).
#' @param parse `character(1)`. How to parse the response body.  One of
#'   `"json"` (default), `"csv"`, or `"raw"` (returns the raw character
#'   string).
#' @param max_retries `integer(1)`. Maximum number of retries on HTTP 429
#'   (rate limited) or 5xx responses.  Default `3L`.
#' @param timeout_s `numeric(1)`. Request timeout in seconds.  Default `30`.
#'
#' @return The parsed response — a list for JSON, a data frame for CSV, or
#'   a character string for raw.
#'
#' @seealso [dv_live_snapshot()], [dv_stream_source()],
#'   [dv_set_stream_credential()]
#'
#' @export
#'
#' @examples
#' \dontrun{
#' # Simple JSON fetch (no auth)
#' btc <- dv_fetch("https://api.coindesk.com/v1/bpi/currentprice.json")
#' btc$bpi$USD$rate_float
#'
#' # Fetch via stream source (handles auth automatically)
#' src  <- dv_stream_source(url = "https://api.open-meteo.com/v1/...",
#'                           auth_type = "none")
#' data <- dv_fetch(src)
#'
#' # CSV endpoint
#' df <- dv_fetch("https://example.com/data.csv", parse = "csv")
#' }
dv_fetch <- function(
    source,
    parse       = "json",
    max_retries = 3L,
    timeout_s   = 30
) {
  checkmate::assert_choice(parse, choices = c("json", "csv", "raw"))
  checkmate::assert_count(as.integer(max_retries))

  # Normalise to stream source
  if (is.character(source) && length(source) == 1)
    source <- dv_stream_source(url = source, auth_type = "none")
  if (!inherits(source, "dv_stream_source"))
    rlang::abort("source must be a dv_stream_source object or a URL string.")

  url <- source$url
  req <- httr2::request(url) |>
    httr2::req_timeout(timeout_s) |>
    httr2::req_user_agent(glue::glue(
      "datavera-r/{utils::packageVersion('datavera')} (https://datavera.io)"))

  # Inject credentials — key value is read from session store, never logged
  req <- .inject_auth(req, source)

  # Retry logic for 429 / 5xx
  req <- req |>
    httr2::req_retry(
      max_tries = as.integer(max_retries),
      is_transient = function(resp) httr2::resp_status(resp) %in% c(429, 500, 502, 503)
    )

  resp <- tryCatch(
    httr2::req_perform(req),
    httr2_http_401 = function(e)
      rlang::abort("Authentication failed. Check your credential with dv_set_stream_credential()."),
    httr2_http_403 = function(e)
      rlang::abort("Access forbidden. Check your API key permissions."),
    httr2_http_404 = function(e)
      rlang::abort(glue::glue("Endpoint not found: {.url_safe(url)}")),
    httr2_http_429 = function(e)
      rlang::abort("Rate limit reached after retries. Increase frequency_s or reduce request rate."),
    error = function(e) rlang::abort(conditionMessage(e))
  )

  body <- httr2::resp_body_string(resp)

  switch(parse,
    json = jsonlite::fromJSON(body, simplifyVector = TRUE),
    csv  = utils::read.csv(text = body, stringsAsFactors = FALSE),
    raw  = body
  )
}


# ══════════════════════════════════════════════════════════════════════════════
# dv_preview_stream()
# ══════════════════════════════════════════════════════════════════════════════

#' Poll a live source locally and collect frames for inspection
#'
#' @description
#' Runs a live data source locally for a specified duration, collecting each
#' response as a frame.  Useful for inspecting the data structure and testing
#' your `transform` and `field_map` before calling [dv_stream()].
#'
#' @param source A `dv_stream_source` object.
#' @param duration_s `numeric(1)`. How many seconds to collect data.
#'   Default `30`.
#' @param max_frames `integer(1)`. Maximum number of frames to collect.
#'   Default `10L`.  Stops early if this limit is reached before `duration_s`.
#' @param verbose `logical(1)`. Print progress to the console.  Default `TRUE`.
#'
#' @return A list of parsed API responses, one per poll.  The transform
#'   specified in `source$transform` is applied to each frame if present.
#'
#' @seealso [dv_stream_source()], [dv_stream()]
#'
#' @export
#'
#' @examples
#' \dontrun{
#' src <- dv_stream_source(
#'   url         = "https://api.coindesk.com/v1/bpi/currentprice.json",
#'   protocol    = "rest_poll",
#'   frequency_s = 10L,
#'   auth_type   = "none",
#'   field_map   = list(y = "bpi.USD.rate_float")
#' )
#'
#' frames <- dv_preview_stream(src, duration_s = 30, max_frames = 3)
#' # Returns a list of 3 parsed responses, ~10s apart.
#' sapply(frames, function(f) f$bpi$USD$rate_float)
#' }
dv_preview_stream <- function(
    source,
    duration_s  = 30,
    max_frames  = 10L,
    verbose     = TRUE
) {
  if (!inherits(source, "dv_stream_source"))
    rlang::abort("source must be a dv_stream_source object.")
  checkmate::assert_number(duration_s, lower = 1)
  checkmate::assert_count(as.integer(max_frames))

  if (source$protocol != "rest_poll")
    rlang::abort(c(
      "dv_preview_stream() currently supports rest_poll sources only.",
      "i" = "WebSocket and SSE sources require a running platform connection."
    ))

  interval_s <- min(source$frequency_s, duration_s)
  frames     <- list()
  start_time <- Sys.time()
  frame_n    <- 0L

  cli::cli_alert_info(glue::glue(
    "Previewing {.url_safe(source$url)} for {duration_s}s ",
    "(max {max_frames} frames, polling every {interval_s}s)"))

  repeat {
    elapsed <- as.numeric(difftime(Sys.time(), start_time, units = "secs"))
    if (elapsed >= duration_s || frame_n >= max_frames) break

    frame_n <- frame_n + 1L
    if (verbose) cli::cli_alert(glue::glue("  Frame {frame_n} at {round(elapsed, 1)}s..."))

    raw  <- tryCatch(dv_fetch(source), error = function(e) {
      cli::cli_alert_warning(glue::glue("  Frame {frame_n} failed: {conditionMessage(e)}"))
      NULL
    })

    if (!is.null(raw)) {
      # Apply transform if present
      parsed <- if (!is.null(source$transform)) {
        tryCatch(eval(parse(text = source$transform), list(x = raw)),
                 error = function(e) {
                   cli::cli_alert_warning(glue::glue(
                     "  Transform failed on frame {frame_n}: {conditionMessage(e)}"))
                   raw
                 })
      } else raw
      frames <- c(frames, list(parsed))
    }

    remaining <- duration_s - as.numeric(difftime(Sys.time(), start_time, units = "secs"))
    if (remaining > interval_s) Sys.sleep(interval_s)
  }

  cli::cli_alert_success(glue::glue(
    "Preview complete. Collected {length(frames)} frame(s)."))
  frames
}


# ══════════════════════════════════════════════════════════════════════════════
# dv_schema()
# ══════════════════════════════════════════════════════════════════════════════

#' Infer the JSON schema of a list or data frame
#'
#' @description
#' Inspects an R object and returns a simple JSON Schema (draft-07) as a
#' list.  Useful for building the `response_schema` argument of
#' [dv_stream_source()], so the Datavera platform can validate live data
#' against the expected structure.
#'
#' @param x An R list or data frame to inspect.
#' @param title `character(1)` or `NULL`. Optional title for the schema.
#'
#' @return A named list representing a JSON Schema.  Can be passed directly
#'   to `dv_stream_source(response_schema = ...)`.
#'
#' @export
#'
#' @examples
#' resp <- list(
#'   time       = "2024-01-01T12:00:00Z",
#'   temperature = 24.3,
#'   humidity    = 72L,
#'   station     = list(id = "NBI-01", name = "Nairobi CBD")
#' )
#' schema <- dv_schema(resp)
#' str(schema)
dv_schema <- function(x, title = NULL) {
  schema <- list(`$schema` = "http://json-schema.org/draft-07/schema#")
  if (!is.null(title)) schema$title <- title
  schema$type       <- "object"
  schema$properties <- .infer_properties(x)
  schema
}


# ══════════════════════════════════════════════════════════════════════════════
# dv_set_stream_credential() / dv_known_sources()
# ══════════════════════════════════════════════════════════════════════════════

#' Store an API credential for use with live data sources
#'
#' @description
#' Stores an API key or token in the datavera session environment so it can
#' be used by [dv_fetch()], [dv_live_snapshot()], and [dv_stream()] without
#' being embedded in chart metadata or printed to the console.
#'
#' Credentials are held only in the R session — they are **never** written
#' to disk, included in any submitted metadata, or logged.  You must call
#' this once per session (or load keys from environment variables).
#'
#' @param credential_id `character(1)`. The identifier you used in
#'   `dv_stream_source(credential_id = ...)`.
#' @param value `character(1)`. The API key or token value.
#'
#' @return Invisibly returns `TRUE`.
#'
#' @seealso [dv_stream_source()], [dv_fetch()]
#'
#' @export
#'
#' @examples
#' \dontrun{
#' # Best practice: load from an environment variable
#' dv_set_stream_credential("openweathermap", Sys.getenv("OWM_API_KEY"))
#' dv_set_stream_credential("acled",          Sys.getenv("ACLED_KEY"))
#' dv_set_stream_credential("waqi",           Sys.getenv("WAQI_TOKEN"))
#' }
dv_set_stream_credential <- function(credential_id, value) {
  checkmate::assert_string(credential_id, min.chars = 1)
  checkmate::assert_string(value,         min.chars = 1)
  assign(credential_id, value, envir = .dv_creds)
  cli::cli_alert_success(glue::glue(
    "Credential '{credential_id}' stored for this session."))
  invisible(TRUE)
}


#' List curated public live data sources
#'
#' @description
#' Returns pre-built [dv_stream_source()] objects for well-known public APIs.
#' Use these as starting points — customise `field_map` and `transform` for
#' your specific chart before passing to [dv_stream()] or
#' [dv_live_snapshot()].
#'
#' @param id `character(1)` or `NULL`. If supplied, return only the source
#'   with that `id`.  If `NULL` (default), print a summary of all known
#'   sources and return the full list invisibly.
#'
#' @return If `id` is supplied: a single `dv_stream_source` object.
#'   If `id` is `NULL`: invisibly returns a list of all `dv_stream_source`
#'   objects.
#'
#' @export
#'
#' @examples
#' # List all sources
#' dv_known_sources()
#'
#' # Get a specific source
#' btc <- dv_known_sources("coindesk_btc")
#' print(btc)
#'
#' # Customise and use
#' btc$field_map <- list(y = "bpi.USD.rate_float", label = "time.updated")
#' snap <- dv_live_snapshot(source = btc, order = 1, label = "BTC price")
dv_known_sources <- function(id = NULL) {
  all_sources <- lapply(.DV_KNOWN_SOURCES, function(s) {
    dv_stream_source(
      url         = s$url,
      protocol    = s$protocol,
      frequency_s = s$frequency_s,
      auth_type   = s$auth,
      description = s$description
    )
  })
  names(all_sources) <- vapply(.DV_KNOWN_SOURCES, `[[`, character(1), "id")

  if (!is.null(id)) {
    checkmate::assert_string(id, min.chars = 1)
    if (!id %in% names(all_sources))
      rlang::abort(c(
        glue::glue("Unknown source id: '{id}'."),
        "i" = glue::glue("Available: {paste(names(all_sources), collapse=', ')}")
      ))
    return(all_sources[[id]])
  }

  # Print summary table
  cli::cli_h2("Datavera — Known Live Data Sources")
  for (s in .DV_KNOWN_SOURCES) {
    auth_label <- if (s$auth == "none") "[no key needed]" else "[API key required]"
    cli::cli_bullets(c(
      "*" = glue::glue(
        "[{s$id}]  {s$name}  ({s$category})  {auth_label}"),
      " " = glue::glue("  {s$description}")
    ))
  }
  invisible(all_sources)
}


# ══════════════════════════════════════════════════════════════════════════════
# Internal helpers
# ══════════════════════════════════════════════════════════════════════════════

# Inject authentication headers/params into a request.
# Credential VALUE is read from session store — never logged.
.inject_auth <- function(req, source) {
  if (source$auth_type == "none") return(req)

  cred_id  <- source$credential_id %||% source$url
  cred_val <- tryCatch(
    get(cred_id, envir = .dv_creds, inherits = FALSE),
    error = function(e) NULL
  )

  if (is.null(cred_val)) {
    rlang::warn(c(
      glue::glue("No credential found for '{cred_id}'."),
      "i" = glue::glue(
        "Call dv_set_stream_credential('{cred_id}', your_key) first."),
      "i" = "The request will be sent without authentication."
    ))
    return(req)
  }

  switch(source$auth_type,
    api_key = {
      param <- source$auth_param %||% "api_key"
      # Determine if param looks like a header name or a query param
      if (grepl("^X-|^Authorization$", param, ignore.case = TRUE)) {
        httr2::req_headers(req, !!param := cred_val)
      } else {
        httr2::req_url_query(req, !!param := cred_val)
      }
    },
    bearer = httr2::req_auth_bearer_token(req, cred_val),
    basic  = {
      parts <- strsplit(cred_val, ":", fixed = TRUE)[[1]]
      if (length(parts) == 2)
        httr2::req_auth_basic(req, parts[1], parts[2])
      else
        httr2::req_auth_bearer_token(req, cred_val)
    },
    req
  )
}

# Return source metadata safe to embed in chart JSON (no credential values).
.redact_source <- function(source) {
  s <- unclass(source)
  s$credential_id <- NULL   # remove session key reference
  s
}

# Infer JSON schema properties from a list or data frame.
.infer_properties <- function(x) {
  if (is.data.frame(x)) {
    props <- lapply(x, function(col) {
      list(type = .r_type_to_json(class(col)[1]))
    })
    names(props) <- names(x)
    return(props)
  }
  if (is.list(x) && !is.null(names(x))) {
    lapply(x, function(v) {
      if (is.list(v) && !is.null(names(v))) {
        list(type = "object", properties = .infer_properties(v))
      } else if (is.list(v)) {
        list(type = "array",
             items = list(type = .r_type_to_json(class(v[[1]])[1])))
      } else {
        list(type = .r_type_to_json(class(v)[1]))
      }
    })
  } else {
    list()
  }
}

.r_type_to_json <- function(r_class) {
  switch(r_class,
    "numeric"   = , "double"  = "number",
    "integer"   = "integer",
    "character" = "string",
    "logical"   = "boolean",
    "list"      = "object",
    "string"
  )
}

# Flatten a named list one level deep to a data frame (best-effort).
.list_to_df <- function(x) {
  scalars <- Filter(function(v) length(v) == 1, x)
  if (length(scalars) == 0) return(data.frame(key = names(x)))
  as.data.frame(lapply(scalars, function(v) as.character(v)),
                stringsAsFactors = FALSE)
}

# Redact the domain/path of a URL for safe display in messages.
.url_safe <- function(url) {
  tryCatch({
    parts <- httr2::url_parse(url)
    glue::glue("{parts$scheme}://{parts$hostname}/...")
  }, error = function(e) "[URL]")
}
