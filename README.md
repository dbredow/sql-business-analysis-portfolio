# Business Analysis & Data Portfolio

## Personal Website

This repository also contains my professional portfolio website in [index.html](./index.html). The site introduces my business analysis and data experience, selected insurance projects, professional background and contact links.\n\nThe [Knowledge Hub](./knowledge-hub/) provides a searchable index of SQL learning notes, project documentation and reusable technical references.

### Publish with GitHub Pages
1. Open this repository's **Settings → Pages**.
2. Under **Build and deployment**, select **Deploy from a branch**.
3. Choose branch `main` and folder `/ (root)`, then save.
4. GitHub will display the published website address in the Pages settings. The expected project-site address is `https://dbredow.github.io/sql-business-analysis-portfolio/`.

### Activate the contact form
The form layout is in place, but it will not receive messages until connected to a form provider.
1. Create a form at [Formspree](https://formspree.io/) and set the notification destination to the email address you want to use.
2. Copy its endpoint (for example, `https://formspree.io/f/xxxxxxxx`).
3. In `index.html`, replace `https://formspree.io/f/YOUR_FORM_ID` in the form's `action` attribute with your endpoint.
4. Commit the change and submit a test enquiry after the site is published.

The dashboard illustration on the website is a design concept, not live portfolio data or a claim of client results.

## About This Portfolio

Welcome to my portfolio, showcasing practical work across business analysis, database design, data management, process improvement and data analytics.

As a Business Analyst working within the insurance sector, I am particularly interested in how business requirements can be translated into well-designed data solutions, effective processes and meaningful management information.

The projects in this portfolio demonstrate a combination of business and technical skills, including requirements analysis, process design, data modelling, SQL development, data validation and solution design.

My approach is to understand the business problem first, establish the underlying requirements and data relationships, and then design, build and validate an appropriate solution.

## Projects

### 01 — BDX Runoff: Business Analysis & Data Design

An insurance settlement and bordereau reporting project exploring how a complex financial process can be translated into structured business requirements, database design and controlled reporting.

Key areas include:
- Business requirements and acceptance criteria
- Process mapping and workflow design
- Relational database design and entity relationships
- SQL-based validation and reconciliation
- Paid bordereau processing and settlement controls

[View Project 01](./01-bdx-runoff/)

### 02 — Insurance Portfolio Analytics

A relational database and analytics project focused on insurance policies, premiums, claims, brokers, binders and underwriting performance.

The project explores how insurance data can be structured to support portfolio reporting, business analysis and management information.

Key areas include:
- Relational database design and SQL
- Policy, premium and claims analysis
- Broker and underwriting performance
- Renewals and year-on-year analysis
- Commission, brokerage and loss ratio reporting
- Data quality and validation

[View Project 02](./02-insurance-portfolio-analytics/)

### 03 — GadgetClient: Data Mapping & Process Automation

A proof-of-concept solution designed to automate the processing of client-supplied data files through configurable mapping, standardisation, validation and reporting workflows.

The project explores how a repeatable data-processing framework can reduce manual intervention, improve consistency and provide better operational controls.

Key areas include:
- Configurable client data mapping
- Automated file processing
- Data standardisation and validation
- Exception handling and controlled reprocessing
- Bordereau and reporting outputs
- Process automation and system design

[View Project 03](./03-gadgetclient-data-mapping.md)

### 04 — Insurance Data Cleansing Pipeline

An end-to-end SQL project building a repeatable, auditable pipeline to transform raw insurance policy data into validated, reporting- or migration-ready outputs.

The project covers the full data lifecycle: raw ingestion, profiling, business-rule definition, standardisation, staging, validation, exception management, clean loading, reconciliation and safe batch reruns.

Key areas include:
- Raw data profiling across multiple source systems
- Business-approved cleansing and transformation rules
- Premium, commission, date, currency and reference-data validation
- Staging and clean database layers
- Exception management and data lineage
- Batch processing, idempotency and reconciliation

[View Project 04](./04-insurance-data-cleansing/)

### 05 — SQL Learnings & Reference Library

A standalone library of reusable SQL learning notes collected across the portfolio. Each guide explains a SQL concept in plain English, breaks down the syntax, highlights common mistakes and includes practical exercises.

Current topics include:
- TIMESTAMPDIFF() and development-month calculations
- Cumulative window functions and running totals
- CASE WHEN, conditional aggregation and business rules

[View Project 05 — SQL Learnings](./05-sql-learnings/)

## Skills & Technologies

**Business Analysis**
- Requirements elicitation and documentation
- Process mapping and workflow design
- Functional requirements and acceptance criteria
- Stakeholder engagement and solution design

**Data & Analytics**
- SQL query development and problem-solving
- Joins, CTEs, subqueries and window functions
- Aggregations, conditional logic and data manipulation
- Data quality, reconciliation and validation
- Database design, relationships and data modelling

**Tools & Technologies**
- MySQL
- Python
- GitHub
- Power BI

## Approach

Each project starts with a business problem and works towards a practical solution.

I aim to demonstrate not only the technical implementation, but also the reasoning behind the design decisions, the business rules involved, the controls required and how the resulting solution supports the wider business process.

This portfolio will continue to evolve as I develop and document further projects.
