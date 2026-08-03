# Market Opportunity Scoring Model

A weighted composite scoring model — delivered through an interactive R Shiny dashboard — that ranks countries by international expansion opportunity, combining four years of Superstore retail performance with three World Bank market-potential indicators. Built to answer one question: **which countries offer the strongest balance of profit, scale, and market readiness for future expansion?**

Built for ETW2001 Foundations of Data Analysis (Monash University) — scored **35/40 (HD)**.

> *Marker feedback: "The dashboard design is very well executed and the interactions function as expected and are relevant to the use case. Data story is coherent and insightful with strong framework application, but would benefit from tighter methodological rigor and reduced causal overstatement."*

---

## The problem

Superstore operates across many countries, but high sales alone don't indicate a good expansion target — a country can generate strong revenue while quietly losing money to heavy discounting, rising shipping costs, or thin margins. The dashboard reframes "where should we expand?" from a sales-ranking question into a multi-factor one, combining:

- **Internal performance** — sales, profit, discount behaviour, shipping cost, product category, customer segment (Superstore dataset, 2011–2014)
- **External market readiness** — GDP per capita (purchasing power), internet usage rate (digital readiness), total population (market scale) — sourced from the **World Bank World Development Indicators**

---

## Why this isn't "just 5 default charts"

Two of the five visualizations exist specifically because a standard chart type would have hidden the answer:

| Visualization | Why it's built this way |
|---|---|
| **Market Opportunity Bubble Chart** | A single scatter plot can show 2 variables; this question needed 4 at once (purchasing power, profit efficiency, market scale, digital readiness). Built as an interactive Plotly bubble chart — x/y position, bubble size, and colour each carry a different variable, with a zero-margin reference line separating "currently profitable" from "not yet." |
| **Country Ranking Bar Chart** | A single Opportunity Score (0.30·profit + 0.25·margin + 0.15·GDP + 0.15·internet + 0.15·log-scaled population) converts five weighted signals into one rankable number, avoiding the trap of eyeballing five separate metrics against each other. |
| **Discount Risk Boxplot** | Faceted by product category rather than pooled, so the finding — heavy discounting pushes median profit margin below zero *in every category, not just one* — couldn't be masked by aggregation. |

The **country-summary reactive pipeline** does more than filter: it re-derives a `risk_flag` (Loss-making / Low margin / Shipping pressure / Discount pressure / Healthy) and a `next_action` recommendation per country, live, from whatever filter combination the user selects — so the dashboard's advice updates with the data view rather than staying static.

---

## Data cleaning worth calling out

Superstore and World Bank datasets don't use the same country-naming convention (e.g. `"Russia"` vs. `"Russian Federation"`, `"Turkey"` vs. `"Turkiye"`). A manual name-mapping step resolved **19 mismatches**, recovering meaningful markets including Russia, Turkey, Iran, Egypt, and Vietnam. Six territories (Guadeloupe, Martinique, Taiwan, Sudan, South Sudan, Eritrea — ~1.1% of total sales) had no matching World Bank data across 2011–2014 and are transparently excluded from external-indicator charts rather than silently imputed.

---

## Interactivity

- Year range, market region, country, product category, and customer segment filters — all charts update live
- Adjustable **ranking metric** (Opportunity Score, Sales, Profit, Margin, GDP, Internet Use, Population) and **top-N** slider for the country ranking chart
- Downloadable country-summary CSV reflecting the current filter state
- Hover tooltips (Plotly-native on the bubble chart) surfacing exact population, GDP, internet use, and margin per country

---

## Tech Stack

`R` · `Shiny` · `dplyr` · `tidyr` · `ggplot2` · `plotly` · `scales` · `lubridate`

---

## Repository Structure

```
market-opportunity-scoring-model/
├── app.R                          — Shiny application (UI + server)
├── data/
│   ├── superstore_clean.csv       — cleaned order-level Superstore data (2011–2014)
│   └── superstore_country_year.csv — country-year data joined with World Bank indicators
├── report/
│   └── report.pdf                 — 10-page report (dashboard screenshot, dataset justification,
│                                     5 visualizations with interpretation, INFLUENCE-framed data story)
├── assets/
│   └── dashboard-screenshot.png   — full dashboard screenshot for this README
└── README.md
```

> Note: if `app.R` reads CSVs from the working directory rather than a `data/` subfolder, either update the `read_clean_csv()` paths in `app.R` to match, or place the CSVs alongside `app.R` at the repo root.

## Running Locally

```bash
git clone https://github.com/Nicknificient/market-opportunity-scoring-model.git
cd market-opportunity-scoring-model
```

```r
install.packages(c("shiny", "dplyr", "tidyr", "ggplot2", "scales", "lubridate", "plotly"))
shiny::runApp("app.R")
```

---

## Repository Contents

| File | Description |
|---|---|
| `app.R` | Full Shiny application — UI layout, reactive filtering pipeline, Opportunity Score calculation, and all 5 chart renderers |
| `superstore_clean.csv` | Cleaned order-level Superstore data (2011–2014) |
| `superstore_country_year.csv` | Country-year aggregated data joined with World Bank indicators |
| `report.pdf` | 10-page report: dashboard screenshot, dataset justification, 5 visualizations with interpretation, INFLUENCE-framed data story, references |

---

## Data Story Approach — the INFLUENCE Framework

The report's data story doesn't just describe each chart in isolation — it's structured deliberately using the **INFLUENCE framework**, a psychology-driven approach to data storytelling taught in the unit. Rather than treating this as a checklist, each element shaped a concrete decision in the report:

| Element | Applied here |
|---|---|
| **I — Intent Alignment** | Written for a specific audience — Superstore managers and business decision-makers — framed around operations/expansion strategy rather than model internals or statistical detail |
| **N — Narrative Arc** | Structured as Act I (the problem: sales growth doesn't guarantee profitable expansion) → Act II (the evidence: 5 visualizations revealing where opportunity, risk, and margin leakage actually sit) → Act III (the resolution: a 4-point prioritisation strategy) |
| **F — Framing for Cognitive Biases** | Findings anchored against concrete reference points — the zero-profit-margin line on the bubble chart, the fleet-wide average in the discount boxplot — so "better/worse than what" is never ambiguous |
| **L — Logic Chain** | Each visualization explicitly answers "what does this contribute to the problem statement," chaining opportunity identification → priority ranking → time trend → category/segment profitability → discount risk into one continuous argument |
| **U — Urgency Creation** | Quantified rather than vague: shipping cost trend, discount-band profit margins, and Opportunity Score gaps are all expressed as concrete numbers, not qualitative claims |
| **E — Emotional Resonance** | Findings tied to a recognisable business stake (profitable growth vs. expanding into markets that look attractive on revenue but quietly lose money) rather than abstract statistics |
| **N — Next Action** | Closes with 4 specific recommendations: prioritise high-opportunity countries, tighten discount control, focus expansion on high-margin category-segment combinations, monitor shipping pressure as scale increases |
| **C — Credibility** | All external data cited to source (World Bank WDI, with retrieval dates); data-matching limitations disclosed transparently (see Data Cleaning section) rather than glossed over |

---

## Self-Assessment: What I'd Improve Next

The marker's note on "tighter methodological rigor and reduced causal overstatement" is a fair and specific critique, and one I'd point out myself: the Opportunity Score's weighting (30/25/15/15/15) reflects a reasonable but ultimately judgment-based prioritisation, not one derived from a statistical model — and some of the data story's language draws stronger causal conclusions (e.g. discounting *causing* profit loss) than a correlational dataset can fully support. Next iteration would include sensitivity-testing the score weights and rephrasing key claims in association terms unless a causal design (e.g. a controlled comparison) backs them.

---

## Skills Demonstrated

End-to-end data product delivery: sourcing and justifying external datasets, resolving real-world entity-matching inconsistencies (country name mismatches), building a live reactive analytics pipeline in R Shiny, designing a weighted composite scoring metric, choosing visualization idioms that carry multiple variables at once, and communicating findings as a structured, business-actionable narrative rather than a chart dump.
