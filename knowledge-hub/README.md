# Knowledge Hub

A searchable front door to the SQL, insurance analytics and business-analysis material in this repository.

## Open the search interface

Once GitHub Pages is publishing the repository from the `main` branch and root folder, open:

`https://dbredow.github.io/sql-business-analysis-portfolio/knowledge-hub/`

The hub provides:
- Keyword search across titles, summaries and tags.
- Project filters for Projects 01–07.
- Direct links to the original Markdown guides, SQL scripts and project documentation.
- A lightweight static implementation with no server or database dependency.

## Source of truth and maintenance

- The original project documents and SQL scripts remain authoritative.
- `catalog.json` is the searchable metadata index; it does not replace or duplicate the underlying learning content.
- `index.html` renders the search interface and reads `catalog.json`.
- When a document is added or materially changed, update its catalogue entry (title, project, type, path, summary and keywords).
- Keep tags useful for both technical terms (for example, `COALESCE`, `WITH RECURSIVE`, `SUM OVER`) and business concepts (for example, `renewals`, `data quality`, `loss ratio`).

## Current scope

The first catalogue covers selected high-value material from:
- Project 01 — BDX Runoff
- Project 02 — Insurance Portfolio Analytics
- Project 03 — GadgetClient
- Project 04 — Insurance Data Cleansing
- Project 05 — SQL Learnings
- Project 06 — Advanced SQL Training
- Project 07 — Binder Triangles

This is an initial curated index, not yet a claim that every repository file is catalogued. Expand it as we audit and add material.
