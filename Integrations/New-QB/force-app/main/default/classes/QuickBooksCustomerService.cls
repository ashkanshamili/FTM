public without sharing class QuickBooksCustomerService {

    public class SyncResult {
        public Boolean success;
        public String message;
        public String qbCustomerId;

        public SyncResult(
            Boolean success,
            String message,
            String qbCustomerId
        ) {
            this.success = success;
            this.message = message;
            this.qbCustomerId = qbCustomerId;
        }
    }

    // ============================================================
    // PUBLIC ENTRY POINT
    // ============================================================
    public static SyncResult syncCustomer(
        Id accountId
    ) {
        Account accountRecord = [ SELECT Id,Name,
                                 Accounting_Email__c,Accounting_Contact_Phone__c,BillingStreet,BillingCity, 
                                 BillingState,BillingPostalCode,BillingCountry,
                                 FreightTM__General_Email__c,Phone, QB_Customer_Id__c
            FROM Account
            WHERE Id = :accountId
            LIMIT 1
        ];

        try {
            if (String.isBlank(accountRecord.Name)) {
                return saveFailure(
                    accountRecord.Id,
                    'Account Name is required.'
                );
            }

            String qbCustomerId = accountRecord.QB_Customer_Id__c;

            // ====================================================
            // EXISTING SALESFORCE â†” QB MAPPING
            // ====================================================
            if (!String.isBlank(qbCustomerId)) {
                return updateExistingCustomer(
                    accountRecord,
                    qbCustomerId
                );
            }

            // ====================================================
            // NO STORED QB ID
            //
            // Search QuickBooks using DisplayName.
            // ====================================================
            Map<String, Object> existing =
                findCustomerByDisplayName(
                    accountRecord.Name
                );

            if (existing != null) {
                qbCustomerId =
                    QuickBooksApi.getString(
                        existing,
                        'Id'
                    );

                if (!String.isBlank(qbCustomerId)) {
                    
                    return updateExistingCustomer(
                        accountRecord,
                        qbCustomerId
                    );
                }
            }

            // ====================================================
            // CREATE NEW CUSTOMER
            // ====================================================
            return createCustomer(
                accountRecord
            );

        } catch (Exception ex) {
            return saveFailure(
                accountRecord.Id,
                ex.getMessage()
            );
        }
    }

    // ============================================================
    // CREATE CUSTOMER
    // ============================================================
    private static SyncResult createCustomer(
        Account accountRecord
    ) {
        Map<String, Object> payload =
            buildCustomerPayload(
                accountRecord
            );

        Map<String, Object> response =
            QuickBooksApi.post(
                '/customer',
                payload
            );

        Map<String, Object> customer =
            QuickBooksApi.getObject(
                response,
                'Customer'
            );

        if (customer == null) {
            throw new QuickBooksApi.QuickBooksException(
                'QuickBooks returned a successful response but no Customer object.'
            );
        }

        String qbCustomerId =
            QuickBooksApi.getString(
                customer,
                'Id'
            );

        if (String.isBlank(qbCustomerId)) {
            throw new QuickBooksApi.QuickBooksException(
                'QuickBooks did not return a Customer ID.'
            );
        }

        Account updateAccount = new Account(
                Id = accountRecord.Id,
                QB_Customer_Id__c = qbCustomerId,
                QB_Sync_Status__c = 'Success',
                QB_Last_Error__c = null,
                QB_Last_Sync__c = System.now()
            );

        update updateAccount;

        return new SyncResult(
            true,
            'Customer has been created in QuickBooks.',
            qbCustomerId
        );
    }

    // ============================================================
    // UPDATE CUSTOMER
    // ============================================================
    private static SyncResult updateExistingCustomer(
        Account accountRecord,
        String qbCustomerId
    ) {

        Map<String, Object> response =
            QuickBooksApi.get(
                '/customer/' +
                EncodingUtil.urlEncode(
                    qbCustomerId,
                    'UTF-8'
                )
            );

        Map<String, Object> existingCustomer =
            QuickBooksApi.getObject(
                response,
                'Customer'
            );

        if (existingCustomer == null) {
            throw new QuickBooksApi.QuickBooksException(
                'QuickBooks Customer ID ' +
                qbCustomerId +
                ' could not be found.'
            );
        }

        String syncToken =
            QuickBooksApi.getString(
                existingCustomer,
                'SyncToken'
            );

        if (String.isBlank(syncToken)) {
            throw new QuickBooksApi.QuickBooksException(
                'QuickBooks did not return a SyncToken for Customer ' +
                qbCustomerId +
                '.'
            );
        }

        Map<String, Object> payload =
            buildCustomerPayload(
                accountRecord
            );

        payload.put(
            'Id',
            qbCustomerId
        );

        payload.put(
            'SyncToken',
            syncToken
        );

        payload.put(
            'sparse',
            true
        );

        Map<String, Object> updateResponse =
            QuickBooksApi.post(
                '/customer',
                payload
            );

        Map<String, Object> customer =
            QuickBooksApi.getObject(
                updateResponse,
                'Customer'
            );

        if (customer == null) {
            throw new QuickBooksApi.QuickBooksException(
                'QuickBooks did not return the updated Customer.'
            );
        }

        Account updateAccount = new Account(
                Id = accountRecord.Id,
                QB_Customer_Id__c = qbCustomerId,
                QB_Sync_Status__c = 'Success',
                QB_Last_Error__c = null,
                QB_Last_Sync__c = System.now()
            );

        update updateAccount;

        return new SyncResult(
            true,
            'Customer has been updated in QuickBooks.',
            qbCustomerId
        );
    }

    // ============================================================
    // FIND CUSTOMER BY DISPLAY NAME
    // ============================================================
    private static Map<String, Object>
        findCustomerByDisplayName(
            String displayName
        ) {
        String safeName =
            String.escapeSingleQuotes(
                displayName
            );

        String query =
            'select * from Customer ' +
            'where DisplayName = \'' +
            safeName +
            '\' maxresults 1';

        Map<String, Object> response = QuickBooksApi.query(query);

        Map<String, Object> queryResponse = QuickBooksApi.getObject(
                response,
                'QueryResponse'
            );

        if (queryResponse == null) {
            return null;
        }

        List<Object> customers = QuickBooksApi.getList(
                queryResponse,
                'Customer'
            );

        if (
            customers == null ||
            customers.isEmpty()
        ) {
            return null;
        }

        return (Map<String, Object>) customers[0];
    }

    // ============================================================
    // CUSTOMER JSON
    // ============================================================
    private static Map<String, Object> buildCustomerPayload(
        Account accountRecord
    ) {
        Map<String, Object> customer =
            new Map<String, Object>();
        
        // ====================================================
        // CUSTOMER NAME
        // ====================================================
        customer.put('DisplayName', accountRecord.Name);
        customer.put('CompanyName', accountRecord.Name);
        
        // ====================================================
        // GENERAL EMAIL
        // ====================================================
        if (!String.isBlank(
            accountRecord.FreightTM__General_Email__c
        )) {
            customer.put(
                'PrimaryEmailAddr',
                new Map<String, Object>{
                    'Address' =>
                        accountRecord.FreightTM__General_Email__c
                        }
            );
        }
        
        // ====================================================
        // PHONE
        // ====================================================
        String phone =
            !String.isBlank(
                accountRecord.Accounting_Contact_Phone__c
            )
            ? accountRecord.Accounting_Contact_Phone__c
            : accountRecord.Phone;
        
        if (!String.isBlank(phone)) {
            customer.put(
                'PrimaryPhone',
                new Map<String, Object>{
                    'FreeFormNumber' => phone
                        }
            );
        }
        
        // ====================================================
        // PHYSICAL ADDRESS -> QUICKBOOKS BILLING ADDRESS
        // ====================================================
        Map<String, Object> billAddr =
            new Map<String, Object>();
        
        putIfNotBlank(
            billAddr,
            'Line1',
            accountRecord.BillingStreet
        );
        
        putIfNotBlank(
            billAddr,
            'City',
            accountRecord.BillingCity
        );
        
        putIfNotBlank(
            billAddr,
            'CountrySubDivisionCode',
            accountRecord.BillingState
        );
        
        putIfNotBlank(
            billAddr,
            'PostalCode',
            accountRecord.BillingPostalCode
        );
        
        putIfNotBlank(
            billAddr,
            'Country',
            accountRecord.BillingCountry
        );
        
        if (!billAddr.isEmpty()) {
            customer.put('BillAddr', billAddr);
        }
        
        return customer;
    }

    private static void putIfNotBlank(
        Map<String, Object> values,
        String key,
        String value
    ) {

        if (!String.isBlank(value)) {
            values.put(
                key,
                value
            );
        }
    }

    // ============================================================
    // ERROR
    // ============================================================
    private static SyncResult saveFailure(
        Id accountId,
        String errorMessage
    ) {
        try {

            update new Account(
                Id = accountId,
                QB_Sync_Status__c = 'Error',
                QB_Last_Error__c = errorMessage,
                QB_Last_Sync__c = System.now()
            );

        } catch (Exception logException) {
            System.debug(
                LoggingLevel.ERROR,
                logException.getMessage()
            );
        }

        return new SyncResult(
            false,
            errorMessage,
            null
        );
    }
}