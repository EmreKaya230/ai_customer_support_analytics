# AI Customer Support Analytics

**Turning e-commerce chatbot conversations into business insight  with an honest account of what the data can and cannot support.**

![dashboard.png](tableau/dashboard.png)

[Interactive Tableau dashboard](https://public.tableau.com/views/AI_Customer_Support_Analytics/Dashboard1)

---

## Project Overview

This project started from one question:

What can the conversations coming into a company's AI chatbot tell us about the business itself?

A customer support chatbot talks to thousands of customers every day. Those conversations contain a lot of latent information: what problems customers run into, what they ask for, whether they are satisfied, and whether their issue actually gets resolved. I wanted to find out whether that data can say something about company performance in general  not just about the support function.

I approached it the way an analyst inside a real company would: define business questions first, then clean, analyse, visualise, and report  including the results that did not work out.

---

## Key Findings

|  | Finding                                                                                                                                                                                                                                                    | Evidence |
|--|------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|----------|
| 1 | **The best-selling category is not the most profitable one.** Air Fryer leads on units sold (12,961) but Laptop generates 5x more profit (€5.32M vs €1.05M) on almost the same volume.                                                                     | `sql/business_analysis.sql` |
| 2 | **Neither is the most profitable category the most efficient one.** Coffee Machine has the highest profit margin (43.94%) while ranking 6th in absolute profit. Smartphone ranks 2nd in profit but last in margin (39.42%).                                | `sql/business_analysis.sql` |
| 3 | **One carrier is dramatically slower than the others.** GlobalDelivery averages 4.95 days of delivery delay against 0.60 for FastShip an 8x difference that holds across every warehouse.                                                                  | `sql/business_analysis.sql` |
| 4 | **Damage is not a carrier-level problem.** Damage rates are nearly identical across carriers (2.95% - 3.11%), so delivery speed is the differentiator, not handling quality.                                                                               | `sql/business_analysis.sql` |
| 5 | **No measurable link between negative experiences and churn.** Refunds, damaged shipments and negative chatbot sentiment all show churn rates statistically indistinguishable from their control groups (all p > 0.05, four different definitions tested). | `analysis/statistical_tests.ipynb` |
| 6 | **A data quality issue was hiding the second most common support topic.** Three intent labels meant the same thing. Merged, "Product Question" moves from 6th place (10,142 chats) to 2nd (29,902 chats).                                                  | `pipeline/clean_chatbot.ipynb` |

---

## Limitations

**This section matters more than the findings above. Please read it first.**

### The dataset is synthetic

I did not have access to a real company's chatbot logs or internal data, so I generated a synthetic e-commerce dataset using an LLM and then cleaned and corrected it myself. The generation process was not preserved, which means **the relationships embedded in the data are not documented and the findings have no external validity.** Nothing here describes the real world. The point of the project is the process, not the conclusions.

### Four data integrity problems I found and could not fix

These were discovered during analysis, after the data had already been generated. I report them rather than work around them silently:

1. **Chatbot records are randomly linked to orders.** A chat's `product_category` matches the actual category of the order it references only **8.94%** of the time. With 10 categories in the dataset, random assignment would produce ~9.1%. This means any analysis joining chat records to orders, products or shipments would be measuring noise. It also means the project's original premise  linking chatbot signals to business outcomes at the transaction level  is not supported by this data.

2. **Half of all orders predate the customer's registration.** 49,866 of 100,000 orders (49.9%) have an `order_date` earlier than the customer's `join_date`.

3. **`delay_days` is inconsistent with the dates in the same table.** The stated delay never equals `delivery_date − shipping_date` (0% agreement), and its correlation with `orders.delivery_days` is −0.004. The column is used in the logistics analysis because it is the only delay measure available, but what it actually represents is undefined.

4. **The products table contains generation parameters, not business data.** `defect_rate`, `complaint_probability`, `refund_probability` and `popularity_score` are knobs from the data generator. No real product catalogue contains a "refund probability" column. They are excluded from all analysis and should be treated as leakage in any modelling work.

### Smaller inconsistencies

- Three overlapping counts describe the same event: 12,610 orders have status `returned`, 7,976 have `returned = TRUE`, and there are 10,373 refund records. 9,096 orders have a refund but a status other than `returned`; 492 refunds belong to cancelled orders.
- 9,298 shipment records exist for orders with status `cancelled`, `pending` or `processing`.
- 992 refunds are dated before their order; 75 churn dates precede the customer's join date.
- Chat and refund records extend to December 2026 while the last order is dated December 2025.
- `churned` and `is_active` are perfectly redundant (100% inverse).
- `delivery_status = 'Damaged'` (2,809) does not agree with the `damaged` boolean (2,977).

### What the null result probably means

Four independent definitions of a "bad customer experience" produced churn rates matching the baseline almost exactly in two cases to the second decimal, with p = 1.000. A result that clean does not occur in real data. The most likely explanation is that `churned` was assigned independently of every other field during generation. Reported as observed rather than explained away.

---

## Business Questions

**1. Customer churn.** Do customers who had a refund, a damaged shipment, or a bad chatbot experience churn more than customers who did not?

**2. Logistics.** Is one carrier or warehouse responsible for more delivery delays and damage than the others?

**3. Profitability.** Do the categories with the highest order volume also generate the highest profit?

---

## Analytics Workflow

```
Raw data -> Cleaning (Python) -> Processed data -> EDA -> PostgreSQL -> Statistical testing -> Tableau -> Recommendations
```

---

## Dataset

Six related tables, 380,873 rows in total. Orders span 2023/01/01 to 2025/12/31.

| Table | Rows | Contents |
|---|---:|---|
| `customers` | 20,000 | Demographics, segment, churn status and churn date |
| `products` | 500 | Category, brand, supplier, price, cost, rating |
| `orders` | 100,000 | Quantity, discount, final amount, payment method, order status |
| `refunds` | 10,373 | Refund reason, amount and date |
| `shipments` | 100,000 | Carrier, warehouse, dates, delay, damage flag |
| `chatbot` | 150,000 | Intent, sentiment, resolution, agent transfer, response time |

Referential integrity is clean: zero orphan foreign keys and zero duplicate primary keys across all six tables.

---

## Data Cleaning

Each table has its own notebook in `pipeline/`. The raw data was deliberately generated dirty. Handled:

- **Mixed date formats** : `YYYY-MM-DD`, `DD/MM/YYYY`, `MM-DD-YYYY` and Unix timestamps in the same column
- **Mixed currencies** : amounts written with `$`, `TL` and `€`, converted to a single currency
- **Numbers stored as text** : `"3 days"`, `"4,5 stars"`, `"15%"`, thousands separators
- **Categorical inconsistencies** : see below
- **Missing values, duplicates, invalid ranges** (e.g. ratings above 5)
- **Structural noise** : non-breaking spaces, zero-width characters, `_Warehouse` suffixes, inconsistent casing

### Category consolidation had a measurable effect

Several columns contained multiple labels for the same real-world value. Merging them changed the results, not just the tidiness:

| Column | Before | After |
|---|---:|---:|
| `delivery_status` | 6 values | 3 values |
| `refunds.reason` | 15 values | 7 values |
| `chatbot.intent` | 9 values | 7 values |

The intent column is the clearest example. `Product Question`, `Question About Product` and `Product Info` are the same intent. Split three ways, each looked minor and the topic ranked 6th. Merged, it becomes the **second most common reason customers contact support** (29,902 chats, 19.9% of all conversations). A categorical inconsistency was concealing a top-two support driver.

---

## Statistical Testing

The SQL results showed churn rates that were close together. Rather than describing them as "similar", each was tested with a chi-square test against its control group (`analysis/statistical_tests.ipynb`).

Two methodological corrections were applied to the original analysis:

- **Customer-level, not row-level.** Joining `customers → orders → refunds` counts a customer with three refunds three times, weighting the rate by refund count instead of by customer. Segments are now built with distinct customer IDs.
- **A real control group.** Comparing a segment against the overall population is invalid, because the population contains the segment. Each segment is now compared against customers *not* in it.

The "negative chatbot experience" segment was also redefined. 89.1% of all customers have at least one negative chat, which is not a segment — it is nearly everyone. Two stricter definitions were tested instead.

**Overall churn rate: 25.79% (5,158 of 20,000 customers)**

| Segment | Group | Customers | Churn rate | x square | p | Significant |
|---|---|---:|---:|---------:|---:|---|
| Refund | Had a refund | 8,098 | 25.59% |    0.277 | 0.599 | No |
| | No refund | 11,902 | 25.93% |          | | |
| Damaged shipment | Had one | 2,788 | 25.79% |    0.000 | 1.000 | No |
| | Did not | 17,212 | 25.79% |          | | |
| Chat sentiment | Mostly negative | 1,668 | 26.20% |    0.137 | 0.712 | No |
| | Other | 18,332 | 25.75% |          | | |
| Unresolved negative chat | Had one | 12,504 | 25.79% |    0.000 | 1.000 | No |
| | Other | 7,496 | 25.79% |          | | |

A fifth definition (five or more negative chats) was also tested and moved in the *opposite* direction , 23.99% against 25.92%, still not significant (p = 0.127).

**Conclusion:** in this dataset, none of these experiences has a detectable relationship with churn. See Limitations for why that is most likely a property of the data generator rather than a business insight.

---

## Findings in Detail

### 1. Profitability

Only `delivered` and `completed` orders are counted. Cancelled, returned, pending and processing orders , 21.9% of all orders never produced profit, and including them would overstate the result. Profit uses `final_amount` (what the customer actually paid after discount), not list price.

| Category | Units sold | Revenue | Profit | Margin |
|---|---:|---:|---:|---:|
| Air Fryer | 12,961 | €2,607,531 | €1,046,019 | 40.12% |
| Robot Vacuum | 11,700 | €5,476,036 | €2,309,302 | 42.17% |
| Laptop | 11,681 | €13,066,551 | **€5,316,112** | 40.68% |
| Tablet | 11,468 | €4,875,345 | €2,004,225 | 41.11% |
| Smart Watch | 11,451 | €2,603,685 | €1,095,902 | 42.09% |
| Gaming Console | 11,445 | €6,476,869 | €2,758,636 | 42.59% |
| Coffee Machine | 11,147 | €3,273,805 | €1,438,648 | **43.94%** |
| Monitor | 10,030 | €3,479,335 | €1,432,968 | 41.19% |
| Smartphone and Phone | 9,501 | €7,299,627 | €2,877,515 | 39.42% |
| Headphones | 9,308 | €1,291,970 | €526,719 | 40.77% |

Three different rankings, three different winners: **Air Fryer** on volume, **Laptop** on profit, **Coffee Machine** on margin. Prioritising by units sold would put resources behind the least profitable of the three.

### 2. Logistics

| Carrier | Shipments | Avg delay (days) | Damage rate |
|---|---:|---:|---:|
| GlobalDelivery | 19,574 | **4.95** | 2.98% |
| EuroExpress | 34,048 | 1.71 | 3.11% |
| FastShip | 43,378 | 0.60 | 2.95% |

3,000 shipments (3%) with a missing carrier value are excluded from this comparison rather than shown as a fourth carrier.

The gap is not explained by geography, GlobalDelivery averages roughly 4.9 days from every warehouse (Berlin 5.02, Istanbul 4.90, London 4.94), so the pattern is carrier-level, not route-level. Warehouses are indistinguishable from each other (1.85–1.92 days).

Damage rates sit within 0.16 percentage points of each other, so there is no meaningful carrier difference on handling.

### 3. Churn

See the Statistical Testing section above.

---

## Business Recommendations

| Area | Finding | Recommendation                                                                                                                          |
|---|---|-----------------------------------------------------------------------------------------------------------------------------------------|
| Logistics | GlobalDelivery is 8x slower than FastShip and the gap is consistent across all warehouses. | Audit the GlobalDelivery contract or shift volume toward FastShip. This is the single clearest operational problem in the data.         |
| Logistics | Damage rates are effectively identical across carriers. | Do not spend on carrier-level damage initiatives; the differences are noise.                                                            |
| Profitability | Air Fryer leads on volume, Laptop on profit, Coffee Machine on margin. | Rank categories on profit and margin, not units sold. Review Air Fryer pricing or sourcing given its volume-to-profit ratio.            |
| Churn | No experience-based segment differs significantly from its control group. | Do not build churn targeting on refunds, damage or chatbot sentiment alone. A dataset with a genuine behavioural signal is needed first. |
| Support operations | "Product Question" is the second most common intent once duplicate labels are merged. | Prioritise self service content and bot coverage for product questions  a fifth of all support volume.                                  |
| Data quality | Chat records are randomly linked to orders; half of orders precede customer registration. | Fix ingestion before building anything downstream on this data.                                                                         |

---

## Tools

- **Python** :  pandas, NumPy, Matplotlib, Seaborn, SciPy, Jupyter
- **PostgreSQL** : business analysis queries
- **Tableau Public** : dashboard
- **Git / GitHub**

---

## How to Run

**1. Clone and set up the environment**

```bash
git clone https://github.com/EmreKaya230/ai_customer_support_analytics.git
cd ai_customer_support_analytics

python -m venv .venv
source .venv/bin/activate      # macOS / Linux
.venv\Scripts\activate         # Windows

pip install -r requirements.txt
```

**2. Run the cleaning pipeline**

Run the six notebooks in `pipeline/`. Each reads its raw CSV from `data/raw/`, cleans and validates it, and writes the result to `data/processed/`.

**3. Run the exploratory analysis**

Open `analysis/EDA.ipynb`.

**4. Load the data into PostgreSQL**

```bash
psql -d your_database -f sql/schema.sql
```

Then import each CSV from `data/processed/` into the matching table, in this order (foreign keys require it):

```
customers → products → orders → refunds → shipments → chatbot
```

**5. Run the business analysis**

Execute the queries in `sql/business_analysis.sql` one at a time.

**6. Run the statistical tests**

Open `analysis/statistical_tests.ipynb`.

**7. View the dashboard**

[Tableau Public](https://public.tableau.com/views/AI_Customer_Support_Analytics/Dashboard1)

---

## Project Structure

```text
ai-customer-support-analytics/
│
├── analysis/
│   ├── EDA.ipynb
│   └── statistical_tests.ipynb
│
├── data/
│   ├── raw/                     # original generated data
│   ├── processed/               # cleaned data
│   └── results/
│       └── churn_summary.csv    # analysis output used by the dashboard
│
├── pipeline/
│   ├── clean_chatbot.ipynb
│   ├── clean_customer.ipynb
│   ├── clean_orders.ipynb
│   ├── clean_products.ipynb
│   ├── clean_refunds.ipynb
│   └── clean_shipments.ipynb
│
├── sql/
│   ├── schema.sql               # table definitions and relationships
│   └── business_analysis.sql    # business questions
│
├── tableau/
│   └── dashboard.png
│
├── README.md
└── requirements.txt
```

---

## What I Would Do Differently

- **Preserve the generation script.** Without it there is no way to verify which relationships were intentionally embedded, which is why the churn result cannot be interpreted with confidence.
- **Validate referential logic before analysing, not during.** The chat to order mismatch and the join date problem should have been caught in the cleaning stage. Both are cheap checks and both would have reshaped the project scope.
- **Design the chatbot analysis around what the data can support.** The original premise assumed chat records could be joined to transactions. They cannot. Sentiment to resolution analysis, which stays within the chat table, is the part that does hold: negative chats are resolved 55.1% of the time against 84.4% for neutral and 85.0% for positive.

---

## Conclusion

The project set out to test whether chatbot conversation data could reveal something about business performance. On a synthetic dataset it produced two solid operational findings  a carrier with an 8x delay gap, and a volume versus profit mismatch across categories plus one clear negative result on churn that four separate tests failed to overturn.

The more useful outcome was the data quality audit. Half the orders predate their customers, chat records are randomly linked to transactions, and a categorical inconsistency was concealing the second most common support topic. Finding those was more valuable than any of the charts, and reporting them is the part of the workflow I would want to be judged on.
