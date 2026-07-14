# ── datavera/R/content_types.R ────────────────────────────────────────────────
# Constructors for the five new content types introduced in v0.2.0:
#   dv_table()     — interactive data tables
#   dv_image()     — static images
#   dv_map()       — interactive maps with geographic metadata
#   dv_animation() — animated visualisations
#   dv_narrative() — text + image story panels
#
# Each function returns a dv_chart S3 object (the same class as dv_chart())
# so it can be passed directly into dv_submit()'s charts argument without
# any changes to the submission pipeline.
#
# Helper: dv_col() — define a single table column
# ─────────────────────────────────────────────────────────────────────────────


# ── Internal helpers ──────────────────────────────────────────────────────────

#' Map pixel dimensions to the nearest standardised Datavera aspect ratio.
#'
#' Rather than storing raw pixel ratios like "1600:900" (which are not in
#' VALID_ASPECT_RATIOS), dv_image() maps pixel dimensions to the closest
#' allowed ratio by comparing the decimal width/height ratio.
#'
#' @param w Numeric. Image width in pixels.
#' @param h Numeric. Image height in pixels.
#' @return Character. One of the VALID_ASPECT_RATIOS values.
#' @keywords internal
.nearest_aspect_ratio <- function(w, h) {
  if (h == 0) return("16:9")
  r <- w / h
  if      (r <= 0.60) "9:16"
  else if (r <= 0.80) "3:4"
  else if (r <= 1.10) "1:1"
  else if (r <= 1.45) "4:3"
  else                "16:9"
}

# ══════════════════════════════════════════════════════════════════════════════
# dv_table() — interactive data tables
# ══════════════════════════════════════════════════════════════════════════════

#' Submit a styled, interactive data table
#'
#' @description
#' Creates a Datavera chart object wrapping a data table.  Accepts objects
#' from the most popular R table libraries and applies a Datavera CSS theme
#' for consistent presentation on the platform.
#'
#' ## Supported `tbl` types
#'
#' | Input | Library | Notes |
#' |---|---|---|
#' | `datatables` / `DT` | **DT** | `DT::datatable()` |
#' | `reactable` | **reactable** | `reactable::reactable()` |
#' | `gt_tbl` | **gt** | `gt::gt()` |
#' | `htmlwidget` | **htmlwidgets** | any htmlwidgets table |
#' | `data.frame` / `tibble` | base / **tibble** | rendered with DT defaults |
#' | `character(1)` | — | path to a `.html` table file |
#'
#' ## Table styles
#'
#' The `table_style` argument applies a Datavera CSS theme:
#'
#' | Style | Description |
#' |---|---|
#' | `"default"` | Datavera standard — clean with subtle borders |
#' | `"minimal"` | Borders only, no background colour |
#' | `"striped"` | Alternating row shading |
#' | `"compact"` | Reduced row height and font size for dense data |
#' | `"branded"` | Coral/amber palette applied to header row |
#'
#' @param tbl Table object or data frame.  See supported types above.
#' @param order `integer(1)`. Display order within the dataset (1-indexed).
#' @param label `character(1)`. Short label shown above the table.
#'   Max 60 characters.
#' @param caption `character(1)` or `NULL`. Caption shown below the table.
#'   Max 300 characters.
#' @param columns `list` or `NULL`. Optional list of [dv_col()] objects
#'   defining column labels, types, and formatting.  If `NULL`, column
#'   definitions are inferred from the data.
#' @param table_style `character(1)`. CSS theme applied by Datavera.  One of
#'   `"default"`, `"minimal"`, `"striped"`, `"compact"`, `"branded"`.
#'   Default `"default"`.
#' @param paginate `logical(1)`. Whether to enable pagination.
#'   Default `TRUE`.
#' @param page_size `integer(1)`. Number of rows per page when
#'   `paginate = TRUE`.  Default `10L`.
#' @param searchable `logical(1)`. Whether to show a global search box.
#'   Default `TRUE`.
#' @param sortable `logical(1)`. Whether column headers are clickable for
#'   sorting.  Default `TRUE`.
#' @param allow_image_download `logical(1)`. Allow PNG export of this table.
#'   Default `TRUE`.
#' @param allow_data_download `logical(1)`. Allow CSV/XLSX export of the
#'   underlying data.  Default `FALSE`.
#' @param download_access `character(1)` or `NULL`. Override dataset-level
#'   download access for this table.
#' @param download_price_usd `numeric(1)` or `NULL`. Override price for
#'   this table.  `NULL` inherits the dataset price.
#'
#' @return An S3 object of class `"dv_chart"` with `chart_type = "table"`.
#'
#' @seealso [dv_col()] to define column metadata, [dv_chart()] for standard
#'   chart objects, [dv_submit()] to submit a complete dataset.
#'
#' @export
#'
#' @examples
#' \dontrun{
#' ## ── From a data frame (DT defaults) ─────────────────────────────────────
#' tbl1 <- dv_table(
#'   tbl     = mtcars,
#'   order   = 1,
#'   label   = "Motor Trend Car Road Tests",
#'   caption = "32 cars from the 1974 Motor Trend magazine.",
#'   table_style = "striped"
#' )
#'
#' ## ── From DT::datatable() with column definitions ─────────────────────────
#' library(DT)
#' dt <- datatable(iris, options = list(pageLength = 5))
#'
#' tbl2 <- dv_table(
#'   tbl   = dt,
#'   order = 2,
#'   label = "Iris flower measurements",
#'   columns = list(
#'     dv_col("Sepal.Length", label = "Sepal length", type = "number",
#'            format = "0.0"),
#'     dv_col("Species",      label = "Species",      type = "badge")
#'   ),
#'   table_style = "branded"
#' )
#'
#' ## ── From reactable::reactable() ──────────────────────────────────────────
#' library(reactable)
#' rt <- reactable(mtcars, striped = TRUE, highlight = TRUE)
#' tbl3 <- dv_table(tbl = rt, order = 3, label = "mtcars reactable")
#'
#' ## ── From gt::gt() ────────────────────────────────────────────────────────
#' library(gt)
#' gt_tbl <- gt(head(mtcars)) |>
#'   tab_header(title = "Motor Trend Cars") |>
#'   opt_stylize(style = 6)
#' tbl4 <- dv_table(tbl = gt_tbl, order = 4, label = "gt styled table",
#'                  table_style = "branded")
#' }
dv_table <- function(
    tbl                = NULL,
    order,
    label,
    caption            = NULL,
    columns            = NULL,
    table_style        = NULL,
    style              = NULL,
    data               = NULL,
    paginate           = TRUE,
    page_size          = 10L,
    searchable         = TRUE,
    sortable           = TRUE,
    allow_image_download = TRUE,
    allow_data_download  = FALSE,
    download_access    = NULL,
    download_price_usd = NULL
) {
  # ── Aliases: data= and style= are accepted names ─────────────────────────
  if (is.null(tbl) && !is.null(data)) tbl <- data
  if (is.null(tbl))
    rlang::abort("A data frame must be supplied via `tbl` or `data`.")
  if (is.null(table_style) && !is.null(style)) table_style <- style
  if (is.null(table_style)) table_style <- "default"

  # ── Validate scalar args ──────────────────────────────────────────────────
  checkmate::assert_number(order, lower = 1)
  checkmate::assert_string(label, min.chars = 1, max.chars = .DV_MAX_LABEL_CHARS)
  if (!is.null(caption))
    checkmate::assert_string(caption)  # no character limit
  checkmate::assert_choice(table_style, choices = .DV_VALID_TABLE_STYLES)
  checkmate::assert_flag(paginate)
  checkmate::assert_count(page_size, positive = TRUE)
  checkmate::assert_flag(searchable)
  checkmate::assert_flag(sortable)
  checkmate::assert_flag(allow_image_download)
  checkmate::assert_flag(allow_data_download)
  if (!is.null(download_access))
    checkmate::assert_choice(download_access, choices = .DV_VALID_ACCESS)
  if (!is.null(download_price_usd))
    checkmate::assert_number(download_price_usd, lower = 0.99)

  # ── Validate column definitions ───────────────────────────────────────────
  if (!is.null(columns)) {
    if (!is.list(columns))
      rlang::abort("columns must be a list of dv_col() objects.")
    if (length(columns) > .DV_MAX_COLS)
      rlang::abort(glue::glue("Too many columns ({length(columns)}). Max {.DV_MAX_COLS}."))
    bad <- !vapply(columns, inherits, logical(1), "dv_col")
    if (any(bad))
      rlang::abort(glue::glue(
        "{sum(bad)} item(s) in columns are not dv_col() objects. ",
        "Use dv_col() to define each column."))
  }

  # ── Resolve tbl → data_ref ────────────────────────────────────────────────
  data_ref <- .resolve_table_ref(tbl)

  # ── Build table_meta ──────────────────────────────────────────────────────
  table_meta <- Filter(Negate(is.null), list(
    style       = table_style,
    paginate    = paginate,
    page_size   = as.integer(page_size),
    searchable  = searchable,
    sortable    = sortable,
    columns     = if (!is.null(columns))
                    lapply(columns, function(c) unclass(c)) else NULL
  ))

  structure(
    list(
      order           = as.integer(order),
      label           = label,
      caption         = caption,
      chart_type      = "table",
      renderer_family = "table",
      aspect_ratio    = "auto",
      data_ref   = data_ref,
      table_meta = table_meta,
      download_override = list(
        allow_image_download = allow_image_download,
        allow_data_download  = allow_data_download,
        access    = download_access,
        price_usd = download_price_usd
      )
    ),
    class = "dv_chart"
  )
}


# ── dv_col() ─────────────────────────────────────────────────────────────────

#' Define a table column for use in [dv_table()]
#'
#' @description
#' Creates a column definition object that controls how a single column is
#' labelled, typed, and formatted when rendered in the Datavera table viewer.
#' Pass a `list` of `dv_col()` objects to the `columns` argument of
#' [dv_table()].
#'
#' ## Column types
#'
#' | `type` | Rendered as |
#' |---|---|
#' | `"text"` | Plain string |
#' | `"number"` | Right-aligned numeric |
#' | `"integer"` | Integer (no decimals) |
#' | `"percent"` | Number + `%` suffix |
#' | `"currency"` | Number with currency symbol |
#' | `"date"` | Formatted date string |
#' | `"datetime"` | Formatted datetime string |
#' | `"boolean"` | ✓ / ✗ icons |
#' | `"badge"` | Colour-coded category badge |
#' | `"sparkline"` | Inline mini chart (requires list column) |
#'
#' @param name `character(1)`. Column name as it appears in the data (the
#'   R variable name or data frame column name).
#' @param label `character(1)` or `NULL`. Display label shown in the column
#'   header.  Defaults to `name` if omitted.
#' @param type `character(1)`. Column data type hint.  One of the values in
#'   the table above.  Default `"text"`.
#' @param format `character(1)` or `NULL`. Format string passed to the
#'   renderer.  For numbers: a `sprintf`-style format such as `"%.2f"` or
#'   a numeral.js pattern such as `"0,0.00"`.  For dates: a strftime
#'   pattern such as `"%d %b %Y"`.
#' @param width `character(1)` or `NULL`. CSS width string, e.g. `"120px"`,
#'   `"10%"`.  `NULL` auto-sizes.
#' @param align `character(1)`. Column alignment: `"left"`, `"center"`, or
#'   `"right"`.  Default `"left"`.
#' @param sortable `logical(1)`. Override the table-level `sortable` setting
#'   for this column only.  Default `TRUE`.
#' @param searchable `logical(1)`. Include this column in the global search
#'   index.  Default `TRUE`.
#' @param sticky `logical(1)`. Pin this column to the left when the table
#'   scrolls horizontally.  Default `FALSE`.
#'
#' @return An S3 object of class `"dv_col"` (a named list).
#'
#' @seealso [dv_table()]
#'
#' @export
#'
#' @examples
#' \dontrun{
#' col1 <- dv_col("gdp_growth", label = "GDP growth (%)",
#'                type = "percent", format = "%.1f", align = "right")
#' col2 <- dv_col("region",     label = "Region",
#'                type = "badge",   sticky = TRUE)
#' col3 <- dv_col("year",       label = "Year",
#'                type = "integer", width = "80px")
#'
#' tbl <- dv_table(
#'   tbl     = my_df,
#'   order   = 1,
#'   label   = "GDP by Region",
#'   columns = list(col1, col2, col3)
#' )
#' }
dv_col <- function(
    name,
    label      = NULL,
    type       = "text",
    format     = NULL,
    width      = NULL,
    align      = "left",
    sortable   = TRUE,
    searchable = TRUE,
    sticky     = FALSE
) {
  checkmate::assert_string(name, min.chars = 1)
  if (!is.null(label))   checkmate::assert_string(label,  min.chars = 1)
  if (!is.null(format))  checkmate::assert_string(format, min.chars = 1)
  if (!is.null(width))   checkmate::assert_string(width,  min.chars = 1)
  checkmate::assert_choice(type,  choices = .DV_VALID_COL_TYPES)
  checkmate::assert_choice(align, choices = c("left", "center", "right"))
  checkmate::assert_flag(sortable)
  checkmate::assert_flag(searchable)
  checkmate::assert_flag(sticky)

  structure(
    Filter(Negate(is.null), list(
      name       = name,
      label      = label %||% name,
      type       = type,
      format     = format,
      width      = width,
      align      = align,
      sortable   = sortable,
      searchable = searchable,
      sticky     = sticky
    )),
    class = "dv_col"
  )
}

#' Print a dv_col object
#' @param x A `dv_col` object.
#' @param ... Ignored.
#' @return Invisibly returns `x`.
#' @export
print.dv_col <- function(x, ...) {
  cli::cli_bullets(c(
    "*" = glue::glue("Column: {x$name}  [{x$type}]  align={x$align}")
  ))
  invisible(x)
}


# ══════════════════════════════════════════════════════════════════════════════
# dv_image() — static images
# ══════════════════════════════════════════════════════════════════════════════

#' Submit a static image as a Datavera chart
#'
#' @description
#' Wraps a static image file (PNG, JPEG, SVG, WEBP, PDF, or GIF) into a
#' Datavera chart object with structured accessibility and attribution
#' metadata.
#'
#' Use `dv_image()` for:
#' - ggplot2 / matplotlib / Excel exports saved as PNG or SVG
#' - Infographics and annotated figures
#' - Diagrams, flow charts, or photographs used as supporting visuals
#'
#' For interactive visualisations, use [dv_chart()] instead.
#'
#' @param path `character(1)`. Path to the image file.  Must exist and must
#'   not exceed 10 MB.  Accepted extensions: `.png`, `.jpg`, `.jpeg`,
#'   `.svg`, `.webp`, `.pdf`, `.gif`.
#' @param order `integer(1)`. Display order within the dataset (1-indexed).
#' @param label `character(1)`. Short label shown above the image.
#'   Max 60 characters.
#' @param alt_text `character(1)`. Descriptive text for screen readers and
#'   when the image fails to load.  Max 200 characters.  **Strongly
#'   recommended** — improves accessibility and quality score.
#' @param caption `character(1)` or `NULL`. Caption shown below the image.
#'   Max 300 characters.
#' @param source_credit `character(1)` or `NULL`. Attribution line for the
#'   image, e.g. `"Chart: Datavera · Source: World Bank 2024"`.
#' @param width_px `integer(1)` or `NULL`. Native width of the image in
#'   pixels.  Used by the renderer to allocate layout space.
#' @param height_px `integer(1)` or `NULL`. Native height of the image in
#'   pixels.
#' @param dpi `integer(1)` or `NULL`. Dots per inch of a raster image.
#'   Informational only; does not affect rendering.  Default `72L`.
#' @param allow_image_download `logical(1)`. Allow users to download this
#'   image file.  Default `TRUE`.
#' @param download_access `character(1)` or `NULL`. Override dataset-level
#'   download access for this image.
#' @param download_price_usd `numeric(1)` or `NULL`. Override download price.
#'
#' @return An S3 object of class `"dv_chart"` with `chart_type = "image"`.
#'
#' @seealso [dv_chart()] for interactive charts, [dv_animation()] for
#'   animated content.
#'
#' @export
#'
#' @examples
#' \dontrun{
#' ## ── ggplot2 export ───────────────────────────────────────────────────────
#' library(ggplot2)
#' p <- ggplot(mpg, aes(displ, hwy, colour = class)) +
#'   geom_point() + theme_minimal()
#' ggsave("output/mpg_scatter.png", p, width = 10, height = 6, dpi = 150)
#'
#' img1 <- dv_image(
#'   path          = "output/mpg_scatter.png",
#'   order         = 1,
#'   label         = "Engine displacement vs highway MPG",
#'   alt_text      = "Scatter plot showing highway miles per gallon on the y-axis
#'                    and engine displacement on the x-axis, coloured by vehicle class.",
#'   caption       = "SUVs and pickups cluster at high displacement, low MPG.",
#'   source_credit = "Chart: Datavera · Source: EPA via ggplot2::mpg",
#'   width_px      = 1500L,
#'   height_px     = 900L,
#'   dpi           = 150L
#' )
#'
#' ## ── SVG infographic ──────────────────────────────────────────────────────
#' img2 <- dv_image(
#'   path     = "output/infographic.svg",
#'   order    = 2,
#'   label    = "Data pipeline overview",
#'   alt_text = "Flow diagram showing data collection, cleaning, and visualisation steps."
#' )
#' }
dv_image <- function(
    path,
    order,
    label,
    alt_text           = NULL,
    caption            = NULL,
    source_credit      = NULL,
    width_px           = NULL,
    height_px          = NULL,
    dpi                = NULL,
    allow_image_download = TRUE,
    download_access    = NULL,
    download_price_usd = NULL
) {
  checkmate::assert_string(path,  min.chars = 1)
  checkmate::assert_number(order, lower = 1)
  checkmate::assert_string(label, min.chars = 1, max.chars = .DV_MAX_LABEL_CHARS)
  if (!is.null(alt_text))
    checkmate::assert_string(alt_text,      max.chars = .DV_MAX_ALT_TEXT_CHARS)
  if (!is.null(caption))
    checkmate::assert_string(caption)  # no character limit
  if (!is.null(source_credit))
    checkmate::assert_string(source_credit, min.chars = 1)
  if (!is.null(width_px))  checkmate::assert_count(width_px,  positive = TRUE)
  if (!is.null(height_px)) checkmate::assert_count(height_px, positive = TRUE)
  if (!is.null(dpi))       checkmate::assert_count(dpi,       positive = TRUE)
  checkmate::assert_flag(allow_image_download)
  if (!is.null(download_access))
    checkmate::assert_choice(download_access, choices = .DV_VALID_ACCESS)
  if (!is.null(download_price_usd))
    checkmate::assert_number(download_price_usd, lower = 0.99)

  if (!fs::file_exists(path))
    rlang::abort(glue::glue("Image file not found: {path}"))

  ext <- tolower(tools::file_ext(path))
  if (!ext %in% .DV_VALID_IMAGE_FORMATS)
    rlang::abort(glue::glue(
      "Unsupported image format '.{ext}'. ",
      "Accepted: {paste(.DV_VALID_IMAGE_FORMATS, collapse=', ')}."))

  size_mb <- as.numeric(fs::file_size(path)) / 1e6
  if (size_mb > .DV_MAX_IMAGE_MB)
    rlang::abort(glue::glue(
      "Image file is too large ({round(size_mb,1)} MB). ",
      "Max {.DV_MAX_IMAGE_MB} MB. ",
      "Consider exporting at a lower DPI or using SVG for vector graphics."))

  if (is.null(alt_text)) {
    rlang::warn(
      "alt_text is missing. Adding alt_text improves accessibility and quality score.")
  }

  data_ref <- list(
    format          = "image",
    file_path       = path,
    file_format     = toupper(ext),
    file_size_bytes = as.numeric(fs::file_size(path)),
    tool            = "file"
  )

  image_meta <- Filter(Negate(is.null), list(
    alt_text      = alt_text,
    source_credit = source_credit,
    width_px      = if (!is.null(width_px))  as.integer(width_px)  else NULL,
    height_px     = if (!is.null(height_px)) as.integer(height_px) else NULL,
    dpi           = if (!is.null(dpi))       as.integer(dpi)       else NULL
  ))

  structure(
    list(
      order        = as.integer(order),
      label        = label,
      caption      = caption,
      renderer_family = "image",  # binding contract v2.1
    chart_type   = "image",
      aspect_ratio = if (!is.null(width_px) && !is.null(height_px))
                       .nearest_aspect_ratio(width_px, height_px) else "auto",
      data_ref     = data_ref,
      image_meta   = image_meta,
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
# dv_map() — interactive maps with geographic metadata
# ══════════════════════════════════════════════════════════════════════════════

#' Submit an interactive map with geographic metadata
#'
#' @description
#' Wraps a map object into a Datavera chart with explicit geographic
#' metadata — bounding box, centre coordinates, zoom level, CRS, and base
#' layer.  This metadata is used by the platform to display a geographic
#' preview thumbnail and to power the Maps category feed.
#'
#' ## Supported map types
#'
#' | Input | Library | Notes |
#' |---|---|---|
#' | `leaflet` | **leaflet** | `leaflet::leaflet()` |
#' | `mapview` | **mapview** | `mapview::mapview()` |
#' | `tmap` | **tmap** | `tmap::tmap_leaflet()` output |
#' | `htmlwidget` | **htmlwidgets** | any htmlwidgets map |
#' | `character(1)` | — | path to a `.html` map file |
#'
#' @param map Map object.  See supported types above.
#' @param order `integer(1)`. Display order within the dataset (1-indexed).
#' @param label `character(1)`. Short label shown above the map.
#'   Max 60 characters.
#' @param caption `character(1)` or `NULL`. Caption shown below the map.
#' @param bbox `numeric(4)` or `NULL`. Bounding box as
#'   `c(lon_min, lat_min, lon_max, lat_max)` in WGS84 decimal degrees.
#'   e.g. `c(33.9, -4.7, 41.9, 4.6)` for Kenya.
#' @param centre `numeric(2)` or `NULL`. Map centre as `c(longitude, latitude)`
#'   in WGS84 decimal degrees.
#' @param zoom `integer(1)` or `NULL`. Initial zoom level (0 = world,
#'   18 = building level).
#' @param crs `character(1)` or `NULL`. Coordinate reference system.
#'   Default `"EPSG:4326"` (WGS84).  Use `"EPSG:3857"` for Web Mercator.
#' @param base_layer `character(1)`. Base tile provider.  One of
#'   `"openstreetmap"`, `"carto-light"`, `"carto-dark"`, `"stamen-toner"`,
#'   `"esri-world"`, `"mapbox-streets"`, `"mapbox-satellite"`, `"custom"`.
#'   Default `"openstreetmap"`.
#' @param base_layer_url `character(1)` or `NULL`. Custom tile URL template
#'   when `base_layer = "custom"`, e.g.
#'   `"https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png"`.
#' @param allow_image_download `logical(1)`. Allow PNG export.  Default `TRUE`.
#' @param download_access `character(1)` or `NULL`. Override download access.
#' @param download_price_usd `numeric(1)` or `NULL`. Override download price.
#'
#' @return An S3 object of class `"dv_chart"` with `chart_type = "map"`.
#'
#' @seealso [dv_chart()] for non-map interactive charts.
#'
#' @export
#'
#' @examples
#' \dontrun{
#' library(leaflet)
#'
#' m <- leaflet() |>
#'   addTiles() |>
#'   setView(lng = 36.8, lat = -1.3, zoom = 7) |>
#'   addCircleMarkers(lng = 36.8, lat = -1.3,
#'                    label = "Nairobi", radius = 8, color = "#FF5C3A")
#'
#' map1 <- dv_map(
#'   map        = m,
#'   order      = 1,
#'   label      = "Kenya county capitals",
#'   caption    = "Population centres > 100,000. Source: KNBS 2019.",
#'   bbox       = c(33.9, -4.7, 41.9, 4.6),
#'   centre     = c(37.9, 0.0),
#'   zoom       = 6L,
#'   base_layer = "carto-light"
#' )
#'
#' ## ── From a file path ─────────────────────────────────────────────────────
#' map2 <- dv_map(
#'   map    = "output/africa_choropleth.html",
#'   order  = 2,
#'   label  = "Africa GDP per capita",
#'   bbox   = c(-18.0, -35.0, 52.0, 38.0),
#'   centre = c(17.0, 2.0),
#'   zoom   = 3L
#' )
#' }
dv_map <- function(
    map,
    order,
    label,
    caption            = NULL,
    bbox               = NULL,
    centre             = NULL,
    zoom               = NULL,
    crs                = "EPSG:4326",
    base_layer         = "openstreetmap",
    base_layer_url     = NULL,
    allow_image_download = TRUE,
    download_access    = NULL,
    download_price_usd = NULL
) {
  checkmate::assert_number(order, lower = 1)
  checkmate::assert_string(label, min.chars = 1, max.chars = .DV_MAX_LABEL_CHARS)
  if (!is.null(caption))
    checkmate::assert_string(caption)  # no character limit
  if (!is.null(bbox)) {
    checkmate::assert_numeric(bbox, len = 4)
    if (bbox[1] >= bbox[3] || bbox[2] >= bbox[4])
      rlang::abort("bbox must be c(lon_min, lat_min, lon_max, lat_max) with min < max.")
    if (any(abs(bbox[c(1,3)]) > 180))
      rlang::abort("Longitude values in bbox must be in [-180, 180].")
    if (any(abs(bbox[c(2,4)]) > 90))
      rlang::abort("Latitude values in bbox must be in [-90, 90].")
  }
  if (!is.null(centre)) {
    checkmate::assert_numeric(centre, len = 2)
    if (abs(centre[1]) > 180) rlang::abort("centre longitude must be in [-180, 180].")
    if (abs(centre[2]) > 90)  rlang::abort("centre latitude must be in [-90, 90].")
  }
  if (!is.null(zoom))
    checkmate::assert_int(as.integer(zoom), lower = 0L, upper = 22L)
  checkmate::assert_string(crs, min.chars = 1)
  checkmate::assert_choice(base_layer, choices = .DV_VALID_MAP_PROVIDERS)
  if (base_layer == "custom" && is.null(base_layer_url))
    rlang::abort('base_layer_url is required when base_layer = "custom".')
  if (!is.null(base_layer_url))
    checkmate::assert_string(base_layer_url, min.chars = 10)
  checkmate::assert_flag(allow_image_download)
  if (!is.null(download_access))
    checkmate::assert_choice(download_access, choices = .DV_VALID_ACCESS)
  if (!is.null(download_price_usd))
    checkmate::assert_number(download_price_usd, lower = 0.99)

  # ── Resolve map → data_ref ────────────────────────────────────────────────
  data_ref <- .resolve_data_ref(map)   # reuse existing htmlwidget resolver

  # Warn if no bbox — this helps discoverability
  if (is.null(bbox)) {
    rlang::warn(
      "No bbox supplied for map. Adding a bounding box improves geographic discoverability.")
  }

  map_meta <- Filter(Negate(is.null), list(
    bbox           = if (!is.null(bbox))   as.numeric(bbox)   else NULL,
    centre         = if (!is.null(centre)) as.numeric(centre) else NULL,
    zoom           = if (!is.null(zoom))   as.integer(zoom)   else NULL,
    crs            = crs,
    base_layer     = base_layer,
    base_layer_url = base_layer_url
  ))

  structure(
    list(
      order        = as.integer(order),
      label        = label,
      caption      = caption,
      renderer_family = "html_widget",  # binding contract v2.1
    chart_type   = "map",
      aspect_ratio = "16:9",
      data_ref     = data_ref,
      map_meta     = map_meta,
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
# dv_animation() — animated visualisations
# ══════════════════════════════════════════════════════════════════════════════

#' Submit an animated visualisation
#'
#' @description
#' Wraps an animated chart or map into a Datavera chart object.  Supports
#' self-contained HTML animations (gganimate rendered via `animate()`,
#' plotly animations), GIF, MP4, and WEBM files.
#'
#' ## Supported formats
#'
#' | Format | File types | Notes |
#' |---|---|---|
#' | `"html"` | `.html`, `.htm` | Self-contained; preferred for interactivity |
#' | `"gif"` | `.gif` | Works everywhere; larger file sizes |
#' | `"mp4"` | `.mp4` | Compressed; best for long animations |
#' | `"webm"` | `.webm` | Open format; smaller than MP4 |
#'
#' @param anim Animated object or file path.  Accepted R objects:
#'   - `gganim` — from `gganimate::gganimate()` (rendered via
#'     `gganimate::animate(anim, renderer = gganimate::htmltools_renderer())`)
#'   - `htmlwidget` — any htmlwidgets animation (plotly, etc.)
#'   - `character(1)` — path to a `.html`, `.gif`, `.mp4`, or `.webm` file
#' @param order `integer(1)`. Display order within the dataset (1-indexed).
#' @param label `character(1)`. Short label. Max 60 characters.
#' @param caption `character(1)` or `NULL`. Caption. Max 300 characters.
#' @param fps `integer(1)` or `NULL`. Frames per second.  Informational;
#'   not used for HTML format.
#' @param duration_sec `numeric(1)` or `NULL`. Total duration in seconds.
#' @param loop `logical(1)`. Whether the animation loops.  Default `TRUE`.
#' @param autoplay `logical(1)`. Whether the animation plays on load.
#'   Default `TRUE`.
#' @param allow_image_download `logical(1)`. Allow download of the animation
#'   file.  Default `TRUE`.
#' @param download_access `character(1)` or `NULL`. Override download access.
#' @param download_price_usd `numeric(1)` or `NULL`. Override download price.
#'
#' @return An S3 object of class `"dv_chart"` with `chart_type = "animation"`.
#'
#' @seealso [dv_chart()] for static interactive charts.
#'
#' @export
#'
#' @examples
#' \dontrun{
#' ## ── gganimate HTML output ────────────────────────────────────────────────
#' library(ggplot2)
#' library(gganimate)
#'
#' p <- ggplot(gapminder::gapminder,
#'             aes(gdpPercap, lifeExp, size = pop, colour = continent)) +
#'   geom_point(alpha = 0.7) +
#'   scale_x_log10() +
#'   labs(title = "Year: {frame_time}") +
#'   transition_time(year) +
#'   ease_aes("linear")
#'
#' anim_html <- animate(p, renderer = htmltools_renderer(),
#'                      nframes = 100, fps = 10,
#'                      width = 800, height = 500)
#' htmlwidgets::saveWidget(anim_html, "output/gapminder.html",
#'                         selfcontained = TRUE)
#'
#' anim1 <- dv_animation(
#'   anim         = "output/gapminder.html",
#'   order        = 1,
#'   label        = "Gapminder: life expectancy vs GDP 1952–2007",
#'   caption      = "Bubble size = population. Data: Gapminder Foundation.",
#'   fps          = 10L,
#'   duration_sec = 10,
#'   loop         = TRUE,
#'   autoplay     = TRUE
#' )
#'
#' ## ── GIF file ─────────────────────────────────────────────────────────────
#' anim_gif <- animate(p, renderer = gifski_renderer("output/gapminder.gif"),
#'                     nframes = 100, fps = 10)
#' anim2 <- dv_animation(
#'   anim         = "output/gapminder.gif",
#'   order        = 2,
#'   label        = "Gapminder GIF",
#'   fps          = 10L,
#'   duration_sec = 10
#' )
#' }
dv_animation <- function(
    anim,
    order,
    label,
    caption            = NULL,
    fps                = NULL,
    duration_sec       = NULL,
    loop               = TRUE,
    autoplay           = TRUE,
    allow_image_download = TRUE,
    download_access    = NULL,
    download_price_usd = NULL
) {
  checkmate::assert_number(order, lower = 1)
  checkmate::assert_string(label, min.chars = 1, max.chars = .DV_MAX_LABEL_CHARS)
  if (!is.null(caption))
    checkmate::assert_string(caption)  # no character limit
  if (!is.null(fps))
    checkmate::assert_count(as.integer(fps), positive = TRUE)
  if (!is.null(duration_sec))
    checkmate::assert_number(duration_sec, lower = 0)
  checkmate::assert_flag(loop)
  checkmate::assert_flag(autoplay)
  checkmate::assert_flag(allow_image_download)
  if (!is.null(download_access))
    checkmate::assert_choice(download_access, choices = .DV_VALID_ACCESS)
  if (!is.null(download_price_usd))
    checkmate::assert_number(download_price_usd, lower = 0.99)

  data_ref <- .resolve_anim_ref(anim)

  anim_meta <- Filter(Negate(is.null), list(
    fps          = if (!is.null(fps)) as.integer(fps) else NULL,
    duration_sec = duration_sec,
    loop         = loop,
    autoplay     = autoplay
  ))

  structure(
    list(
      order        = as.integer(order),
      label        = label,
      caption      = caption,
      renderer_family = "animation",  # binding contract v2.1
    chart_type   = "animation",
      aspect_ratio = "16:9",
      data_ref     = data_ref,
      anim_meta    = anim_meta,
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
# dv_narrative() — text + image story panels
# ══════════════════════════════════════════════════════════════════════════════

#' Submit a narrative text panel
#'
#' @description
#' Creates a structured data-journalism story panel combining Markdown text
#' with an optional header image, pull quote, and layout hint.  Narrative
#' panels are rendered as styled article sections between other charts in
#' the dataset carousel.
#'
#' Use `dv_narrative()` to:
#' - Provide extended context between charts (e.g. "What happened in 2008?")
#' - Present methodology notes in a readable, styled format
#' - Include infographic-style text callouts
#'
#' @param body `character(1)`. The narrative text in Markdown.  Max 10,000
#'   characters.  Supports headings, bold, italic, bullet lists, and links.
#' @param order `integer(1)`. Display order within the dataset (1-indexed).
#' @param label `character(1)`. Short label shown in the dataset navigation.
#'   Max 60 characters.
#' @param caption `character(1)` or `NULL`. Optional subtitle shown below
#'   the label.  Max 300 characters.
#' @param header_image `character(1)` or `NULL`. Path to an image file shown
#'   at the top of the panel.  Accepted formats: `.png`, `.jpg`, `.svg`,
#'   `.webp`.  Max 10 MB.
#' @param header_image_alt `character(1)` or `NULL`. Alt text for the header
#'   image.  Required when `header_image` is supplied.  Max 200 characters.
#' @param pull_quote `character(1)` or `NULL`. A highlighted quote or
#'   callout displayed prominently in the panel.  Max 300 characters.
#' @param layout `character(1)`. Panel layout hint.  One of:
#'   - `"text-only"` — body text only, no image
#'   - `"text-image-right"` — header image floated right
#'   - `"text-image-left"` — header image floated left
#'   - `"full-width"` — header image spans full width, body below
#'   Default `"text-only"`.
#'
#' @return An S3 object of class `"dv_chart"` with `chart_type = "narrative"`.
#'
#' @seealso [dv_chart()] for interactive charts, [dv_image()] for standalone
#'   images.
#'
#' @export
#'
#' @examples
#' \dontrun{
#' ## ── Methodology note ─────────────────────────────────────────────────────
#' note1 <- dv_narrative(
#'   body  = "## About this dataset\n\nGDP figures are sourced from the
#'   **World Bank Open Data API** and adjusted for purchasing power parity
#'   (PPP) in constant 2015 USD.\n\n### Key caveats\n\n- Data for 2023–2024
#'   are preliminary estimates.\n- Small island states (population < 100,000)
#'   are excluded.",
#'   order = 2,
#'   label = "Methodology"
#' )
#'
#' ## ── Full layout with header image ─────────────────────────────────────────
#' note2 <- dv_narrative(
#'   body = "## The 2008 inflection point\n\nThe global financial crisis
#'   caused the sharpest synchronised contraction since the Great Depression...",
#'   order       = 3,
#'   label       = "Context: 2008 crisis",
#'   header_image     = "images/crisis_2008.png",
#'   header_image_alt = "Graph showing synchronised GDP contraction across regions in 2008–2009.",
#'   pull_quote  = "The sharpest synchronised contraction since the 1930s.",
#'   layout      = "full-width"
#' )
#' }
dv_narrative <- function(
    body,
    order,
    label,
    caption           = NULL,
    header_image      = NULL,
    header_image_alt  = NULL,
    pull_quote        = NULL,
    layout            = "text-only"
) {
  checkmate::assert_string(body,  min.chars = 1, max.chars = .DV_MAX_NARRATIVE_CHARS)
  checkmate::assert_number(order, lower = 1)
  checkmate::assert_string(label, min.chars = 1, max.chars = .DV_MAX_LABEL_CHARS)
  if (!is.null(caption))
    checkmate::assert_string(caption)  # no character limit
  checkmate::assert_choice(layout, choices = .DV_VALID_NARRATIVE_LAYOUTS)

  # ── Header image validation ───────────────────────────────────────────────
  if (!is.null(header_image)) {
    checkmate::assert_string(header_image, min.chars = 1)
    if (!fs::file_exists(header_image))
      rlang::abort(glue::glue("Header image not found: {header_image}"))
    img_ext <- tolower(tools::file_ext(header_image))
    if (!img_ext %in% c("png", "jpg", "jpeg", "svg", "webp"))
      rlang::abort(glue::glue(
        "Unsupported header image format '.{img_ext}'. ",
        "Accepted: .png, .jpg, .jpeg, .svg, .webp."))
    size_mb <- as.numeric(fs::file_size(header_image)) / 1e6
    if (size_mb > .DV_MAX_IMAGE_MB)
      rlang::abort(glue::glue(
        "Header image too large ({round(size_mb,1)} MB). Max {.DV_MAX_IMAGE_MB} MB."))
    if (is.null(header_image_alt)) {
      cli::cli_alert_warning(
        "header_image_alt is missing. Alt text is required for accessibility.")
    } else {
      checkmate::assert_string(header_image_alt, max.chars = .DV_MAX_ALT_TEXT_CHARS)
    }
  }
  if (!is.null(pull_quote))
    checkmate::assert_string(pull_quote)  # no character limit

  if (layout != "text-only" && is.null(header_image))
    rlang::warn(glue::glue(
      "layout = '{layout}' expects a header_image. ",
      "The panel will fall back to 'text-only' layout without one."))

  # ── Build data_ref ────────────────────────────────────────────────────────
  # Narrative bodies are stored inline as markdown text, not as a file.
  data_ref <- list(
    format = "narrative",
    body   = body,
    tool   = "markdown"
  )

  # Optional header image as a file reference
  if (!is.null(header_image)) {
    data_ref$header_image_path   <- header_image
    data_ref$header_image_format <- toupper(tools::file_ext(header_image))
    data_ref$header_image_size   <- as.numeric(fs::file_size(header_image))
  }

  narrative_meta <- Filter(Negate(is.null), list(
    layout           = layout,
    pull_quote       = pull_quote,
    header_image_alt = header_image_alt
  ))

  structure(
    list(
      order           = as.integer(order),
      label           = label,
      caption         = caption,
      chart_type      = "narrative",
      renderer_family = "narrative",
      aspect_ratio    = "auto",
      data_ref       = data_ref,
      narrative_meta = narrative_meta,
      download_override = list(
        allow_image_download = FALSE,
        allow_data_download  = FALSE,
        access    = NULL,
        price_usd = NULL
      )
    ),
    class = "dv_chart"
  )
}


# ══════════════════════════════════════════════════════════════════════════════
# Internal resolution helpers for new content types
# ══════════════════════════════════════════════════════════════════════════════

# Resolve a table object to a data_ref dict.
.resolve_table_ref <- function(tbl) {
  cls <- class(tbl)

  # ── data.frame / tibble → serialise with DT ──────────────────────────────
  if (is.data.frame(tbl)) {
    if (!requireNamespace("DT", quietly = TRUE))
      rlang::abort(
        "Package 'DT' required to render data frames as tables.\n",
        "Install: install.packages('DT')")
    tbl <- DT::datatable(tbl)
    cls <- class(tbl)
  }

  # ── DT / reactable / gt / htmlwidget ─────────────────────────────────────
  if (any(c("datatables", "reactable", "gt_tbl", "htmlwidget") %in% cls)) {
    tool <- if ("datatables" %in% cls) "DT" else
            if ("reactable"  %in% cls) "reactable" else
            if ("gt_tbl"     %in% cls) "gt" else "htmlwidget"

    # gt objects need a special rendering path
    if ("gt_tbl" %in% cls) {
      if (!requireNamespace("gt", quietly = TRUE))
        rlang::abort("Package 'gt' required. Install: install.packages('gt')")
      tmp <- tempfile(fileext = ".html")
      gt::gtsave(tbl, filename = tmp)
    } else {
      if (!requireNamespace("htmlwidgets", quietly = TRUE))
        rlang::abort("Package 'htmlwidgets' required.")
      tmp <- tempfile(fileext = ".html")
      htmlwidgets::saveWidget(tbl, tmp, selfcontained = TRUE)
    }

    size_mb <- as.numeric(fs::file_size(tmp)) / 1e6
    if (size_mb > .DV_MAX_CHART_MB)
      rlang::abort(glue::glue(
        "Serialised table is {round(size_mb,1)} MB. Max {.DV_MAX_CHART_MB} MB."))

    lib_ver <- tryCatch(
      as.character(utils::packageVersion(tolower(tool))),
      error = function(e) "unknown"
    )

    return(list(
      format          = "table_widget",
      file_path       = tmp,
      file_size_bytes = as.numeric(fs::file_size(tmp)),
      tool            = tool,
      tool_version    = lib_ver,
      r_session_info  = .r_session_brief()
    ))
  }

  # ── HTML file path ────────────────────────────────────────────────────────
  if (is.character(tbl) && length(tbl) == 1) {
    if (!fs::file_exists(tbl))
      rlang::abort(glue::glue("Table file not found: {tbl}"))
    ext <- tolower(tools::file_ext(tbl))
    if (ext != "html" && ext != "htm")
      rlang::abort(glue::glue(
        "Unsupported table file extension '.{ext}'. Expected .html or .htm."))
    return(list(
      format          = "table_widget",
      file_path       = tbl,
      file_size_bytes = as.numeric(fs::file_size(tbl)),
      tool            = "file"
    ))
  }

  rlang::abort(c(
    "Unsupported table type.",
    "i" = paste("Received class:", paste(cls, collapse = ", ")),
    "i" = "Accepted: data.frame, DT::datatable(), reactable::reactable(), gt::gt(), or .html path."
  ))
}


# Resolve an animation object to a data_ref dict.
.resolve_anim_ref <- function(anim) {
  cls <- class(anim)

  # ── gganim object ─────────────────────────────────────────────────────────
  if ("gganim" %in% cls) {
    if (!requireNamespace("gganimate", quietly = TRUE))
      rlang::abort(
        "Package 'gganimate' required. Install: install.packages('gganimate')")
    tmp <- tempfile(fileext = ".html")
    rendered <- gganimate::animate(
      anim,
      renderer = gganimate::htmltools_renderer(),
      device   = "ragg_png"
    )
    htmlwidgets::saveWidget(rendered, tmp, selfcontained = TRUE)
    return(list(
      format          = "animation",
      anim_format     = "html",
      file_path       = tmp,
      file_size_bytes = as.numeric(fs::file_size(tmp)),
      tool            = "gganimate",
      tool_version    = as.character(utils::packageVersion("gganimate")),
      r_session_info  = .r_session_brief()
    ))
  }

  # ── htmlwidget (plotly animation, etc.) ───────────────────────────────────
  if ("htmlwidget" %in% cls) {
    if (!requireNamespace("htmlwidgets", quietly = TRUE))
      rlang::abort("Package 'htmlwidgets' required.")
    tmp <- tempfile(fileext = ".html")
    htmlwidgets::saveWidget(anim, tmp, selfcontained = TRUE)
    size_mb <- as.numeric(fs::file_size(tmp)) / 1e6
    if (size_mb > .DV_MAX_ANIM_MB)
      rlang::abort(glue::glue(
        "Animation file too large ({round(size_mb,1)} MB). Max {.DV_MAX_ANIM_MB} MB."))
    return(list(
      format          = "animation",
      anim_format     = "html",
      file_path       = tmp,
      file_size_bytes = as.numeric(fs::file_size(tmp)),
      tool            = "htmlwidget",
      r_session_info  = .r_session_brief()
    ))
  }

  # ── File path (.html / .gif / .mp4 / .webm) ───────────────────────────────
  if (is.character(anim) && length(anim) == 1) {
    if (!fs::file_exists(anim))
      rlang::abort(glue::glue("Animation file not found: {anim}"))
    ext <- tolower(tools::file_ext(anim))
    if (!ext %in% .DV_VALID_ANIM_FORMATS)
      rlang::abort(glue::glue(
        "Unsupported animation format '.{ext}'. ",
        "Accepted: {paste(.DV_VALID_ANIM_FORMATS, collapse=', ')}."))
    size_mb <- as.numeric(fs::file_size(anim)) / 1e6
    if (size_mb > .DV_MAX_ANIM_MB)
      rlang::abort(glue::glue(
        "Animation file too large ({round(size_mb,1)} MB). Max {.DV_MAX_ANIM_MB} MB."))
    return(list(
      format          = "animation",
      anim_format     = ext,
      file_path       = anim,
      file_size_bytes = as.numeric(fs::file_size(anim)),
      tool            = "file"
    ))
  }

  rlang::abort(c(
    "Unsupported animation type.",
    "i" = paste("Received class:", paste(cls, collapse = ", ")),
    "i" = "Accepted: gganim object, htmlwidget, or path to .html/.gif/.mp4/.webm."
  ))
}
