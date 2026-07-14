# ── datavera/R/builders.R ─────────────────────────────────────────────────────
# Chart and downloadable-asset constructors.
# ─────────────────────────────────────────────────────────────────────────────

# ── dv_chart() ────────────────────────────────────────────────────────────────

#' Build a Datavera chart object
#'
#' @description
#' Creates a structured chart object ready to be passed to [dv_submit()] or
#' [dv_draft()].  Accepts visualisations from the most common R visualisation
#' libraries as well as Vega-Lite specs and raw file paths.
#'
#' ## Supported `viz` types
#'
#' | Input type | Source library | Notes |
#' |---|---|---|
#' | `plotly` / `plotly_built` | **plotly** | `plot_ly()` or `ggplotly()` |
#' | `girafe` | **ggiraph** | `girafe()` output |
#' | `htmlwidget` | **htmlwidgets** | any htmlwidgets-based object |
#' | named `list` with `$schema` | — | Vega-Lite JSON spec as an R list |
#' | `character(1)` file path | — | `.html`, `.js`, `.svg`, or `.png` |
#'
#' When `viz` is an R object (plotly, ggiraph, htmlwidget), it is serialised
#' to a self-contained HTML file using `htmlwidgets::saveWidget()` and that file
#' is uploaded at submission time.
#'
#' @param viz Visualisation to wrap.  See the table above for accepted types.
#' @param order `integer(1)`. Display order within the dataset. Must be a
#'   positive integer. The first chart shown to users has `order = 1`.
#' @param label `character(1)`. Short label shown above the chart in the
#'   Datavera UI.  Max 60 characters.
#' @param caption `character(1)` or `NULL`. Editorial explanation shown
#'   directly below the chart. No character limit — good captions in the
#'   data journalism tradition often cover what the chart shows, the key
#'   trend, and any important caveat. Improves accessibility and quality score.
#' @param chart_type `character(1)` or `NULL`. Rendering hint for the
#'   platform.  One of `"bar"`, `"line"`, `"scatter"`, `"area"`, `"map"`,
#'   `"table"`, `"custom"`.  Inferred automatically from `viz` when possible;
#'   falls back to `"custom"`.
#' @param notes `character(1)` or `NULL`. Technical data notes shown in a
#'   collapsible 'Data notes' section below the caption. Use for data
#'   caveats, term definitions, methodology notes specific to this chart,
#'   or per-chart source attribution. Max 2,000 characters.
#' @param aspect_ratio `character(1)`. Display aspect ratio. One of
#'   `"16:9"` (landscape standard), `"4:3"` (compact landscape),
#'   `"1:1"` (square), `"3:4"` (portrait), `"9:16"` (full portrait),
#'   `"auto"` (chart controls height). Default `"16:9"`.
#' @param allow_image_download `logical(1)`. Whether users may export this
#'   chart as a PNG or SVG.  Default `TRUE`.
#' @param allow_data_download `logical(1)`. Whether the underlying data for
#'   this chart may be downloaded individually.  Default `FALSE`; control
#'   data downloads at the dataset level via [dv_asset()] instead.
#' @param download_access `character(1)` or `NULL`. Override the dataset-level
#'   download access setting for this chart only.  One of `"free"`,
#'   `"attribution"`, `"paid"`, `"restricted"`, or `NULL` to inherit.
#' @param download_price_usd `numeric(1)` or `NULL`. Override the price for
#'   this chart only (minimum `0.99`).  `NULL` inherits the dataset price.
#'
#' @return An S3 object of class `"dv_chart"` (a named list).  Pass one or
#'   more of these to the `charts` argument of [dv_submit()].
#'
#' @seealso
#'   [dv_asset()] to attach downloadable data files,
#'   [dv_submit()] to submit a complete dataset,
#'   [dv_update_chart()] to replace a chart after publication.
#'
#' @export
#'
#' @examples
#' \dontrun{
#' ## ── Plotly ──────────────────────────────────────────────────────────────
#' library(plotly)
#' fig <- plot_ly(mtcars, x = ~wt, y = ~mpg,
#'                type = "scatter", mode = "markers") |>
#'   layout(title = "MPG vs Weight")
#'
#' chart1 <- dv_chart(
#'   viz     = fig,
#'   order   = 1,
#'   label   = "MPG vs Weight",
#'   caption = "Each point represents one car model (mtcars dataset).",
#'   chart_type = "scatter"
#' )
#'
#' ## ── ggplot2 via ggplotly ─────────────────────────────────────────────────
#' library(ggplot2)
#' p <- ggplot(mtcars, aes(wt, mpg, colour = factor(cyl))) +
#'   geom_point() + labs(title = "MPG vs Weight")
#'
#' chart2 <- dv_chart(
#'   viz   = plotly::ggplotly(p),
#'   order = 2,
#'   label = "ggplot2 version"
#' )
#'
#' ## ── Vega-Lite spec ───────────────────────────────────────────────────────
#' spec <- list(
#'   `$schema` = "https://vega.github.io/schema/vega-lite/v5.json",
#'   mark      = "bar",
#'   data      = list(values = list(
#'     list(x = "A", y = 10),
#'     list(x = "B", y = 20)
#'   )),
#'   encoding  = list(
#'     x = list(field = "x", type = "ordinal"),
#'     y = list(field = "y", type = "quantitative")
#'   )
#' )
#' chart3 <- dv_chart(viz = spec, order = 3, label = "Vega-Lite bar",
#'                    chart_type = "bar")
#'
#' ## ── HTML file path ───────────────────────────────────────────────────────
#' chart4 <- dv_chart(
#'   viz   = "output/my_chart.html",
#'   order = 4,
#'   label = "Pre-built widget"
#' )
#' }
dv_chart <- function(
    viz,
    order,
    label,
    caption              = NULL,
    notes                = NULL,
    chart_type           = NULL,
    renderer_family      = "vega",
    aspect_ratio         = "16:9",
    allow_image_download = TRUE,
    allow_data_download  = FALSE,
    download_access      = NULL,
    download_price_usd   = NULL
) {
  checkmate::assert_number(order, lower = 1)
  checkmate::assert_string(label, min.chars = 1, max.chars = .DV_MAX_LABEL_CHARS)
  if (!is.null(caption))
    checkmate::assert_string(caption)  # no character limit
  if (!is.null(notes))
    checkmate::assert_string(notes, max.chars = .DV_MAX_CHART_NOTES_CHARS)
  checkmate::assert_string(renderer_family, min.chars = 1)
  if (!renderer_family %in% .DV_VALID_RENDERER_FAMILIES)
    warning(paste0(
      "renderer_family '", renderer_family, "' is not a known value. ",
      "Known: ", paste(.DV_VALID_RENDERER_FAMILIES, collapse = ", "), "."
    ))
  checkmate::assert_choice(aspect_ratio, choices = .DV_VALID_ASPECT_RATIOS)
  checkmate::assert_flag(allow_image_download)
  checkmate::assert_flag(allow_data_download)
  if (!is.null(download_access))
    checkmate::assert_choice(download_access, choices = .DV_VALID_ACCESS)
  if (!is.null(download_price_usd))
    checkmate::assert_number(download_price_usd, lower = 0.99)

  data_ref   <- .resolve_data_ref(viz)
  chart_type <- chart_type %||% .infer_chart_type(viz, data_ref)
  # chart_type is advisory in schema v2.1 — any string accepted, warn if unknown
  if (!chart_type %in% .DV_VALID_CHART_TYPES)
    warning(paste0(
      "chart_type '", chart_type, "' is not a known type (advisory, submission proceeds)."
    ))

  structure(
    list(
      order           = as.integer(order),
      label           = label,
      caption         = caption,
      notes           = notes,
      chart_type      = chart_type,
      renderer_family = renderer_family,
      aspect_ratio    = aspect_ratio,
      data_ref        = data_ref,
      download_override = list(
        allow_image_download = allow_image_download,
        allow_data_download  = allow_data_download,
        access               = download_access,
        price_usd            = download_price_usd
      )
    ),
    class = "dv_chart"
  )
}


#' Print a dv_chart object
#'
#' @param x A `dv_chart` object.
#' @param ... Ignored.
#' @return Invisibly returns `x`.
#' @export
print.dv_chart <- function(x, ...) {
  cli::cli_h2("Datavera Chart Object")
  cli::cli_bullets(c(
    "*" = glue::glue("Order:      {x$order}"),
    "*" = glue::glue("Label:      {x$label}"),
    "*" = glue::glue("Renderer:   {x$renderer_family %||% 'unknown'}"),
    "*" = glue::glue("Type:       {x$chart_type %||% 'unknown'}"),
    "*" = glue::glue("Format:     {x$data_ref$format}"),
    "*" = glue::glue("Tool:       {x$data_ref$tool %||% 'unknown'}")
  ))
  invisible(x)
}


# ── dv_asset() ────────────────────────────────────────────────────────────────

#' Build a downloadable asset object
#'
#' @description
#' Creates a structured download asset to be passed to [dv_submit()] via the
#' `assets` argument.  Each asset represents one file that users can download
#' from the dataset page on Datavera.
#'
#' ## Access levels
#'
#' | `access` | Behaviour |
#' |---|---|
#' | `"free"` | Anyone can download immediately |
#' | `"attribution"` | Free, but requires login and auto-cites the author |
#' | `"paid"` | Requires purchase; set `price_usd` |
#' | `"restricted"` | Author approves each download request manually |
#'
#' ## Supported currencies
#'
#' `USD`, `KES` (M-Pesa), `EUR`, `GBP`.  M-Pesa is a first-class payout
#' option for Kenyan and East African creators.
#'
#' @param file `character(1)`. Path to the file to attach.  The file must
#'   exist and must not exceed 100 MB.
#' @param asset_type `character(1)`. One of `"raw_data"`, `"analysis"`,
#'   `"viz_bundle"`, `"viz_single"`, `"full_package"`, `"custom"`.
#' @param label `character(1)`. User-facing label shown on the download
#'   button, e.g. `"Raw CSV — all regions 2010–2024"`.
#' @param access `character(1)`. Access control.  One of `"free"`,
#'   `"attribution"`, `"paid"`, `"restricted"`.  Default `"attribution"`.
#' @param price_usd `numeric(1)` or `NULL`. Required when `access = "paid"`.
#'   Minimum `0.99`.
#' @param currency `character(1)`. ISO 4217 currency code.  One of `"USD"`,
#'   `"KES"`, `"EUR"`, `"GBP"`.  Default `"USD"`.
#' @param attribution_text `character(1)` or `NULL`. Pre-filled citation
#'   string shown to the user on download when `access = "attribution"`.
#'   Defaults to the dataset's `citation` field if omitted.
#'
#' @return An S3 object of class `"dv_asset"` (a named list).  Pass one or
#'   more of these to the `assets` argument of [dv_submit()].
#'
#' @seealso
#'   [dv_chart()] to build chart objects,
#'   [dv_submit()] to submit a complete dataset,
#'   [dv_update_asset()] to change price or access after publication.
#'
#' @export
#'
#' @examples
#' \dontrun{
#' ## ── Free with attribution ────────────────────────────────────────────────
#' asset_csv <- dv_asset(
#'   file             = "data/gdp_data.csv",
#'   asset_type       = "raw_data",
#'   label            = "Raw CSV — all regions 2010–2024",
#'   access           = "attribution",
#'   attribution_text = "World Bank Open Data (CC-BY 4.0). datavera.io/d/..."
#' )
#'
#' ## ── Paid analysis PDF ────────────────────────────────────────────────────
#' asset_pdf <- dv_asset(
#'   file       = "output/gdp_analysis.pdf",
#'   asset_type = "analysis",
#'   label      = "Full editorial analysis (PDF)",
#'   access     = "paid",
#'   price_usd  = 2.99
#' )
#'
#' ## ── Paid full package in KES (M-Pesa) ───────────────────────────────────
#' asset_zip <- dv_asset(
#'   file       = "output/full_package.zip",
#'   asset_type = "full_package",
#'   label      = "Complete dataset + charts + analysis",
#'   access     = "paid",
#'   price_usd  = 350,
#'   currency   = "KES"
#' )
#' }
dv_asset <- function(
    file,
    asset_type,
    label,
    access           = "attribution",
    price_usd        = NULL,
    currency         = "USD",
    attribution_text = NULL
) {
  checkmate::assert_string(file, min.chars = 1)
  checkmate::assert_choice(asset_type, choices = .DV_VALID_ASSET_TYPES)
  checkmate::assert_string(label, min.chars = 1)
  checkmate::assert_choice(access, choices = .DV_VALID_ACCESS)
  checkmate::assert_choice(currency, choices = .DV_VALID_CURRENCIES)

  if (!fs::file_exists(file))
    rlang::abort(glue::glue("Asset file not found: {file}"))

  size_mb <- as.numeric(fs::file_size(file)) / 1e6
  if (size_mb > .DV_MAX_ASSET_MB)
    rlang::abort(glue::glue(
      "Asset file too large ({round(size_mb, 1)} MB). Max {.DV_MAX_ASSET_MB} MB."))

  if (access == "paid") {
    if (is.null(price_usd))
      rlang::abort('price_usd is required when access = "paid".')
    checkmate::assert_number(price_usd, lower = 0.99)
  }

  structure(
    list(
      file_path        = file,
      asset_type       = asset_type,
      label            = label,
      file_format      = .infer_format(file),
      file_size_bytes  = as.numeric(fs::file_size(file)),
      access           = access,
      price_usd        = price_usd,
      currency         = currency,
      pricing_model    = "one_time",
      attribution_text = attribution_text
    ),
    class = "dv_asset"
  )
}


#' Print a dv_asset object
#'
#' @param x A `dv_asset` object.
#' @param ... Ignored.
#' @return Invisibly returns `x`.
#' @export
print.dv_asset <- function(x, ...) {
  cli::cli_h2("Datavera Asset Object")
  cli::cli_bullets(c(
    "*" = glue::glue("Type:    {x$asset_type}"),
    "*" = glue::glue("Label:   {x$label}"),
    "*" = glue::glue("Format:  {x$file_format}"),
    "*" = glue::glue("Access:  {x$access}"),
    "*" = glue::glue("Size:    {round(x$file_size_bytes / 1024, 1)} KB")
  ))
  invisible(x)
}


# ── Internal resolution helpers (not exported) ────────────────────────────────

.resolve_data_ref <- function(viz) {
  # ── File path ────────────────────────────────────────────────────────────
  if (is.character(viz) && length(viz) == 1) {
    if (!fs::file_exists(viz))
      rlang::abort(glue::glue("Viz file not found: {viz}"))
    size_mb <- as.numeric(fs::file_size(viz)) / 1e6
    if (size_mb > .DV_MAX_CHART_MB)
      rlang::abort(glue::glue(
        "Viz file too large ({round(size_mb,1)} MB). Max {.DV_MAX_CHART_MB} MB."))
    ext    <- tolower(tools::file_ext(viz))
    format <- switch(ext,
      html = "html_widget", htm = "html_widget",
      js   = "d3_bundle",
      svg  = "image_url",  png = "image_url",
      rlang::abort(glue::glue(
        "Unsupported file extension '.{ext}'. ",
        "Accepted: .html, .htm, .js, .svg, .png"))
    )
    return(list(
      format          = format,
      file_path       = viz,
      file_size_bytes = as.numeric(fs::file_size(viz)),
      tool            = "file"
    ))
  }

  # ── Vega-Lite spec ───────────────────────────────────────────────────────
  if (is.list(viz) && !is.null(viz[["$schema"]])) {
    return(list(format = "vega_spec", spec = viz, tool = "vega_lite"))
  }

  # ── htmlwidget / plotly / ggiraph ────────────────────────────────────────
  cls <- class(viz)
  if (any(c("plotly", "htmlwidget", "girafe") %in% cls)) {
    tool <- if ("plotly" %in% cls) "plotly_r" else
            if ("girafe" %in% cls) "ggiraph"  else "htmlwidget"

    tmp <- tempfile(fileext = ".html")
    if (!requireNamespace("htmlwidgets", quietly = TRUE))
      rlang::abort("Package 'htmlwidgets' required. Install with: install.packages('htmlwidgets')")
    htmlwidgets::saveWidget(viz, tmp, selfcontained = TRUE)

    size_mb <- as.numeric(fs::file_size(tmp)) / 1e6
    if (size_mb > .DV_MAX_CHART_MB)
      rlang::abort(glue::glue(
        "Serialised widget is {round(size_mb,1)} MB. Max {.DV_MAX_CHART_MB} MB. ",
        "Consider reducing data before building the chart."))

    lib <- switch(tool,
      plotly_r  = "plotly",
      ggiraph   = "ggiraph",
      "htmlwidgets"
    )

    return(list(
      format          = "html_widget",
      file_path       = tmp,
      file_size_bytes = as.numeric(fs::file_size(tmp)),
      tool            = tool,
      tool_version    = as.character(utils::packageVersion(lib)),
      r_session_info  = .r_session_brief()
    ))
  }

  rlang::abort(c(
    "Unsupported viz type.",
    "i" = paste("Received class:", paste(cls, collapse = ", ")),
    "i" = paste("Accepted: plotly, ggplotly result, girafe,",
                "htmlwidget, Vega-Lite list, or a file path (.html/.js/.svg/.png)")
  ))
}

.infer_chart_type <- function(viz, data_ref) {
  if (data_ref$format == "vega_spec") {
    mark <- viz$mark %||% tryCatch(viz$layer[[1]]$mark, error = function(e) NULL)
    if (is.character(mark) && mark %in% .DV_VALID_CHART_TYPES) return(mark)
    return("custom")
  }
  if (identical(data_ref$tool, "plotly_r") && inherits(viz, "plotly")) {
    types <- unique(vapply(
      viz$x$data,
      function(t) if (!is.null(t$type)) t$type else "scatter",
      character(1)
    ))
    return(switch(types[1],
      bar         = "bar",
      scatter     = "scatter",
      scattergeo  = "map",
      choropleth  = "map",
      heatmap     = "table",
      "custom"
    ))
  }
  "custom"
}

.infer_format <- function(file) {
  ext <- toupper(tools::file_ext(file))
  switch(ext,
    CSV     = "CSV",   XLSX = "XLSX", XLS  = "XLSX",
    JSON    = "JSON",  GEOJSON = "GeoJSON",
    SHP     = "Shapefile",
    PDF     = "PDF",   MD   = "MD",
    HTML    = "HTML",  HTM  = "HTML",
    ZIP     = "ZIP",   SVG  = "SVG",  PNG  = "PNG",
    ext
  )
}

.r_session_brief <- function() {
  v <- R.version
  glue::glue("R {v$major}.{v$minor} {v$platform}")
}
