public without sharing class QuickBooksConfig {

    // ============================================================
    // NAMED CREDENTIAL
    // ============================================================
    public static final String NAMED_CREDENTIAL = 'QuickBooks';

    // QuickBooks Sandbox Company ID.
    // Replace when configuring Production.
    public static final String REALM_ID = '9341458871771506';

    // ============================================================
    // INVOICE CONFIGURATION
    // ============================================================
    public static final String DEFAULT_QB_ITEM_ID = '1';

    public static final Integer DEFAULT_DUE_DAYS = 30;

    // ============================================================
    // HTTP CONFIGURATION
    // ============================================================
    public static final Integer TIMEOUT_MS = 120000;

    public static final Integer QUERY_PAGE_SIZE = 100;

    // ============================================================
    // EXPENSE CONFIGURATION
    // ============================================================
    public static final String EXPENSE_SOURCE = 'QuickBooks';

    public static final String EXPENSE_SYNC_SUCCESS = 'Success';

    public static final String EXPENSE_SYNC_ERROR = 'Error';

    public static final String DEFAULT_EXPENSE_TYPE = 'Other';

    // ============================================================
    // EQUIPMENT CONFIGURATION
    // ============================================================
    public static final String TRUCK_TYPE = 'Truck';

    public static final String TRAILER_TYPE = 'Trailer';

    public static final String GENERAL_OVERHEAD_CLASS_ID = '1000000006';

    // ============================================================
    // SUPPORTED TRANSACTION TYPES
    // ============================================================
    public static final String PURCHASE = 'Purchase';

    public static final String BILL = 'Bill';

    public static final String JOURNAL_ENTRY = 'JournalEntry';

    public static final String VENDOR_CREDIT = 'VendorCredit';

    @TestVisible
    private QuickBooksConfig() {}
}












/*
token:
{
  "accessToken": "eyJhbGciOiJkaXIiLCJlbmMiOiJBMTI4Q0JDLUhTMjU2IiwieC5vcmciOiJIMCJ9..TMqYa1FPpfSW1Tx3BI5Dsg.8J3iI4NSqTmfaT8QnQOrO2FynlWV0dN6A2Vv3FWSHRGADIo4pqGMxCTTVDUv_7f0euw0rtvErwTinkWyHUjPfdCz3ti81mzdh3MIMK9-bbld7_NKqS69qYs8x5CMiadgq88nJ-Hb_ZvBZGcWcVW0zhP-eoN2ZWR0h_7CuDWx5hKKV2GosAuXg75pp7klb4fqI5rZS4htKBIrbEDTr3NgTynFu1HXFXE2-S5k8DiCH4Sds-Sls7-e6SsZm9QDjgkmQLMNlmR3PqEm43h5x5MOrEQf9zM23Xkm1f0-YrLycuX0w-t_iEnHraueiZ9Z1SPnBcn1PO_P8uPEY8hP0qpvBs7c3dhyUNQvck6vludGCIUVFFHB4k8OQeJXdpXWKtSFwNGp-U15s_NxoCNErgryOnG0qSbnj_8tvLVQeUDQtQItzT_B_laPvn1AWgcIHbhOCxiAgEYwRMSFwPRh1p-XJinByU2ewFieAw4SZQnHCHJ06VRvLa79Ev5qMSw4Bgost0_sMkkd6-bKDcE1iE3W20ERRxAS-ceZn8Qi5A8LuApb4xN-HcvzdTzxiKskKWn0srrey5Xowovz9mbM8Mc2rSS8j0cy27_mDgEDIejnUOW5uohjYgwKkyWuRnF9G7lC.RahzBjRKfOpPfwgH82duIQ",
  "refreshToken": "RT1-255-H0-18054560335gk2uwqmx01xjlmudpe1",
  "expires_in": 3600,
  "x_refresh_token_expires_in": 8726400,
  "idToken": "eyJraWQiOiJPUElDUFJEMDUxMDIwMjMiLCJhbGciOiJSUzI1NiJ9.eyJhdWQiOlsiQUJLbXNqRG5NcEZyUlVZWEN6NnpnWHJZUlNxYW42b0hCRTFlclo4cmNKTDNqckRZQzAiXSwic3ViIjoiNTM1OTYzMDItNjM5NC0zMDk5LTgwMzgtYmFjYTMyNjVhMjE3IiwicmVhbG1pZCI6IjkzNDE0NTg4NTUwODAyNDMiLCJhdXRoX3RpbWUiOjE3OTY3Mjk1OTEsImlzcyI6Imh0dHBzOi8vb2F1dGgucGxhdGZvcm0uaW50dWl0LmNvbS9vcC92MSIsImV4cCI6MTc5NjczMzIzMywiaWF0IjoxNzk2NzI5NjMzfQ.kdA9WzvqAJILZLeCUWkA6q4RL0-ad9qBORROl_1expdv4kA_ZCbAPcr0eoNdezLgPX9zqkNkaMVAZH_UldJvw4WeCpokox3WcyUFPr98Yk5WxVUO4_6CPfx7-c8SETFx2TTPBeDc34GbhFfrOUQIbau2fQVz4yJRkth1STP2vONWH3RuYy1Tn_As4jbnGLdkTnVwltukX2-TR9DGVaWcwsUhBulSwkuiqYsgbGdQjrSfwyEHI5BNUOmA8VV_BdxCvS-U80zw33eUyrEwhsTJEPIarN5v0sP-XXdgEA18S4px26VkXuy501h6KBg-zb2alkF5x5q12Me6kxofKz_22Q"
}
*/

/*
 Realm ID:
 {
  "CompanyInfo": {
    "CompanyName": "Sandbox Company US 84bc",
    "LegalName": "Sandbox Company US 84bc",
    "CompanyAddr": {
      "Id": "1",
      "Line1": "123 Sierra Way",
      "City": "San Pablo",
      "CountrySubDivisionCode": "CA",
      "PostalCode": "87999"
    },
    "CustomerCommunicationAddr": {
      "Id": "1",
      "Line1": "123 Sierra Way",
      "City": "San Pablo",
      "CountrySubDivisionCode": "CA",
      "PostalCode": "87999"
    },
    "LegalAddr": {
      "Id": "1",
      "Line1": "123 Sierra Way",
      "City": "San Pablo",
      "CountrySubDivisionCode": "CA",
      "PostalCode": "87999"
    },
    "CustomerCommunicationEmailAddr": {
      "Address": "hedi84.ghasemi@gmail.com"
    },
    "PrimaryPhone": {},
    "CompanyStartDate": "2026-12-08",
    "FiscalYearStartMonth": "January",
    "Country": "US",
    "Email": {
      "Address": "hedi84.ghasemi@gmail.com"
    },
    "WebAddr": {},
    "SupportedLanguages": "en",
    "DefaultTimeZone": "America/Los_Angeles",
    "NameValue": [
      {
        "Name": "NonTracking",
        "Value": "false"
      },
      {
        "Name": "IsQbdtMigrated",
        "Value": "false"
      },
      {
        "Name": "CompanyType",
        "Value": "Other"
      },
      {
        "Name": "SubscriptionStatus",
        "Value": "SUBSCRIBED"
      },
      {
        "Name": "OfferingSku",
        "Value": "QuickBooks Online Plus"
      },
      {
        "Name": "PayrollFeature",
        "Value": "false"
      },
      {
        "Name": "AccountantFeature",
        "Value": "false"
      },
      {
        "Name": "ItemCategoriesFeature",
        "Value": "true"
      },
      {
        "Name": "AssignedTime",
        "Value": "2026-12-08T02:00:07-08:00"
      }
    ],
    "domain": "QBO",
    "sparse": false,
    "Id": "1",
    "SyncToken": "9",
    "MetaData": {
      "CreateTime": "2026-12-08T02:00:07-08:00",
      "LastUpdatedTime": "2026-12-08T02:47:20-08:00"
    }
  },
  "time": "2026-12-08T03:36:42.712-08:00"
}
 */