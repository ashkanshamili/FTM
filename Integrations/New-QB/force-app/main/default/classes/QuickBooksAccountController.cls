public with sharing class QuickBooksAccountController {

    public Account accountRecord { get; private set; }

    private Id accountId;

    public QuickBooksAccountController(
        ApexPages.StandardController controller
    ) {
        accountId = controller.getId();
        loadAccount();
    }

    // ====================================================
    // LOAD ACCOUNT
    // ====================================================
    private void loadAccount() {

        accountRecord = [
            SELECT Id,
                   Name,
                   BillingStreet,
                   BillingCity,
                   BillingState,
                   BillingPostalCode,
                   BillingCountry,
                   FreightTM__General_Email__c,
                   Phone,
                   Accounting_Contact_Phone__c,
                   QB_Customer_Id__c,
                   QB_Sync_Status__c,
                   QB_Last_Error__c,
                   QB_Last_Sync__c
            FROM Account
            WHERE Id = :accountId
            WITH USER_MODE
            LIMIT 1
        ];
    }

    // ====================================================
    // PHONE DISPLAY
    // ====================================================
    public String getCustomerPhone() {

        return !String.isBlank(
            accountRecord.Accounting_Contact_Phone__c
        )
        ? accountRecord.Accounting_Contact_Phone__c
        : accountRecord.Phone;
    }

    // ====================================================
    // CREATE / UPDATE BUTTON LABEL
    // ====================================================
    public String getActionLabel() {

        return String.isBlank(
            accountRecord.QB_Customer_Id__c
        )
        ? 'Create Customer in QuickBooks'
        : 'Update Customer in QuickBooks';
    }

    // ====================================================
    // SYNCHRONIZE CUSTOMER
    // ====================================================
    public PageReference syncCustomer() {

        try {

            // Recheck access before the synchronization.
            loadAccount();

            if (!Account.SObjectType.getDescribe().isUpdateable()
                || !Account.QB_Customer_Id__c.getDescribe().isUpdateable()
                || !Account.QB_Sync_Status__c.getDescribe().isUpdateable()
                || !Account.QB_Last_Error__c.getDescribe().isUpdateable()
                || !Account.QB_Last_Sync__c.getDescribe().isUpdateable()) {

                ApexPages.addMessage(
                    new ApexPages.Message(
                        ApexPages.Severity.ERROR,
                        'You do not have permission to synchronize this Account.'
                    )
                );

                return null;
            }

            QuickBooksCustomerService.SyncResult result =
                QuickBooksCustomerService.syncCustomer(accountId);

            ApexPages.addMessage(
                new ApexPages.Message(
                    result.success
                    ? ApexPages.Severity.CONFIRM
                    : ApexPages.Severity.ERROR,
                    result.message
                )
            );

            loadAccount();

        } catch (Exception ex) {

            ApexPages.addMessage(
                new ApexPages.Message(
                    ApexPages.Severity.ERROR,
                    ex.getMessage()
                )
            );
        }

        return null;
    }
}