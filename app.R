# ETW2001 Assignment 2
# Theme: Superstore international market opportunity, profitability and digital readiness.

library(shiny)
library(dplyr)
library(tidyr)
library(ggplot2)
library(scales)
library(lubridate)
library(plotly)

#Data loading 
read_clean_csv <- function(path) {
  read.csv(path, stringsAsFactors = FALSE, check.names = FALSE)
}

superstore <- read_clean_csv("superstore_clean.csv") %>%
  mutate(
    order_date = as.Date(order_date),
    ship_date = as.Date(ship_date),
    year = as.integer(year),
    sales = as.numeric(sales),
    profit = as.numeric(profit),
    quantity = as.numeric(quantity),
    discount = as.numeric(discount),
    shipping_cost = as.numeric(shipping_cost),
    ship_days = as.numeric(ship_days),
    profit_margin = as.numeric(profit_margin),
    shipping_ratio = as.numeric(shipping_ratio),
    country = as.character(country),
    category = as.character(category),
    segment = as.character(segment),
    market2 = as.character(market2)
  )

country_year <- read_clean_csv("superstore_country_year.csv") %>%
  mutate(
    year = as.integer(year),
    orders = as.numeric(orders),
    customers = as.numeric(customers),
    sales = as.numeric(sales),
    profit = as.numeric(profit),
    quantity = as.numeric(quantity),
    shipping_cost = as.numeric(shipping_cost),
    avg_discount = as.numeric(avg_discount),
    profit_margin = as.numeric(profit_margin),
    shipping_ratio = as.numeric(shipping_ratio),
    gdp_per_capita = as.numeric(gdp_per_capita),
    internet_use_pct = as.numeric(internet_use_pct),
    population_total = as.numeric(population_total),
    opportunity_score = as.numeric(opportunity_score),
    digital_market_size = as.numeric(digital_market_size)
  )


# Colour-blind conscious palette: avoids red/green opposition.
okabe_ito <- c("#0072B2", "#E69F00", "#56B4E9", "#CC79A7", "#6A3D9A", "#999999", "#000000")

money_label <- label_dollar(prefix = "US$", accuracy = 1)
short_money_label <- label_dollar(prefix = "US$", accuracy = 1, scale_cut = cut_short_scale())
percent_label <- label_percent(accuracy = 0.1)
whole_label <- label_comma(accuracy = 1)

safe_divide <- function(numerator, denominator) {
  ifelse(is.na(denominator) | denominator == 0, NA_real_, numerator / denominator)
}

safe_wmean <- function(x, w) {
  ok <- !is.na(x) & !is.na(w) & w > 0
  if (sum(ok) == 0) return(NA_real_)
  weighted.mean(x[ok], w[ok])
}

safe_mean <- function(x) {
  if (all(is.na(x))) return(NA_real_)
  mean(x, na.rm = TRUE)
}

score_0_100 <- function(x) {
  x <- as.numeric(x)
  if (length(x) == 0 || all(is.na(x))) return(rep(50, length(x)))
  rng <- range(x, na.rm = TRUE)
  if (!is.finite(rng[1]) || !is.finite(rng[2]) || rng[1] == rng[2]) return(rep(50, length(x)))
  as.numeric(rescale(x, to = c(0, 100), from = rng))
}

format_value_for_metric <- function(metric, value) {
  if (metric == "profit_margin") return(percent_label(value))
  if (metric == "internet_use_pct") return(label_percent(scale = 1, accuracy = 1)(value))
  if (metric %in% c("sales", "profit", "gdp_per_capita")) return(money_label(value))
  if (metric == "population_total") return(whole_label(value))
  comma(round(value, 1))
}

# UI 
ui <- fluidPage(
  tags$head(
    tags$style(HTML("\n      body { background-color:#f5f7fb; color:#172033; }\n      .top-banner { background:#172033; color:white; border-radius:10px; padding:22px 26px; margin:14px 0; }\n      .top-banner h2 { margin-top:0; margin-bottom:6px; font-weight:650; }\n      .top-banner p { margin-bottom:0; color:#eef2f7; }\n      .filter-card { background:white; border-radius:10px; padding:18px; border:1px solid #e5e7eb; box-shadow:0 1px 4px rgba(0,0,0,0.05); }\n      .chart-card { background:white; border-radius:10px; padding:14px 16px; border:1px solid #e5e7eb; margin-bottom:16px; }\n      .chart-title { font-size:18px; font-weight:650; margin-bottom:3px; }\n      .chart-note { color:#475467; font-size:12px; margin-bottom:8px; }\n      .method-text { font-size:12px; color:#475467; line-height:1.5; }\n    "))
  ),

  div(class = "top-banner",
      h2("Superstore Global Growth Dashboard"),
      h4("Profitability, market potential and digital readiness"),
      p("Guiding question: Which countries offer the strongest balance of profit, scale and market readiness?")
  ),

  sidebarLayout(
    sidebarPanel(
      width = 3,
      div(class = "filter-card",
          h4("Dashboard Filters"),
          sliderInput("year_range", "Year range", min = min(superstore$year, na.rm = TRUE), max = max(superstore$year, na.rm = TRUE), value = range(superstore$year, na.rm = TRUE), sep = ""),
          checkboxGroupInput("market", "Market", choices = sort(unique(superstore$market2)), selected = sort(unique(superstore$market2)), inline = TRUE),
          selectizeInput("country", "Countries", choices = sort(unique(superstore$country)), selected = character(0), multiple = TRUE, options = list(plugins = list("remove_button"), placeholder = "Leave blank for all countries")),
          checkboxGroupInput("category", "Product Category", choices = sort(unique(superstore$category)), selected = sort(unique(superstore$category))),
          checkboxGroupInput("segment", "Customer Segment", choices = sort(unique(superstore$segment)), selected = sort(unique(superstore$segment))),
          sliderInput("top_n", "Number of countries in ranking", min = 5, max = 20, value = 10, step = 1),
          selectInput("ranking_metric", "Ranking metric", choices = c("Opportunity Score" = "opportunity_score", "Sales" = "sales", "Profit" = "profit", "Profit Margin" = "profit_margin", "GDP per Capita" = "gdp_per_capita", "Internet Use %" = "internet_use_pct", "Population" = "population_total"), selected = "opportunity_score"),
          downloadButton("download_summary", "Download country summary"),
          br(), br(),
          div(class = "method-text", "Charts update dynamically using the filters. The dashboard intentionally uses unit methods such as dplyr filtering, mutate/summarise, pivot_longer, lubridate date handling and ggplot2 visual idioms.")
      )
    ),

    mainPanel(
      width = 9,
      div(class="chart-card",
          div(class="chart-title", "1. Market Opportunity Bubble Chart"),
          div(class="chart-note", "GDP per capita shows purchasing power, profit margin shows Superstore efficiency, bubble size shows population, and colour shows internet adoption."),
          plotlyOutput("bubble_plot", height = "430px")
      ),
      fluidRow(
        column(6, div(class="chart-card",
          div(class="chart-title", "2. Country Ranking Bar Chart"),
          div(class="chart-note", "Compares countries by the selected decision metric; colour represents Superstore market region."),
          plotOutput("country_bar", height = "390px")
        )),
        column(6, div(class="chart-card",
          div(class="chart-title", "3. Sales, Profit and Shipping Trend Line Chart"),
          div(class="chart-note", "Tracks whether value creation and fulfilment cost are improving or weakening over time."),
          plotOutput("trend_line", height = "390px")
        ))
      ),
      fluidRow(
        column(6, div(class="chart-card",
          div(class="chart-title", "4. Category × Segment Profit Heatmap"),
          div(class="chart-note", "Identifies category-segment combinations with stronger or weaker profit margins."),
          plotOutput("heatmap_plot", height = "390px")
        )),
        column(6, div(class="chart-card",
          div(class="chart-title", "5. Discount Risk Boxplot"),
          div(class="chart-note", "Tests whether heavier discounting is associated with weaker order-level profit margins, faceted by category."),
          plotOutput("discount_box", height = "390px")
        ))
      )
    )
  )
)

# Server 
server <- function(input, output, session) {

  filtered_superstore <- reactive({
    req(input$market, input$category, input$segment)
    df <- superstore %>%
      filter(
        year >= input$year_range[1],
        year <= input$year_range[2],
        market2 %in% input$market,
        category %in% input$category,
        segment %in% input$segment
      )
    if (!is.null(input$country) && length(input$country) > 0) {
      df <- df %>% filter(country %in% input$country)
    }
    df
  })

  filtered_country_year <- reactive({
    valid_country <- filtered_superstore() %>% distinct(country)
    country_year %>%
      semi_join(valid_country, by = "country") %>%
      filter(year >= input$year_range[1], year <= input$year_range[2])
  })

  country_summary <- reactive({
    country_market <- filtered_superstore() %>%
      count(country, market2, name = "market_orders") %>%
      group_by(country) %>%
      arrange(desc(market_orders), .by_group = TRUE) %>%
      slice_head(n = 1) %>%
      ungroup() %>%
      select(country, market2)

    filtered_country_year() %>%
      group_by(country, world_bank_country, country_code) %>%
      summarise(
        sales = sum(sales, na.rm = TRUE),
        profit = sum(profit, na.rm = TRUE),
        orders = sum(orders, na.rm = TRUE),
        customers = sum(customers, na.rm = TRUE),
        shipping_cost = sum(shipping_cost, na.rm = TRUE),
        avg_discount = safe_wmean(avg_discount, pmax(sales, 1)),
        profit_margin = safe_divide(sum(profit, na.rm = TRUE), sum(sales, na.rm = TRUE)),
        shipping_ratio = safe_divide(sum(shipping_cost, na.rm = TRUE), sum(sales, na.rm = TRUE)),
        gdp_per_capita = safe_mean(gdp_per_capita),
        internet_use_pct = safe_mean(internet_use_pct),
        population_total = safe_mean(population_total),
        digital_market_size = safe_mean(digital_market_size),
        existing_opportunity_score = safe_mean(opportunity_score),
        .groups = "drop"
      ) %>%
      left_join(country_market, by = "country") %>%
      mutate(
        market_scale = log10(pmax(population_total, 1)),
        opportunity_score = round(
          0.30 * score_0_100(profit) +
          0.25 * score_0_100(profit_margin) +
          0.15 * score_0_100(gdp_per_capita) +
          0.15 * score_0_100(internet_use_pct) +
          0.15 * score_0_100(market_scale),
          1
        ),
        risk_flag = case_when(
          is.na(profit_margin) ~ "Insufficient data",
          profit < 0 ~ "Loss-making",
          profit_margin < 0.05 ~ "Low margin",
          shipping_ratio > 0.15 ~ "Shipping pressure",
          avg_discount > 0.25 ~ "Discount pressure",
          TRUE ~ "Healthy"
        ),
        next_action = case_when(
          !is.na(opportunity_score) & opportunity_score >= quantile(opportunity_score, 0.75, na.rm = TRUE) & profit_margin > 0 ~ "Prioritise growth",
          profit < 0 ~ "Reduce losses before expansion",
          shipping_ratio > 0.15 ~ "Review fulfilment and shipping",
          avg_discount > 0.25 ~ "Optimise discount policy",
          TRUE ~ "Maintain and monitor"
        )
      )
  })

  output$bubble_plot <- renderPlotly({
    df <- country_summary() %>%
      filter(!is.na(gdp_per_capita), !is.na(internet_use_pct), !is.na(population_total), !is.na(profit_margin), sales > 0) %>%
      mutate(
        tooltip_text = paste0(
          "<b>", country, "</b><br>",
          "Population: ", label_number(scale_cut = cut_short_scale())(population_total), "<br>",
          "Internet use: ", label_percent(scale = 1, accuracy = 1)(internet_use_pct), "<br>",
          "GDP per capita: ", short_money_label(gdp_per_capita), "<br>",
          "Profit margin: ", label_percent(accuracy = 0.1)(profit_margin)
        )
      )
    validate(need(nrow(df) > 1, "Not enough matched country/external data for this chart."))

    p <- ggplot(df, aes(x = gdp_per_capita, y = profit_margin, text = tooltip_text)) +
      geom_hline(yintercept = 0, linetype = "dashed", colour = "grey45") +
      geom_point(aes(size = population_total, colour = internet_use_pct), alpha = 0.76) +
      geom_text(data = df %>% arrange(desc(opportunity_score)) %>% slice_head(n = 8), aes(label = country), size = 3, vjust = -0.8, check_overlap = TRUE) +
      scale_x_log10(labels = short_money_label) +
      scale_y_continuous(labels = label_percent(accuracy = 1)) +
      scale_size_continuous(labels = label_number(scale_cut = cut_short_scale()), range = c(3, 14), name = "Population") +
      scale_colour_gradient(low = "#6A3D9A", high = "#E69F00", labels = label_percent(scale = 1), name = "Internet use") +
      labs(x = "GDP per capita, current US$ (log scale)", y = "Superstore profit margin") +
      theme_minimal(base_size = 12) +
      theme(legend.position = "right")

    ggplotly(p, tooltip = "text") %>%
      layout(hoverlabel = list(bgcolor = "white", font = list(size = 13))) %>%
      config(displayModeBar = FALSE)
  })

  output$country_bar <- renderPlot({
    metric <- input$ranking_metric
    label_lookup <- c(opportunity_score = "Opportunity Score", sales = "Sales", profit = "Profit", profit_margin = "Profit Margin", gdp_per_capita = "GDP per Capita", internet_use_pct = "Internet Use %", population_total = "Population")
    df <- country_summary() %>%
      filter(!is.na(.data[[metric]])) %>%
      arrange(desc(.data[[metric]])) %>%
      slice_head(n = input$top_n) %>%
      mutate(
        market2 = ifelse(is.na(market2) | market2 == "", "Unknown", market2),
        country = reorder(country, .data[[metric]]),
        metric_value = .data[[metric]]
      )
    validate(need(nrow(df) > 0, "No country ranking data available under the selected filters."))

    y_scale <- if (metric == "profit_margin") {
      scale_y_continuous(labels = label_percent(accuracy = 1))
    } else if (metric %in% c("sales", "profit", "gdp_per_capita")) {
      scale_y_continuous(labels = short_money_label)
    } else if (metric == "internet_use_pct") {
      scale_y_continuous(labels = label_percent(scale = 1, accuracy = 1))
    } else {
      scale_y_continuous(labels = label_number(scale_cut = cut_short_scale()))
    }

    ggplot(df, aes(x = country, y = metric_value, fill = market2)) +
      geom_col(width = 0.72) +
      coord_flip() +
      scale_fill_manual(values = rep(okabe_ito, length.out = length(unique(df$market2))), name = "Market") +
      y_scale +
      labs(x = NULL, y = label_lookup[[metric]]) +
      theme_minimal(base_size = 11) +
      theme(legend.position = "bottom")
  })

  output$trend_line <- renderPlot({
    df <- filtered_superstore() %>%
      group_by(year) %>%
      summarise(Sales = sum(sales, na.rm = TRUE), Profit = sum(profit, na.rm = TRUE), Shipping = sum(shipping_cost, na.rm = TRUE), .groups = "drop") %>%
      pivot_longer(cols = c(Sales, Profit, Shipping), names_to = "metric", values_to = "value")
    validate(need(nrow(df) > 0, "No trend data available under the selected filters."))

    ggplot(df, aes(x = year, y = value, colour = metric, group = metric)) +
      geom_line(linewidth = 1.1) +
      geom_point(size = 2.5) +
      scale_colour_manual(values = okabe_ito[1:3]) +
      scale_x_continuous(breaks = sort(unique(df$year))) +
      scale_y_continuous(labels = short_money_label) +
      labs(x = "Year", y = "Value", colour = "Metric") +
      theme_minimal(base_size = 11) +
      theme(legend.position = "bottom")
  })

  output$heatmap_plot <- renderPlot({
    df <- filtered_superstore() %>%
      group_by(category, segment) %>%
      summarise(sales = sum(sales, na.rm = TRUE), profit = sum(profit, na.rm = TRUE), profit_margin = safe_divide(profit, sales), .groups = "drop")
    validate(need(nrow(df) > 0, "No category-segment data available under the selected filters."))

    ggplot(df, aes(x = segment, y = category, fill = profit_margin)) +
      geom_tile(colour = "white", linewidth = 1) +
      geom_text(aes(label = label_percent(accuracy = 0.1)(profit_margin)), colour = "#172033", size = 3.5) +
      scale_fill_gradient(low = "#B6A6D9", high = "#6A3D9A", labels = label_percent(accuracy = 1), name = "Profit margin") +
      labs(x = "Customer segment", y = "Product category") +
      theme_minimal(base_size = 11) +
      theme(legend.position = "right")
  })

  output$discount_box <- renderPlot({
    df <- filtered_superstore() %>%
      mutate(discount_band = case_when(
        is.na(discount) ~ "Unknown",
        discount == 0 ~ "No discount",
        discount <= 0.10 ~ "Low: 1-10%",
        discount <= 0.25 ~ "Medium: 11-25%",
        TRUE ~ "High: >25%"
      ))
    df$discount_band <- factor(df$discount_band, levels = c("No discount", "Low: 1-10%", "Medium: 11-25%", "High: >25%", "Unknown"))
    validate(need(nrow(df) > 0, "No discount data available under the selected filters."))

    ggplot(df, aes(x = discount_band, y = profit_margin, fill = discount_band)) +
      geom_hline(yintercept = 0, linetype = "dashed", colour = "grey45") +
      geom_boxplot(alpha = 0.82, outlier.alpha = 0.25) +
      facet_wrap(~ category) +
      scale_fill_manual(values = rep(okabe_ito, length.out = 5)) +
      scale_y_continuous(labels = label_percent(accuracy = 1), limits = c(-1, 1), oob = squish) +
      labs(x = "Discount band", y = "Profit margin", fill = "Discount band") +
      theme_minimal(base_size = 11) +
      theme(axis.text.x = element_text(angle = 30, hjust = 1), legend.position = "none")
  })

  output$download_summary <- downloadHandler(
    filename = function() {
      paste0("superstore_country_summary_", Sys.Date(), ".csv")
    },
    content = function(file) {
      write.csv(country_summary(), file, row.names = FALSE)
    }
  )
}

shinyApp(ui = ui, server = server)
