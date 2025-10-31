# business_inventory_app

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Lab: Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Cookbook: Useful Flutter samples](https://docs.flutter.dev/cookbook)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
# business_inventory_tracker


## Sales Functionality

┌─────────────────────────────────────────────────────────────┐
│                    FLUTTER (Frontend)                        │
│  ┌─────────────────────────────────────────────────────┐   │
│  │  Sales Screen UI                                     │   │
│  │  - Select products                                   │   │
│  │  - Enter customer details                            │   │
│  │  - Show invoice preview                              │   │
│  └─────────────────────────────────────────────────────┘   │
│                          │                                   │
│                          │ HTTP Request                      │
│                          │ POST /api/sales                   │
│                          ▼                                   │
└─────────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────────┐
│                  NODE.JS (Backend)                           │
│  ┌─────────────────────────────────────────────────────┐   │
│  │  Sales Controller                                    │   │
│  │  ✓ Validates data                                    │   │
│  │  ✓ Checks stock availability                         │   │
│  │  ✓ Calculates totals, GST, amounts                   │   │
│  │  ✓ Reduces product stock (inventory)                 │   │
│  │  ✓ Saves sale to MongoDB                             │   │
│  │  ✓ Returns success/error response                    │   │
│  └─────────────────────────────────────────────────────┘   │
│                          │                                   │
│                          ▼                                   │
│  ┌─────────────────────────────────────────────────────┐   │
│  │              MongoDB Database                        │   │
│  │  - Sales Collection                                  │   │
│  │  - Products Collection (stock updated)               │   │
│  └─────────────────────────────────────────────────────┘   │
└─────────────────────────────────────────────────────────────┘


┌─────────────────────────────────────────────┐
│         SALES SUMMARY (October 2025)        │
├─────────────────────────────────────────────┤
│ Total Invoices:        150                  │
│ Total Revenue:         ₹18,50,000           │
│ Amount Received:       ₹12,00,000           │
│ Amount Pending:        ₹6,50,000            │
│ Items Sold:            2,500 units          │
│ GST Collected:         ₹3,33,000            │
└─────────────────────────────────────────────┘


┌─────────────────────────────────────────────┐
│        PAYMENT STATUS BREAKDOWN             │
├─────────────────────────────────────────────┤
│ Status    │ Count │ Amount                  │
├───────────┼───────┼─────────────────────────┤
│ Paid      │   80  │ ₹9,50,000     (51.4%)   │
│ Unpaid    │   50  │ ₹6,50,000     (35.1%)   │
│ Partial   │   20  │ ₹2,50,000     (13.5%)   │
└─────────────────────────────────────────────┘


┌─────────────────────────────────────────────────────────────┐
│              TOP 10 PRODUCTS BY REVENUE                     │
├─────────────────────────────────────────────────────────────┤
│ Rank │ Product      │ Quantity Sold │ Revenue              │
├──────┼──────────────┼───────────────┼──────────────────────┤
│  1   │ PVC Pipe     │     350       │ ₹3,36,357            │
│  2   │ Steel Rod    │     200       │ ₹1,80,000            │
│  3   │ Cement Bag   │     150       │ ₹75,000              │
│  4   │ Paint        │     120       │ ₹60,000              │
│  5   │ Tiles        │     100       │ ₹50,000              │
│  ...                                                         │
└─────────────────────────────────────────────────────────────┘


| Syntax    | Meaning                                                            |
| --------- | ------------------------------------------------------------------ |
| $match    | Aggregation stage: filter documents                                |
| $group    | Aggregation stage: group documents                                 |
| $sum,$avg | Aggregation operator: compute sum/average                          |
| "$field"  | Reference: use value from given field in each document             |
| "field"   | Literal string: not used for field reference in aggregation stages |