# QuickBooks Online Integration – New-QB

## Overview

Salesforce QuickBooks Online integration for Freight Trans Manager (FTM).

The integration supports Customer synchronization, Invoice synchronization and Equipment-level Expense synchronization.

## Features

### Customer Synchronization

- Create QuickBooks Customers from Salesforce Account records.
- Update existing Customers.
- Map billing addresses, email addresses and phone numbers.
- Prevent duplicate Customer creation.
- Track synchronization status, QuickBooks Customer ID and errors.

### Invoice Synchronization

- Create QuickBooks Invoices from Salesforce Load records.
- Update existing Invoices.
- Synchronize Line Items, amounts, billing information and payment terms.
- Track QuickBooks Invoice ID and synchronization status.

### Equipment Expense Synchronization

- Map Trucks and Trailers to QuickBooks Classes.
- Import eligible QuickBooks expenses by Equipment Class and transaction date range.
- Map QuickBooks expense accounts to Salesforce Expense Types.
- Update previously synchronized Expense records using external transaction identifiers.
- Prevent duplicate Expense records.

## Installation Requirements

- Salesforce organization with the required FreightTM managed package.
- QuickBooks Online account.
- Intuit Developer application.
- OAuth 2.0 Client ID and Client Secret.
- Salesforce CLI.

## Included Metadata

- 13 Apex classes, including the test class.
- 3 Visualforce pages.
- 30 custom fields.
- 3 custom buttons.
- Named Credential.
- External Credential.
- External Auth Identity Provider.
- QuickBooks Integration Permission Set.

## Deployment

Deploy the metadata using the package.xml manifest located in the manifest directory.

Ensure all required FreightTM objects, existing custom fields and package dependencies are available in the target organization.

## Post-Deployment Configuration

1. Configure the QuickBooks Realm ID in QuickBooksConfig.
2. Configure the appropriate sandbox or production Named Credential URL.
3. Enter the Intuit Client ID and Client Secret in the External Auth Identity Provider.
4. Register the Salesforce callback URL in the Intuit Developer application.
5. Authenticate the QuickBooks Named Principal.
6. Assign the QuickBooks Integration Permission Set to authorized users.
7. Ensure users have the required underlying FreightTM object and field permissions.
8. Add the QuickBooks custom buttons and fields to the corresponding Salesforce page layouts.
9. Verify QuickBooks Item IDs, expense account mappings and payment terms.
10. Configure QuickBooks Equipment Classes and enable Expense synchronization.
11. Verify the Expense Type picklist includes the required values, including Dispatcher Expense where applicable.

## Named Credential Configuration

Sandbox URL:
https://sandbox-quickbooks.api.intuit.com

Production URL:
https://quickbooks.api.intuit.com

OAuth Scope:
com.intuit.quickbooks.accounting

Authentication:
OAuth 2.0 Authorization Code flow.

Client credentials and OAuth tokens must be configured securely in each target Salesforce organization.

## Permission Set

The QuickBooks_Integration Permission Set provides supplemental access to integration-specific Apex classes, Visualforce pages, custom fields, objects and the External Credential Principal.

Existing FreightTM business permissions must be assigned separately.

## Security

- Client Secrets, passwords and authentication tokens must not be stored in source control.
- Each Salesforce environment must be authorized separately.
- QuickBooks company-specific IDs must be verified before synchronization.
- Use sandbox environments for development and testing.

## Validation Status

- API connectivity: Successfully tested.
- Customer creation: Successfully tested.
- Invoice creation: Successfully tested.
- Customer and Invoice update scenarios: Require further validation.
- Equipment Expense synchronization: Requires further validation.
- Duplicate prevention: Requires further validation.
- Cleaned Permission Set: Requires non-admin user testing.
- Apex test coverage: Requires further validation before production deployment.

General overhead allocation is not included in the currently validated functionality.

## Testing

Refer to the QuickBooks Integration Sandbox Testing Guide for detailed testing instructions, example data and expected results.
