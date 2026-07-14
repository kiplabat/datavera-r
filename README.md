# datavera <img src="https://datavera.io/favicon.ico" align="right" height="48"/>

> **Where data finds its truth.**

The official R client for the [Datavera](https://datavera.io) data
visualisation platform. Submit interactive charts, maps, narratives, and
live data streams from your R workflow directly to the platform.

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)

**Status:** pre-release. Not yet on CRAN — install from GitHub for now (see
below). The Python and Excel add-in clients are maintained as their own
sibling repos: [datavera-py](https://github.com/kiplabat/datavera-py) and
the Excel add-in SDK (in the private `datavera-assets` repo, with a public
install guide at [datavera.io/publish/excel](https://datavera.io/publish/excel)).

---

## Installation

```r
# install.packages("remotes")  # if you don't already have it
remotes::install_github("kiplabat/datavera-r")
```

This installs from the `main` branch. To pin to a specific commit instead
(recommended once you've confirmed a version works for you, since `main`
can move):

```r
remotes::install_github("kiplabat/datavera-r", ref = "COMMIT_SHA")
```

---

## Quick start

```r
library(datavera)
library(plotly)
library(gapminder)

# Authenticate — get your API key from datavera.io/settings
# Option A (recommended): set env var once, then call dv_auth() with no args
# In ~/.Renviron: DATAVERA_API_KEY=dv_sk_...
dv_auth()

# Option B: set programmatically for the current session
dv_set_api_key("dv_sk_...")

# Build a chart
fig <- plot_ly(
  data   = gapminder::gapminder |> dplyr::filter(year == 2007),
  x      = ~gdpPercap, y      = ~lifeExp,
  size   = ~pop,       color  = ~continent,
  type   = "scatter",  mode   = "markers",
  text   = ~country,   hoverinfo = "text"
) |> layout(xaxis = list(type = "log"),
            title = "GDP vs Life Expectancy 2007")

chart <- dv_chart(
  viz     = fig,
  order   = 1,
  label   = "GDP vs Life Expectancy 2007",
  caption = paste(
    "Each bubble represents one country. Size = population.",
    "Wealthier countries tend to have longer life expectancy,",
    "but the relationship varies significantly by region."
  ),
  notes   = "Source: Gapminder Foundation. GDP per capita in PPP-adjusted USD."
)

# Submit
result <- dv_submit(
  title          = "GDP and Life Expectancy — Global Snapshot 2007",
  subtitle       = "How wealth correlates with longevity across 142 countries",
  tag            = "Economy",
  source         = "Gapminder Foundation",
  summary        = "Wealthier countries live longer, but with wide regional variation.",
  key_highlights = c(
    "Norway had the highest GDP per capita at $49,357",
    "Japan led in life expectancy at 82.6 years",
    "Sub-Saharan Africa shows the widest gap between wealth and longevity"
  ),
  charts         = list(chart),
  license        = "CC-BY-4.0"
)
cat("Published:", result$dataset_url, "\n")
```

---

## Supported chart types

| Type | Description |
|------|-------------|
| `bar`, `line`, `scatter`, `area` | Standard interactive charts |
| `map` | Geographic choropleth and point maps |
| `table` | Sortable, searchable data tables (via `dv_table()`) |
| `image` | Static PNG, SVG, JPEG images (via `dv_image()`) |
| `animation` | GIF, MP4, WebM animations (via `dv_animation()`) |
| `narrative` | Markdown + image story panels (via `dv_narrative()`) |
| `live_snapshot` | Chart frozen from a live API at submission |
| `stream` | Real-time chart updated via WebSocket or polling |
| `custom` | Any self-contained HTML widget |

---

## Live and streaming data

```r
# Snapshot — fetch live, freeze at submission
btc <- dv_live_snapshot(
  source = dv_known_sources("coindesk_btc"),
  viz_fn = function(data) {
    plot_ly(data, x = ~date, y = ~rate, type = "scatter", mode = "lines")
  },
  label  = "Bitcoin price today"
)

# Stream — platform keeps it updated in real time
stream_chart <- dv_stream(
  source         = dv_known_sources("open_meteo"),
  chart_type     = "line",
  order          = 1,
  label          = "Live temperature",
  history_window = 288L  # last 24 hours at 5-min intervals
)
```

---

## Documentation

There's no hosted documentation site yet. In the meantime:

- `?dv_submit`, `?dv_chart`, `?dv_table`, `?dv_image`, `?dv_map`,
  `?dv_animation`, `?dv_narrative`, `?dv_asset` — every constructor and
  its parameters are fully documented via roxygen; `help(package = "datavera")`
  lists everything.
- `NEWS.md` in this repo — version-by-version changes.
- `inst/templates/submission_template_v0.6.0.R` in this repo — a complete,
  runnable example (also reachable via `system.file("templates", package = "datavera")`
  once installed).

---

## Python client

The equivalent Python package lives in the same monorepo, also GitHub-install
only for now:

```bash
pip install "git+https://github.com/kiplabat/datavera-py.git"
```

---

## Contributing

Issues and pull requests welcome at
[github.com/kiplabat/datavera-r](https://github.com/kiplabat/datavera-r).

---

## License

MIT © [Datavera](https://datavera.io)
