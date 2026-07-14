# ── datavera/R/auth.R ─────────────────────────────────────────────────────────
# Authentication, session state, and internal HTTP helpers.
#
# Security notes:
#   - The API key is held in a private environment (.dv_env), never in
#     globalenv() and never attached to any object visible to the user.
#   - Keys are scrubbed from error messages in .dv_perform().
#   - All requests use HTTPS; the base URL is validated on set.
#   - The X-Client header identifies the package version for server-side
#     audit logs without exposing user information.
# ─────────────────────────────────────────────────────────────────────────────

.dv_env <- new.env(parent = emptyenv())
.dv_env$api_key  <- NULL
.dv_env$base_url <- "https://datavera-api.onrender.com/v1"

# ── Null-coalescing helper (not exported) ─────────────────────────────────────
`%||%` <- function(a, b) if (!is.null(a) && length(a) > 0 && (length(a) > 1 || nzchar(a))) a else b


# ── Public auth functions ──────────────────────────────────────────────────────

#' Authenticate using an environment variable
#'
#' Reads the `DATAVERA_API_KEY` environment variable and stores the key for
#' the current R session.  Call this once at the top of your script or add
#' it to your `.Rprofile`.
#'
#' The recommended workflow is to store your key in `~/.Renviron` so it is
#' never hard-coded in scripts:
#'
#' ```
#' # ~/.Renviron
#' DATAVERA_API_KEY=dv_sk_yourkey123
#' ```
#'
#' After editing `.Renviron` restart R, or call
#' `readRenviron("~/.Renviron")` to reload without restarting.
#'
#' @return Invisibly returns `TRUE`.  Prints a confirmation message.
#'
#' @seealso [dv_set_api_key()] to set a key programmatically,
#'   [dv_get_api_key()] to retrieve the active key.
#'
#' @export
#'
#' @examples
#' \dontrun{
#' # With DATAVERA_API_KEY set in ~/.Renviron:
#' dv_auth()
#' #> ✔ Authenticated via DATAVERA_API_KEY.
#' }
dv_auth <- function() {
  key <- Sys.getenv("DATAVERA_API_KEY")
  if (!nzchar(key)) {
    rlang::abort(c(
      "DATAVERA_API_KEY environment variable is not set.",
      "i" = "Add DATAVERA_API_KEY=dv_sk_... to ~/.Renviron",
      "i" = "Then restart R or call: readRenviron('~/.Renviron')",
      "i" = "Or call dv_set_api_key('your_key') to set it for this session."
    ))
  }
  .dv_env$api_key <- key
  cli::cli_alert_success("Authenticated via DATAVERA_API_KEY.")
  invisible(TRUE)
}


#' Set a Datavera API key for the current session
#'
#' Stores an API key in the current R session only.  The key is held in a
#' private session environment and is **not** written to disk, `.Rhistory`,
#' or any log file by this package.
#'
#' For persistent storage across sessions use `~/.Renviron` and call
#' [dv_auth()] instead.
#'
#' @param api_key `character(1)`.  Your Datavera API key.  Must be at least
#'   20 characters and start with `"dv_sk_"`.  Obtain one at
#'   <https://datavera.io/settings/api>.
#' @param base_url `character(1)` or `NULL`.  Override the API base URL.
#'   Useful when testing against a staging environment.  Must begin with
#'   `"https://"`.  Defaults to `"https://datavera-api.onrender.com/v1"`.
#'   When `api.datavera.io` DNS is resolved this will change to the production domain.
#'
#' @return Invisibly returns `TRUE`.
#'
#' @seealso [dv_auth()] to authenticate via environment variable.
#'
#' @export
#'
#' @examples
#' \dontrun{
#' dv_set_api_key("dv_sk_yourkey123abc456")
#'
#' # Staging environment:
#' dv_set_api_key("dv_sk_yourkey123abc456",
#'                base_url = "https://staging-api.datavera.io/v1")
#' }
dv_set_api_key <- function(api_key, base_url = NULL) {
  checkmate::assert_string(api_key, min.chars = 1)
  if (!startsWith(api_key, "dv_sk_")) {
    rlang::abort(c(
      "Invalid API key format: key must begin with 'dv_sk_'.",
      "i" = "Obtain a key at https://datavera.io/settings/api"
    ))
  }
  if (nchar(api_key) < 20) {
    rlang::abort(c(
      "API key too short (minimum 20 characters).",
      "i" = "Obtain a valid key at https://datavera.io/settings/api"
    ))
  }
  if (!is.null(base_url)) {
    checkmate::assert_string(base_url)
    if (!startsWith(base_url, "https://")) {
      rlang::abort("base_url must begin with 'https://' (TLS required).")
    }
    .dv_env$base_url <- sub("/$", "", base_url)
  }
  .dv_env$api_key <- api_key
  cli::cli_alert_success("API key set for this session.")
  invisible(TRUE)
}


#' Retrieve the currently active API key
#'
#' Returns the API key that will be used for the next request.  Checks the
#' session environment first, then falls back to the `DATAVERA_API_KEY`
#' environment variable.
#'
#' @return `character(1)` containing the key, or `NULL` if no key is set.
#'
#' @seealso [dv_auth()], [dv_set_api_key()]
#'
#' @export
#'
#' @examples
#' \dontrun{
#' dv_auth()
#' dv_get_api_key()
#' }
dv_get_api_key <- function() {
  key <- .dv_env$api_key %||% Sys.getenv("DATAVERA_API_KEY")
  if (!nzchar(key)) NULL else key
}


# ── Internal helpers (not exported) ──────────────────────────────────────────

# Abort with a user-friendly message if no key is available.
.dv_require_key <- function() {
  key <- dv_get_api_key()
  if (is.null(key)) {
    rlang::abort(c(
      "No Datavera API key found.",
      "i" = "Call dv_auth() or dv_set_api_key('your_key') first."
    ))
  }
  key
}

# Build a base httr2 request with authentication and client-identification
# headers.  The key is passed in the X-API-Key header and is never
# interpolated into URLs or logged by httr2's default verbosity.
.dv_request <- function(path) {
  key <- .dv_require_key()
  httr2::request(paste0(.dv_env$base_url, path)) |>
    httr2::req_headers(
      `X-API-Key`    = key,
      `X-Client`     = paste0(
        "datavera-r/", utils::packageVersion("datavera")),
      Accept         = "application/json"
    ) |>
    httr2::req_user_agent(
      paste0("datavera-r/", utils::packageVersion("datavera"),
             " (R ", R.version$major, ".", R.version$minor, ")")
    ) |>
    # Enforce a 60-second timeout so scripts never hang silently.
    httr2::req_timeout(60)
}

# Perform a request and map HTTP error codes to clear R conditions.
# The raw API key is never included in error messages.
.dv_perform <- function(req, action = "request") {
  resp <- tryCatch(
    httr2::req_perform(req),
    httr2_http_401 = function(e)
      rlang::abort("Authentication failed. Check your API key."),
    httr2_http_403 = function(e)
      rlang::abort("Permission denied. You do not own this dataset."),
    httr2_http_404 = function(e)
      rlang::abort("Dataset not found."),
    httr2_http_422 = function(e) {
      body <- tryCatch(httr2::resp_body_json(e$resp),
                       error = function(...) list())
      # Extract full Pydantic validation detail for debugging
      detail_msg <- if (!is.null(body$detail) && length(body$detail) > 0) {
        # Pydantic v2 returns list of {loc, msg, type}
        msgs <- sapply(body$detail, function(d) {
          loc <- paste(unlist(d$loc), collapse = " -> ")
          glue::glue("{loc}: {d$msg}")
        })
        paste(msgs, collapse = "; ")
      } else {
        body$message %||% "Request validation failed."
      }
      rlang::abort(c(
        glue::glue("Validation error during {action}."),
        "x" = detail_msg,
        "i" = "Run dv_validate() before submitting."
      ))
    },
    httr2_http_429 = function(e)
      rlang::abort("Rate limit reached (20 submissions/day). Try again later."),
    httr2_http_500 = function(e)
      rlang::abort("Datavera server error. Try again or contact support."),
    error = function(e) rlang::abort(conditionMessage(e))
  )
  httr2::resp_body_json(resp)
}
