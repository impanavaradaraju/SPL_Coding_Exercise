## Note: script files are renamed with .txt extension due to email attachment restrictions; please rename back to .ps1 before running.
- main.ps1 -> main.ps1.txt
- Reporting_script.ps1 -> Reporting_script.ps1.txt

## Requirement SPL_Coding_Exercise
Create a small script or application that programmatically retrieves data then cleans and normalizes that data for a downstream 

# Dataset selected and rational
- Dataset selected: SPL Checkouts 2018 - 2022
- I am selecting the checkouts 2018 - 2022 because it has multiple columns which means it has realistic, high-volume operational dataset with both time-series and bibliographic dimensions.
- This dataset is well suited for demonstrating:
    - Cleaning and normalizing text, numerical and categorial fields.
    - Validation of numeric values and handling of missing inconsistent metadata
    - Preparation of a downstream-ready fact table suitable for analytics and can be used to get stats for reporting


# Overview of solution structure
This solution is a single PowerShell script that:
1. Runs a Socrata query using `$where` to filter records to the desired time window (2018–2022) and `$select` to pull only the needed columns and `$limit` to pull as many rows as needed
2. Calls the Socrata API  using `Invoke-RestMethod` and retrieves records.
4. Cleans and normalizes the returned data into a consistent schema using a `foreach` loop and outputs a normalized data
5. Exports the cleaned dataset to a CSV file for downstream analysis.
Output file: `Library_Checkouts_2018-2022.csv`


# Key normalization and validation decisions
-  `$where`: restrict results to Jan 2018 through Dec 2022 using checkoutyear and checkoutmonth
-  `$select` ans `$limit`:request only relevant fields to reduce payload size 
- During the cleaning loop, rows are skipped if:
- Any required fields are missing.
- Any required numeric fields fail parsing: - CheckoutYear, CheckoutMonth, Checkouts are converted using `[int]::TryParse()`
- Values fall outside acceptable ranges:


# Normalization for downstream consistency
- Normalized date key: creates a monthly time key with `Get-Date -Year $year -Month $month -Day 1`
  - Why? the dataset is month-granular; setting day to 1 creates a consistent date for sorting and time-series charting.
- Trim whitespace: Title, MaterialType, UsageClass, and other text fields are trimmed to avoid grouping errors caused by trailing spaces.
- Default values for missing categories: Why? keeps category fields usable in downstream grouping instead of null-heavy output.
- Publication year cleanup:
  - Some rows contain bracketed years like [2016] -  Normalization removes brackets using regex: `'\[(\d{4})\]' → '$1'` to standardize publication year format.


# Output
Each valid row is transformed into a [PSCustomObject] with consistent column names:
- CheckoutDate, Title, MaterialType, UsageClass, Checkouts, ISBN, Creator, Subjects, Publisher, PublicationYear
This object becomes one CSV row.


# Error-handling and failure scenarios
- API request failures
Handled with try/catch: Network failure / DNS issues, Invalid URL issues, HTTP errors (403, 429, 500, etc)
When this happens the script:
 - Prints a clear error message
 - Exits with a non-zero status code to signal failure
- Handles bad or inconsistent input  like missing values and inconsistent data


# What I would improve or extend with more time

1) Reporting:
    - With more time, I would extend this into a small reporting pipeline designed for decision-making and continuous improvement
2) Write scripts to get stats for Power BI reporting and operational decisions. For example:
    - Top Titles by highest checkouts (Top 10 or Top N per year)
    - Top Publishers by total checkouts
    - Most-used Material Types and Checkout Types

3) Upload artifacts to SharePoint:
    - Instead of writing outputs only to the local filesystem, I would publish cleaned outputs to a SharePoint document so stakeholders and tools can access the latest dataset efficiently. This gives Central storage and versioning, can connect Power BI reports for easy refresh etc


## Note:
- In the main script, I have included a SharePoint upload snippet (using PnP.PowerShell) that demonstrates how to upload the CSV content directly 
- I also included example reporting script in a separate file to show how the summary tables can be generated and optionally uploaded the same way.
- I use colored console output to clearly separate pipeline stages and highlight key metrics like record counts and successful exports. This improves readability when running batch scripts or debugging long-running integrations.

## Dry run description
A dry run to verify the pipeline end-to-end quickly without pulling a large dataset and to confirm:
- the Socrata endpoint works
- the $where filter is valid
- the cleaning/normalization logic works
- the output schema looks correct 

How to perform a dry run?
- Set '$limit' = 10 
- Run the command .\main.ps1 in the terminal
Confirm:
- Records retrieved: 10
- Records after cleaning: 10
- Preview showing first 5 rows and a csv file with all the rows 

