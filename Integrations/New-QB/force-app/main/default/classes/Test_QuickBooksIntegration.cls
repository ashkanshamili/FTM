@IsTest(SeeAllData=false)
private class Test_QuickBooksIntegration {   

    // ========================================================
    // QUICKBOOKS HTTP MOCK
    // ========================================================

    private class QuickBooksMock implements HttpCalloutMock {

        private Boolean returnError;
        private Decimal expenseAmount;

        public QuickBooksMock() {
            this.returnError = false;
            this.expenseAmount = 500;
        }

        public QuickBooksMock(
            Boolean returnError,
            Decimal expenseAmount
        ) {
            this.returnError = returnError;
            this.expenseAmount = expenseAmount;
        }

        public HttpResponse respond(HttpRequest req) {

            HttpResponse res = new HttpResponse();

            res.setHeader(
                'Content-Type',
                'application/json'
            );

            String endpoint = EncodingUtil.urlDecode(
                req.getEndpoint(),
                'UTF-8'
            ).toLowerCase();

            // ================================================
            // ERROR RESPONSE
            // ================================================

            if (returnError) {

                res.setStatusCode(400);

                res.setBody(
                    '{"Fault":{"Error":[{' +
                    '"Message":"Test QuickBooks Error",' +
                    '"Detail":"Invalid test request",' +
                    '"code":"4000"' +
                    '}]}}'
                );

                return res;
            }

            res.setStatusCode(200);

            // ================================================
            // QUERY RESPONSES
            // ================================================

            if (endpoint.contains('/query')) {

                if (endpoint.contains('from term')) {

                    res.setBody(
                        '{"QueryResponse":{"Term":[' +
                        '{"Id":"1","Name":"Due on receipt",' +
                        '"DueDays":0,"Active":true},' +
                        '{"Id":"5","Name":"Net 10",' +
                        '"DueDays":10,"Active":true},' +
                        '{"Id":"2","Name":"Net 15",' +
                        '"DueDays":15,"Active":true},' +
                        '{"Id":"3","Name":"Net 30",' +
                        '"DueDays":30,"Active":true}' +
                        ']}}'
                    );

                } else if (
                    endpoint.contains('from customer')
                ) {

                    res.setBody(
                        '{"QueryResponse":{}}'
                    );

                } else if (
                    endpoint.contains('from invoice')
                ) {

                    res.setBody(
                        '{"QueryResponse":{}}'
                    );

                } else if (
                    endpoint.contains('from class')
                ) {

                    res.setBody(
                        '{"QueryResponse":{"Class":[' +
                        '{"Id":"1000000001",' +
                        '"Name":"Truck 000",' +
                        '"Active":true},' +
                        '{"Id":"1000000004",' +
                        '"Name":"Truck TR-11",' +
                        '"Active":true}' +
                        ']}}'
                    );

                } else if (
                    endpoint.contains('from purchase')
                ) {

                    res.setBody(
                        JSON.serialize(
                            new Map<String, Object>{
                                'QueryResponse' =>
                                    new Map<String, Object>{
                                        'Purchase' =>
                                            new List<Object>{
                                                buildPurchase(
                                                    expenseAmount
                                                )
                                            }
                                    }
                            }
                        )
                    );

                } else if (
                    endpoint.contains('from account')
                ) {

                    res.setBody(
                        '{"QueryResponse":{"Account":[' +
                        '{"Id":"56",' +
                        '"Name":"Fuel",' +
                        '"AccountType":"Expense",' +
                        '"Active":true}' +
                        ']}}'
                    );

                } else {

                    res.setBody(
                        '{"QueryResponse":{}}'
                    );
                }

                return res;
            }

            // ================================================
            // CUSTOMER RESPONSE
            // ================================================

            if (endpoint.contains('/customer')) {

                res.setBody(
                    '{"Customer":{' +
                    '"Id":"58",' +
                    '"SyncToken":"0",' +
                    '"DisplayName":"QB Test Customer",' +
                    '"Active":true' +
                    '}}'
                );

                return res;
            }

            // ================================================
            // INVOICE RESPONSE
            // ================================================

            if (endpoint.contains('/invoice')) {

                if (req.getMethod() == 'POST') {

                    Map<String, Object> payload =
                        (Map<String, Object>)
                        JSON.deserializeUntyped(
                            req.getBody()
                        );

                    System.assertNotEquals(
                        null,
                        payload.get('CustomerRef')
                    );

                    System.assertNotEquals(
                        null,
                        payload.get('Line')
                    );

                    payload.put('Id', '146');
                    payload.put('SyncToken', '1');

                    res.setBody(
                        JSON.serialize(
                            new Map<String, Object>{
                                'Invoice' => payload
                            }
                        )
                    );

                } else {

                    res.setBody(
                        '{"Invoice":{' +
                        '"Id":"146",' +
                        '"SyncToken":"0",' +
                        '"DocNumber":"QB-TEST",' +
                        '"TotalAmt":1000,' +
                        '"Balance":1000' +
                        '}}'
                    );
                }

                return res;
            }

            // ================================================
            // PURCHASE RESPONSE
            // ================================================

            if (endpoint.contains('/purchase')) {

                res.setBody(
                    JSON.serialize(
                        new Map<String, Object>{
                            'Purchase' =>
                                buildPurchase(expenseAmount)
                        }
                    )
                );

                return res;
            }

            // ================================================
            // ITEM RESPONSE
            // ================================================

            if (endpoint.contains('/item')) {

                res.setBody(
                    '{"Item":{' +
                    '"Id":"1",' +
                    '"Name":"Services",' +
                    '"Active":true,' +
                    '"Type":"Service"' +
                    '}}'
                );

                return res;
            }

            res.setBody('{}');

            return res;
        }
    }
    
    // ========================================================
    // QUICKBOOKS EXPENSE CONTROLLER PAGINATION MOCK
    // ========================================================
    private class ExpensePaginationMock implements HttpCalloutMock {
        
        private String scenario;
        private Integer purchaseQueryCount = 0;
        
        public ExpensePaginationMock(String scenario) {
            
            this.scenario = scenario;
        }
        
        public HttpResponse respond(HttpRequest req) {
            
            String endpoint = EncodingUtil.urlDecode(
                req.getEndpoint(),
                'UTF-8'
            ).toLowerCase();
            
            // Reuse the existing mock for other endpoints.
            if (
                !endpoint.contains('/query') ||
                !endpoint.contains('from purchase')
            ) {
                return new QuickBooksMock().respond(req);
            }
            
            purchaseQueryCount++;
            
            List<Object> purchases = new List<Object>();
            
            // ====================================================
            // SCENARIO 1: NO EXPENSES
            // ====================================================
            if (scenario == 'EMPTY') {
                
                // Return an empty purchase list.
            }
            
            // ====================================================
            // SCENARIO 2: UNSUPPORTED CURRENCY
            // ====================================================
            else if (scenario == 'WARNING') {
                
                Map<String, Object> purchase =
                    buildPurchase(500);
                
                purchase.put(
                    'CurrencyRef',
                    new Map<String, Object>{
                        'value' => 'EUR'
                            }
                );
                
                purchases.add(purchase);
            }
            
            // ====================================================
            // SCENARIO 3: PAGINATION WITHOUT WARNINGS
            // ====================================================
            else if (scenario == 'PAGINATION') {
                
                if (purchaseQueryCount == 1) {
                    
                    for (
                        Integer i = 0;
                        i < QuickBooksConfig.QUERY_PAGE_SIZE;
                        i++
                    ) {
                        
                        Map<String, Object> purchase =
                            buildPurchase(100);
                        
                        purchase.put(
                            'Id',
                            String.valueOf(1000 + i)
                        );
                        
                        List<Object> lines =
                            (List<Object>) purchase.get('Line');
                        
                        Map<String, Object> line =
                            (Map<String, Object>) lines[0];
                        
                        Map<String, Object> detail =
                            (Map<String, Object>) line.get(
                                'AccountBasedExpenseLineDetail'
                            );
                        
                        // Expenses belong to another truck.
                        detail.put(
                            'ClassRef',
                            new Map<String, Object>{
                                'value' => '1000000004',
                                    'name' => 'Truck TR-11'
                                    }
                        );
                        
                        purchases.add(purchase);
                    }
                    
                } else {
                    
                    // Second page contains an eligible expense.
                    purchases.add(buildPurchase(500));
                }
            }
            
            // ====================================================
            // SCENARIO 4: PAGINATION WITH WARNINGS
            // ====================================================
            else if (scenario == 'PAGINATION_WARNING') {
                
                if (purchaseQueryCount == 1) {
                    
                    for (
                        Integer i = 0;
                        i < QuickBooksConfig.QUERY_PAGE_SIZE;
                        i++
                    ) {
                        
                        Map<String, Object> purchase =
                            buildPurchase(100);
                        
                        purchase.put(
                            'Id',
                            String.valueOf(2000 + i)
                        );
                        
                        purchase.put(
                            'CurrencyRef',
                            new Map<String, Object>{
                                'value' => 'EUR'
                                    }
                        );
                        
                        purchases.add(purchase);
                    }
                    
                } else {
                    
                    purchases.add(buildPurchase(500));
                }
            }
            
            // ====================================================
            // BUILD RESPONSE
            // ====================================================
            HttpResponse res = new HttpResponse();
            
            res.setStatusCode(200);
            
            res.setHeader(
                'Content-Type',
                'application/json'
            );
            
            res.setBody(
                JSON.serialize(
                    new Map<String, Object>{
                        'QueryResponse' =>
                            new Map<String, Object>{
                                'Purchase' => purchases,
                                    'startPosition' =>
                                    purchaseQueryCount == 1
                                    ? 1
                                    : QuickBooksConfig.QUERY_PAGE_SIZE + 1,
                                        'maxResults' => purchases.size()
                                        }
                    }
                )
            );
            
            return res;
        }
    }
    
    // ========================================================
    // EXISTING INVOICE QUERY MOCK
    // ========================================================
    private class ExistingInvoiceQueryMock
        implements HttpCalloutMock {
            
            public HttpResponse respond(HttpRequest req) {
                
                String endpoint = EncodingUtil.urlDecode(
                    req.getEndpoint(),
                    'UTF-8'
                ).toLowerCase();
                
                if (
                    endpoint.contains('/query') &&
                    endpoint.contains('from invoice')
                ) {
                    
                    HttpResponse res = new HttpResponse();
                    
                    res.setStatusCode(200);
                    
                    res.setHeader(
                        'Content-Type',
                        'application/json'
                    );
                    
                    res.setBody(
                        '{"QueryResponse":{"Invoice":[' +
                        '{"Id":"146","SyncToken":"0"}' +
                        ']}}'
                    );
                    
                    return res;
                }
                
                // Confirm that an existing invoice is updated.
                if (
                    endpoint.contains('/invoice') &&
                    req.getMethod() == 'POST'
                ) {
                    
                    Map<String, Object> payload =
                        (Map<String, Object>)
                        JSON.deserializeUntyped(req.getBody());
                    
                    System.assertEquals(
                        '146',
                        payload.get('Id')
                    );
                    
                    System.assertEquals(
                        '0',
                        payload.get('SyncToken')
                    );
                }
                
                return new QuickBooksMock().respond(req);
            }
        }

    // ========================================================
    // MOCK QUICKBOOKS PURCHASE
    // ========================================================

    private static Map<String, Object> buildPurchase(
        Decimal amount
    ) {

        return new Map<String, Object>{

            'Id' => '145',
            'SyncToken' => '0',
            'TxnDate' => String.valueOf(Date.today()),
            'PaymentType' => 'CreditCard',
            'TotalAmt' => amount,
            'Credit' => false,

            'CurrencyRef' => new Map<String, Object>{
                'value' => 'USD'
            },

            'EntityRef' => new Map<String, Object>{
                'value' => '10',
                'name' => 'QB Test Vendor',
                'type' => 'Vendor'
            },

            'Line' => new List<Object>{

                new Map<String, Object>{

                    'Id' => '1',
                    'Amount' => amount,
                    'Description' => 'QB Test Fuel Expense',

                    'DetailType' =>
                        'AccountBasedExpenseLineDetail',

                    'AccountBasedExpenseLineDetail' =>
                        new Map<String, Object>{

                            'AccountRef' =>
                                new Map<String, Object>{
                                    'value' => '56',
                                    'name' => 'Automobile:Fuel'
                                },

                            'ClassRef' =>
                                new Map<String, Object>{
                                    'value' => '1000000001',
                                    'name' => 'Truck 000'
                                }
                        }
                }
            }
        };
    }
    
    // ========================================================
    // BUILD EXPENSE CONTROLLER FOR TESTING
    // ========================================================
    private static QuickBooksExpenseController
        buildExpenseController() {
            
            FreightTM__Truck__c truck = [
                
                SELECT Id, Name
                FROM FreightTM__Truck__c
                WHERE QB_Class_Id__c = '1000000001'
                LIMIT 1
            ];
            
            QuickBooksExpenseController controller =
                new QuickBooksExpenseController(
                    new ApexPages.StandardController(truck)
                );
            
            controller.fromDate =
                Date.today().addDays(-7);
            
            controller.toDate =
                Date.today();
            
            return controller;
        }

    // ========================================================
    // TEST DATA
    // ========================================================

    @TestSetup
    static void setupTestData() {

        Account customer = new Account(
            Name = 'QB Test Customer',
            Phone = '1234567890',
            FreightTM__General_Email__c =
                'test@example.com',
            Accounting_Contact_Phone__c =
                '1234567890',
            BillingStreet = '100 Test Street',
            BillingCity = 'Dallas',
            BillingState = 'Texas',
            BillingPostalCode = '75001',
            BillingCountry = 'United States',
            Terms__c = 'Net 30',
            QB_Customer_Id__c = '58'
        );

        insert customer;

        Account newCustomer = new Account(
            Name = 'QB New Customer',
            Phone = '1234567890',
            FreightTM__General_Email__c =
                'customer@example.com',
            Terms__c = 'Net 30'
        );

        insert newCustomer;

        // ====================================================
        // EQUIPMENT
        // ====================================================

        List<FreightTM__Truck__c> trucks =
            new List<FreightTM__Truck__c>{

                new FreightTM__Truck__c(
                    Name = 'QB Truck 000',
                    FreightTM__Type__c = 'Truck',
                    FreightTM__Active__c = true,
                    QB_Class_Id__c = '1000000001',
                    QB_Class_Name__c = 'Truck 000',
                    QB_Expense_Sync_Enabled__c = true
                ),

                new FreightTM__Truck__c(
                    Name = 'QB Truck TR-11',
                    FreightTM__Type__c = 'Truck',
                    FreightTM__Active__c = true,
                    QB_Class_Id__c = '1000000004',
                    QB_Class_Name__c = 'Truck TR-11',
                    QB_Expense_Sync_Enabled__c = true
                ),

                new FreightTM__Truck__c(
                    Name = 'QB Truck WEX',
                    FreightTM__Type__c = 'Truck',
                    FreightTM__Active__c = true,
                    QB_Class_Id__c = '1000000005',
                    QB_Class_Name__c = 'Truck WEX',
                    QB_Expense_Sync_Enabled__c = true
                )
            };

        insert trucks;

        // ====================================================
        // LOAD
        // ====================================================

        FreightTM__Load__c loadRecord =
            new FreightTM__Load__c(

                FreightTM__Customer__c = customer.Id,

                FreightTM__Truck__c = trucks[0].Id,

                FreightTM__Rate__c = 1000,

                FreightTM__Billed_On__c = Date.today(),

                FreightTM__Pickup_Date__c = Date.today(),

                FreightTM__Delivery_Date__c =
                    Date.today().addDays(1)
            );

        insert loadRecord;
    }

    // ========================================================
    // TEST QUICKBOOKS CONFIG
    // ========================================================

    @IsTest
    static void testConfiguration() {

        System.assertEquals(
            'QuickBooks',
            QuickBooksConfig.NAMED_CREDENTIAL
        );

        System.assert(
            !String.isBlank(QuickBooksConfig.REALM_ID)
        );

        System.assert(
            !String.isBlank(
                QuickBooksConfig.DEFAULT_QB_ITEM_ID
            )
        );

        System.assertEquals(
            30,
            QuickBooksConfig.DEFAULT_DUE_DAYS
        );

        System.assertEquals(
            100,
            QuickBooksConfig.QUERY_PAGE_SIZE
        );

        System.assertEquals(
            'Purchase',
            QuickBooksConfig.PURCHASE
        );

        System.assertEquals(
            'Other',
            QuickBooksConfig.DEFAULT_EXPENSE_TYPE
        );
    }

    // ========================================================
    // TEST QUICKBOOKS API
    // ========================================================

    @IsTest
    static void testQuickBooksApi() {

        Test.setMock(
            HttpCalloutMock.class,
            new QuickBooksMock()
        );

        Test.startTest();

        Map<String, Object> response =
            QuickBooksApi.get('/customer/58');

        Map<String, Object> customer =
            QuickBooksApi.getObject(
                response,
                'Customer'
            );

        System.assertEquals(
            '58',
            QuickBooksApi.getString(customer, 'Id')
        );

        Map<String, Object> postResponse =
            QuickBooksApi.post(
                '/customer',
                new Map<String, Object>{
                    'DisplayName' => 'Test Customer'
                }
            );

        System.assertNotEquals(
            null,
            QuickBooksApi.getObject(
                postResponse,
                'Customer'
            )
        );

        List<Object> accounts =
            QuickBooksApi.queryPage(
                'Account',
                'Active = true',
                1,
                100
            );

        List<Object> terms =
            QuickBooksApi.queryRecords(
                'Term',
                'SELECT * FROM Term'
            );

        Test.stopTest();

        System.assertEquals(1, accounts.size());

        System.assertEquals(4, terms.size());

        Map<String, Object> values =
            new Map<String, Object>{
                'Amount' => 100.50,
                'Name' => 'Test'
            };

        System.assertEquals(
            100.50,
            QuickBooksApi.getDecimal(values, 'Amount')
        );

        System.assertEquals(
            null,
            QuickBooksApi.getDecimal(null, 'Amount')
        );

        System.assertEquals(
            null,
            QuickBooksApi.getString(null, 'Name')
        );

        System.assertEquals(
            null,
            QuickBooksApi.getObject(null, 'Customer')
        );

        System.assertEquals(
            null,
            QuickBooksApi.getList(null, 'Line')
        );
    }

    // ========================================================
    // TEST API ERROR
    // ========================================================

    @IsTest
    static void testApiError() {

        Test.setMock(
            HttpCalloutMock.class,
            new QuickBooksMock(true, 500)
        );

        Boolean exceptionThrown = false;

        Test.startTest();

        try {

            QuickBooksApi.get('/customer/58');

        } catch (
            QuickBooksApi.QuickBooksException ex
        ) {

            exceptionThrown = true;

            System.assert(
                !String.isBlank(ex.getMessage())
            );
        }

        Test.stopTest();

        System.assertEquals(
            true,
            exceptionThrown
        );
    }

    // ========================================================
    // TEST API PAGINATION VALIDATION
    // ========================================================

    @IsTest
    static void testInvalidPagination() {

        Boolean exceptionThrown = false;

        try {

            QuickBooksApi.queryPage(
                'Purchase',
                null,
                0,
                100
            );

        } catch (
            QuickBooksApi.QuickBooksException ex
        ) {

            exceptionThrown = true;
        }

        System.assertEquals(true, exceptionThrown);

        exceptionThrown = false;

        try {

            QuickBooksApi.queryPage(
                'InvalidEntity',
                null,
                1,
                100
            );

        } catch (
            QuickBooksApi.QuickBooksException ex
        ) {

            exceptionThrown = true;
        }

        System.assertEquals(true, exceptionThrown);
    }

    // ========================================================
    // TEST CUSTOMER CREATION AND ACCOUNT CONTROLLER
    // ========================================================

    @IsTest
    static void testCustomerCreate() {

        Account customer = [

            SELECT Id, Name
            FROM Account
            WHERE Name = 'QB New Customer'
            LIMIT 1
        ];

        Test.setMock(
            HttpCalloutMock.class,
            new QuickBooksMock()
        );

        ApexPages.StandardController standardController =
            new ApexPages.StandardController(customer);

        QuickBooksAccountController controller =
            new QuickBooksAccountController(
                standardController
            );

        System.assertEquals(
            'Create Customer in QuickBooks',
            controller.getActionLabel()
        );

        System.assertEquals(
            '1234567890',
            controller.getCustomerPhone()
        );

        Test.startTest();

        controller.syncCustomer();

        Test.stopTest();

        Account updatedCustomer = [

            SELECT Id,
                   QB_Customer_Id__c,
                   QB_Sync_Status__c,
                   QB_Last_Error__c,
                   QB_Last_Sync__c
            FROM Account
            WHERE Id = :customer.Id
        ];

        System.assertEquals(
            'Success',
            updatedCustomer.QB_Sync_Status__c,
            'Customer synchronization failed. Error: ' +
            String.valueOf(updatedCustomer.QB_Last_Error__c)
        );
        
        System.assertEquals(
            null,
            updatedCustomer.QB_Last_Error__c,
            'Last Error should be cleared after successful synchronization.'
        );

        System.assertEquals(
            '58',
            updatedCustomer.QB_Customer_Id__c
        );

        System.assertNotEquals(
            null,
            updatedCustomer.QB_Last_Sync__c
        );

        System.assertEquals(
            'Update Customer in QuickBooks',
            controller.getActionLabel()
        );
    }

    // ========================================================
    // TEST CUSTOMER UPDATE
    // ========================================================

    @IsTest
    static void testCustomerUpdate() {

        Account customer = [

            SELECT Id
            FROM Account
            WHERE Name = 'QB Test Customer'
            LIMIT 1
        ];

        Test.setMock(
            HttpCalloutMock.class,
            new QuickBooksMock()
        );

        Test.startTest();

        QuickBooksCustomerService.SyncResult result =
            QuickBooksCustomerService.syncCustomer(
                customer.Id
            );

        Test.stopTest();

        System.assertEquals(
            true,
            result.success,
            result.message
        );

        System.assertEquals(
            '58',
            result.qbCustomerId
        );
    }

    // ========================================================
    // TEST CUSTOMER FAILURE
    // ========================================================

    @IsTest
    static void testCustomerFailure() {

        Account customer = [

            SELECT Id
            FROM Account
            WHERE Name = 'QB Test Customer'
            LIMIT 1
        ];

        Test.setMock(
            HttpCalloutMock.class,
            new QuickBooksMock(true, 500)
        );

        Test.startTest();

        QuickBooksCustomerService.SyncResult result =
            QuickBooksCustomerService.syncCustomer(
                customer.Id
            );

        Test.stopTest();

        System.assertEquals(false, result.success);

        Account updatedCustomer = [

            SELECT QB_Sync_Status__c,
                   QB_Last_Error__c
            FROM Account
            WHERE Id = :customer.Id
        ];

        System.assertEquals(
            'Error',
            updatedCustomer.QB_Sync_Status__c
        );

        System.assertNotEquals(
            null,
            updatedCustomer.QB_Last_Error__c
        );
    }

    // ========================================================
    // TEST INVOICE CREATION
    // ALSO EXERCISES PAYMENT TERM RESOLUTION
    // ========================================================

    @IsTest
    static void testInvoiceCreate() {

        FreightTM__Load__c loadRecord = [

            SELECT Id, Name
            FROM FreightTM__Load__c
            LIMIT 1
        ];

        Test.setMock(
            HttpCalloutMock.class,
            new QuickBooksMock()
        );

        Test.startTest();

        QuickBooksInvoiceService.SyncResult result =
            QuickBooksInvoiceService.syncInvoice(
                loadRecord.Id
            );

        Test.stopTest();

        System.assertEquals(
            true,
            result.success,
            result.message
        );

        FreightTM__Load__c updatedLoad = [

            SELECT QB_Invoice_Id__c,
                   QB_Sync_Status__c,
                   QB_Last_Error__c,
                   Invoice_Sent_to_QB__c,
                   QB_Last_Sync__c
            FROM FreightTM__Load__c
            WHERE Id = :loadRecord.Id
        ];

        System.assertEquals(
            '146',
            updatedLoad.QB_Invoice_Id__c
        );

        System.assertEquals(
            'Success',
            updatedLoad.QB_Sync_Status__c
        );

        System.assertEquals(
            true,
            updatedLoad.Invoice_Sent_to_QB__c
        );

        System.assertNotEquals(
            null,
            updatedLoad.QB_Last_Sync__c
        );
    }

    // ========================================================
    // TEST INVOICE CONTROLLER
    // ========================================================

    @IsTest
    static void testInvoiceController() {

        FreightTM__Load__c loadRecord = [

            SELECT Id, Name
            FROM FreightTM__Load__c
            LIMIT 1
        ];

        Test.setMock(
            HttpCalloutMock.class,
            new QuickBooksMock()
        );

        QuickBooksInvoiceController controller =
            new QuickBooksInvoiceController(
                new ApexPages.StandardController(
                    loadRecord
                )
            );

        System.assertEquals(
            false,
            controller.getInvoiceExistsInQuickBooks()
        );

        System.assertEquals(
            true,
            controller.getHasBaseRate()
        );

        System.assertEquals(
            1000,
            controller.getBaseFreightRate()
        );

        System.assertEquals(
            0,
            controller.getAdditionalCharges()
        );

        System.assertEquals(
            Date.today(),
            controller.getInvoiceDate()
        );

        System.assert(
            controller.getBaseFreightDescription()
                .contains('Freight Charge')
        );

        System.assertEquals(
            '',
            controller.getShipVia()
        );

        System.assertEquals(
            'Create Invoice in QuickBooks',
            controller.getActionLabel()
        );

        Test.startTest();

        controller.syncInvoice();

        Test.stopTest();

        System.assertEquals(
            true,
            controller.getInvoiceExistsInQuickBooks()
        );

        System.assertEquals(
            'Update Invoice in QuickBooks',
            controller.getActionLabel()
        );
    }

    // ========================================================
    // TEST INVOICE UPDATE
    // ========================================================

    @IsTest
    static void testInvoiceUpdate() {

        FreightTM__Load__c loadRecord = [

            SELECT Id
            FROM FreightTM__Load__c
            LIMIT 1
        ];

        loadRecord.QB_Invoice_Id__c = '146';

        update loadRecord;

        Test.setMock(
            HttpCalloutMock.class,
            new QuickBooksMock()
        );

        Test.startTest();

        QuickBooksInvoiceService.SyncResult result =
            QuickBooksInvoiceService.syncInvoice(
                loadRecord.Id
            );

        Test.stopTest();

        System.assertEquals(
            true,
            result.success,
            result.message
        );

        System.assertEquals(
            '146',
            result.qbInvoiceId
        );
    }

    // ========================================================
    // TEST INVOICE FAILURE
    // ========================================================

    @IsTest
    static void testInvoiceFailure() {

        FreightTM__Load__c loadRecord = [

            SELECT Id
            FROM FreightTM__Load__c
            LIMIT 1
        ];

        Test.setMock(
            HttpCalloutMock.class,
            new QuickBooksMock(true, 500)
        );

        Test.startTest();

        QuickBooksInvoiceService.SyncResult result =
            QuickBooksInvoiceService.syncInvoice(
                loadRecord.Id
            );

        Test.stopTest();

        System.assertEquals(
            false,
            result.success
        );

        FreightTM__Load__c updatedLoad = [

            SELECT QB_Sync_Status__c,
                   QB_Last_Error__c
            FROM FreightTM__Load__c
            WHERE Id = :loadRecord.Id
        ];

        System.assertEquals(
            'Error',
            updatedLoad.QB_Sync_Status__c
        );

        System.assertNotEquals(
            null,
            updatedLoad.QB_Last_Error__c
        );
    }

    // ========================================================
    // TEST FLEET SERVICE
    // ========================================================

    @IsTest
    static void testFleetService() {

        Test.setMock(
            HttpCalloutMock.class,
            new QuickBooksMock()
        );

        Test.startTest();

        Map<String, FreightTM__Truck__c> equipment =
            QuickBooksFleetService.getEquipmentByClassId();

        List<FreightTM__Truck__c> eligibleTrucks =
            QuickBooksFleetService.getEligibleTrucks();

        List<Object> qbClasses =
            QuickBooksFleetService.getQuickBooksClasses(1);

        Test.stopTest();

        System.assertEquals(
            3,
            equipment.size()
        );

        System.assertEquals(
            true,
            equipment.containsKey('1000000001')
        );

        System.assertEquals(
            3,
            eligibleTrucks.size()
        );

        System.assertEquals(
            2,
            qbClasses.size()
        );
    }

    // ========================================================
    // TEST EXPENSE TYPE MAPPING
    // ========================================================

    @IsTest
    static void testExpenseMapper() {

        System.assertEquals(
            'Fuel Card Use',
            QuickBooksExpenseMapper.getExpenseType(
                '56',
                'Automobile:Fuel',
                'Truck'
            )
        );

        System.assertEquals(
            'IFTA',
            QuickBooksExpenseMapper.getExpenseType(
                '1150040000',
                'IFTA',
                'Truck'
            )
        );

        System.assertEquals(
            'IFTA',
            QuickBooksExpenseMapper.getExpenseType(
                '1150040000',
                'Taxes:IFTA',
                'Truck'
            )
        );

        System.assertEquals(
            'Truck Repair',
            QuickBooksExpenseMapper.getExpenseType(
                '75',
                'Equipment Repairs',
                'Truck'
            )
        );

        System.assertEquals(
            'Trailer Repair',
            QuickBooksExpenseMapper.getExpenseType(
                '75',
                'Equipment Repairs',
                'Trailer'
            )
        );

        System.assertEquals(
            'Dispatcher Expense',
            QuickBooksExpenseMapper.getExpenseType(
                '1150040001',
                'Dispatcher Expenses',
                'Truck'
            )
        );

        System.assertEquals(
            'Advertising',
            QuickBooksExpenseMapper.getExpenseType(
                '7',
                'Advertising',
                'Truck'
            )
        );

        System.assertEquals(
            'Other',
            QuickBooksExpenseMapper.getExpenseType(
                '999',
                'Unknown Expense',
                'Truck'
            )
        );

        System.assertEquals(
            'Other',
            QuickBooksExpenseMapper.getExpenseType(
                '999',
                null
            )
        );

        System.assertEquals(
            null,
            QuickBooksExpenseMapper.getPaymentMethod(
                null
            )
        );

        System.assertEquals(
            null,
            QuickBooksExpenseMapper.getPaymentMethod(
                'Unknown'
            )
        );

        QuickBooksExpenseMapper.getPaymentMethod(
            'CreditCard'
        );

        QuickBooksExpenseMapper.getPaymentMethod(
            'Cash'
        );

        QuickBooksExpenseMapper.getPaymentMethod(
            'Check'
        );

        System.assertEquals(
            QuickBooksConfig.REALM_ID +
                ':Purchase:145:1',

            QuickBooksExpenseMapper.buildExternalKey(
                'Purchase',
                '145',
                '1'
            )
        );

        System.assertEquals(
            'Test',
            QuickBooksExpenseMapper.truncate(
                'Test Description',
                4
            )
        );

        System.assertEquals(
            'Test',
            QuickBooksExpenseMapper.truncate(
                'Test',
                100
            )
        );

        System.assertEquals(
            null,
            QuickBooksExpenseMapper.truncate(
                null,
                100
            )
        );
    }

    // ========================================================
    // TEST INVALID EXTERNAL KEY
    // ========================================================

    @IsTest
    static void testInvalidExternalKey() {

        Boolean exceptionThrown = false;

        try {

            QuickBooksExpenseMapper.buildExternalKey(
                'Purchase',
                null,
                '1'
            );

        } catch (
            QuickBooksApi.QuickBooksException ex
        ) {

            exceptionThrown = true;
        }

        System.assertEquals(
            true,
            exceptionThrown
        );
    }

    // ========================================================
    // TEST EXPENSE CREATION
    // ========================================================

    @IsTest
    static void testExpenseCreate() {

        Test.setMock(
            HttpCalloutMock.class,
            new QuickBooksMock()
        );

        Test.startTest();

        QuickBooksExpenseService.SyncResult result =
            QuickBooksExpenseService.syncPurchase('145');

        Test.stopTest();

        System.assertEquals(
            1,
            result.created,
            JSON.serialize(result.messages)
        );

        System.assertEquals(0, result.failed);

        FreightTM__Expense__c expense = [

            SELECT Id,
                   FreightTM__Amount__c,
                   FreightTM__Type__c,
                   FreightTM__Status__c,
                   FreightTM__Truck__c,
                   FreightTM__Include_in_Settlement__c,
                   QB_Sync_Status__c,
                   Expense_Source__c
            FROM FreightTM__Expense__c
            WHERE QB_Transaction_Id__c = '145'
            LIMIT 1
        ];

        System.assertEquals(
            500,
            expense.FreightTM__Amount__c
        );

        System.assertEquals(
            'Fuel Card Use',
            expense.FreightTM__Type__c
        );

        System.assertEquals(
            'Paid',
            expense.FreightTM__Status__c
        );

        System.assertEquals(
            false,
            expense.FreightTM__Include_in_Settlement__c
        );

        System.assertEquals(
            'Success',
            expense.QB_Sync_Status__c
        );

        System.assertEquals(
            'QuickBooks',
            expense.Expense_Source__c
        );

        System.assertNotEquals(
            null,
            expense.FreightTM__Truck__c
        );
    }

    // ========================================================
    // TEST EXPENSE UPDATE AND DUPLICATE PREVENTION
    // ========================================================

    @IsTest
    static void testExpenseUpdateAndDuplicate() {

        Test.startTest();

        // No HTTP callouts are made by processPurchases.
        // This allows both imports in one transaction.

        QuickBooksExpenseService.SyncResult firstResult =
            QuickBooksExpenseService.processPurchases(
                new List<Object>{
                    buildPurchase(500)
                }
            );

        System.assertEquals(
            1,
            firstResult.created,
            JSON.serialize(firstResult.messages)
        );

        FreightTM__Expense__c originalExpense = [

            SELECT Id
            FROM FreightTM__Expense__c
            WHERE QB_Transaction_Id__c = '145'
            LIMIT 1
        ];

        QuickBooksExpenseService.SyncResult secondResult =
            QuickBooksExpenseService.processPurchases(
                new List<Object>{
                    buildPurchase(650)
                }
            );

        Test.stopTest();

        System.assertEquals(
            0,
            secondResult.created
        );

        System.assertEquals(
            1,
            secondResult.updated,
            JSON.serialize(secondResult.messages)
        );

        List<FreightTM__Expense__c> expenses = [

            SELECT Id,
                   FreightTM__Amount__c,
                   QB_Original_Amount__c,
                   QB_External_Key__c
            FROM FreightTM__Expense__c
            WHERE QB_Transaction_Id__c = '145'
        ];

        System.assertEquals(
            1,
            expenses.size()
        );

        System.assertEquals(
            originalExpense.Id,
            expenses[0].Id
        );

        System.assertEquals(
            650,
            expenses[0].FreightTM__Amount__c
        );

        System.assertEquals(
            650,
            expenses[0].QB_Original_Amount__c
        );
    }

    // ========================================================
    // TEST EXPENSE PAGE SYNCHRONIZATION
    // ========================================================

    @IsTest
    static void testExpensePage() {

        Test.setMock(
            HttpCalloutMock.class,
            new QuickBooksMock()
        );

        Test.startTest();

        QuickBooksExpenseService.SyncResult result =
            QuickBooksExpenseService.syncPurchasePage(
                Date.today().addDays(-7),
                Date.today(),
                1
            );

        Test.stopTest();

        System.assertEquals(
            1,
            result.created,
            JSON.serialize(result.messages)
        );

        System.assertEquals(
            0,
            result.failed
        );
    }

    // ========================================================
    // TEST EMPTY PURCHASE LIST
    // ========================================================

    @IsTest
    static void testEmptyPurchases() {

        QuickBooksExpenseService.SyncResult result =
            QuickBooksExpenseService.processPurchases(
                new List<Object>()
            );

        System.assertEquals(0, result.processed);
        System.assertEquals(0, result.created);
        System.assertEquals(0, result.updated);
        System.assertEquals(0, result.failed);
    }

    // ========================================================
    // TEST UNSUPPORTED EXPENSE
    // ========================================================

    @IsTest
    static void testUnsupportedExpense() {

        Map<String, Object> purchase =
            buildPurchase(500);

        purchase.put(
            'CurrencyRef',
            new Map<String, Object>{
                'value' => 'EUR'
            }
        );

        Test.startTest();

        QuickBooksExpenseService.SyncResult result =
            QuickBooksExpenseService.processPurchases(
                new List<Object>{
                    purchase
                }
            );

        Test.stopTest();

        System.assertEquals(0, result.created);
        System.assertEquals(1, result.skipped);
    }

    // ========================================================
    // TEST EXPENSE ALLOCATION
    // ========================================================
    
    @IsTest
    static void testExpenseAllocation() {
        
        Test.startTest();
        
        List<QuickBooksExpenseAllocationService.AllocationResult> allocations =
            QuickBooksExpenseAllocationService.allocateEqually(1000);
        
        Test.stopTest();
        
        System.assertEquals(3, allocations.size());
        
        Decimal totalAllocated = 0;
        
        for (QuickBooksExpenseAllocationService.AllocationResult allocation : allocations) {
            
            System.assertNotEquals(
                null,
                allocation.equipmentId
            );
            
            totalAllocated += allocation.amount;
        }
        
        System.assertEquals(1000, totalAllocated);
        
        System.assertEquals(333.33, allocations[0].amount);
        System.assertEquals(333.33, allocations[1].amount);
        System.assertEquals(333.34, allocations[2].amount);
    }

    // ========================================================
    // TEST EMPTY AND ZERO ALLOCATION
    // ========================================================
    
    @IsTest
    static void testEmptyAllocation() {
        
        System.assertEquals(
            0,
            QuickBooksExpenseAllocationService.allocateEqually(null).size()
        );
        
        List<QuickBooksExpenseAllocationService.AllocationResult> allocations =
            QuickBooksExpenseAllocationService.allocateEqually(0);
        
        System.assertEquals(3, allocations.size());
        
        for (QuickBooksExpenseAllocationService.AllocationResult allocation : allocations) {
            
            System.assertEquals(0, allocation.amount);
            
            System.assertEquals(0, allocation.percentage);
        }
    }

    // ========================================================
    // TEST EXPENSE CONTROLLER
    // ========================================================

    @IsTest
    static void testExpenseController() {

        FreightTM__Truck__c truck = [

            SELECT Id, Name
            FROM FreightTM__Truck__c
            WHERE QB_Class_Id__c = '1000000001'
            LIMIT 1
        ];

        Test.setMock(
            HttpCalloutMock.class,
            new QuickBooksMock()
        );

        QuickBooksExpenseController controller =
            new QuickBooksExpenseController(
                new ApexPages.StandardController(truck)
            );

        System.assertEquals(
            true,
            controller.getCanSynchronize()
        );

        controller.fromDate =
            Date.today().addDays(-7);

        controller.toDate =
            Date.today();

        Test.startTest();

        controller.synchronizeExpenses();

        Test.stopTest();

        System.assertEquals(
            true,
            controller.syncPerformed
        );

        System.assertEquals(
            1,
            controller.created,
            JSON.serialize(controller.syncMessages)
        );

        System.assertEquals(
            0,
            controller.failed
        );

        System.assertEquals(
            false,
            controller.hasMore
        );

        System.assertEquals(
            null,
            controller.synchronizeNextPage()
        );

        System.assertNotEquals(
            null,
            controller.backToEquipment()
        );
    }

    // ========================================================
    // TEST INVALID EXPENSE DATE RANGE
    // ========================================================

    @IsTest
    static void testExpenseControllerInvalidDates() {

        FreightTM__Truck__c truck = [

            SELECT Id
            FROM FreightTM__Truck__c
            LIMIT 1
        ];

        QuickBooksExpenseController controller =
            new QuickBooksExpenseController(
                new ApexPages.StandardController(truck)
            );

        controller.fromDate =
            Date.today().addDays(5);

        controller.toDate =
            Date.today();

        Test.startTest();

        controller.synchronizeExpenses();

        Test.stopTest();

        System.assertEquals(
            false,
            controller.syncPerformed
        );

        System.assertEquals(
            true,
            ApexPages.hasMessages(
                ApexPages.Severity.ERROR
            )
        );
    }

    // ========================================================
    // TEST DISABLED EQUIPMENT
    // ========================================================

    @IsTest
    static void testDisabledEquipment() {

        FreightTM__Truck__c truck = [

            SELECT Id,
                   QB_Expense_Sync_Enabled__c
            FROM FreightTM__Truck__c
            LIMIT 1
        ];

        truck.QB_Expense_Sync_Enabled__c = false;

        update truck;

        QuickBooksExpenseController controller =
            new QuickBooksExpenseController(
                new ApexPages.StandardController(truck)
            );

        System.assertEquals(
            false,
            controller.getCanSynchronize()
        );

        Test.startTest();

        controller.synchronizeExpenses();

        Test.stopTest();

        System.assertEquals(
            true,
            ApexPages.hasMessages(
                ApexPages.Severity.ERROR
            )
        );
    }
    
    // ========================================================
    // TEST ACCOUNT CONTROLLER - ACCOUNTING CONTACT PHONE
    // ========================================================
    
    @IsTest
    static void testAccountControllerAccountingPhone() {
        
        Account customer = [
            SELECT Id,
            Name,
            Phone,
            Accounting_Contact_Phone__c
            FROM Account
            WHERE Name = 'QB Test Customer'
            LIMIT 1
        ];
        
        customer.Phone = '1111111111';
        customer.Accounting_Contact_Phone__c = '2222222222';
        
        update customer;
        
        Test.startTest();
        
        QuickBooksAccountController controller =
            new QuickBooksAccountController(
                new ApexPages.StandardController(customer)
            );
        
        String customerPhone =
            controller.getCustomerPhone();
        
        Test.stopTest();
        
        System.assertEquals(
            '2222222222',
            customerPhone,
            'Accounting Contact Phone should take priority.'
        );
        
        System.assertEquals(
            'Update Customer in QuickBooks',
            controller.getActionLabel()
        );
    }
    
    // ========================================================
    // TEST ACCOUNT CONTROLLER - SYNCHRONIZATION FAILURE
    // ========================================================
    
    @IsTest
    static void testAccountControllerSyncFailure() {
        
        Account customer = [
            SELECT Id, Name
            FROM Account
            WHERE Name = 'QB Test Customer'
            LIMIT 1
        ];
        
        Test.setMock(
            HttpCalloutMock.class,
            new QuickBooksMock(true, 500)
        );
        
        QuickBooksAccountController controller =
            new QuickBooksAccountController(
                new ApexPages.StandardController(customer)
            );
        
        Test.startTest();
        
        PageReference result =
            controller.syncCustomer();
        
        Test.stopTest();
        
        System.assertEquals(
            null,
            result
        );
        
        System.assertEquals(
            true,
            ApexPages.hasMessages(
                ApexPages.Severity.ERROR
            ),
            'An error message should be displayed.'
        );
        
        Account updatedCustomer = [
            SELECT QB_Sync_Status__c,
            QB_Last_Error__c,
            QB_Customer_Id__c
            FROM Account
            WHERE Id = :customer.Id
        ];
        
        System.assertEquals(
            'Error',
            updatedCustomer.QB_Sync_Status__c
        );
        
        System.assert(
            !String.isBlank(updatedCustomer.QB_Last_Error__c),
            'QuickBooks error should be recorded.'
        );
        
        System.assertEquals(
            '58',
            updatedCustomer.QB_Customer_Id__c,
            'Existing QuickBooks Customer ID should be retained.'
        );
    }
    
    // ========================================================
    // TEST ACCOUNT CONTROLLER - EXCEPTION HANDLING
    // ========================================================
    
    @IsTest
    static void testAccountControllerException() {
        
        Account customer = [
            SELECT Id, Name
            FROM Account
            WHERE Name = 'QB New Customer'
            LIMIT 1
        ];
        
        QuickBooksAccountController controller =
            new QuickBooksAccountController(
                new ApexPages.StandardController(customer)
            );
        
        // Make the Account unavailable after initialization.
        delete customer;
        
        Test.startTest();
        
        PageReference result =
            controller.syncCustomer();
        
        Test.stopTest();
        
        System.assertEquals(
            null,
            result
        );
        
        System.assertEquals(
            true,
            ApexPages.hasMessages(
                ApexPages.Severity.ERROR
            ),
            'The controller should handle the missing Account.'
        );
        
        Boolean exceptionMessageFound = false;
        
        for (ApexPages.Message message : ApexPages.getMessages()) {
            
            if (
                message.getSeverity() ==
                ApexPages.Severity.ERROR &&
                !String.isBlank(message.getSummary()) &&
                message.getSummary().contains(
                    'List has no rows'
                )
            ) {
                exceptionMessageFound = true;
            }
        }
        
        System.assertEquals(
            true,
            exceptionMessageFound,
            'The Account query exception should be displayed.'
        );
    }
    
    // ========================================================
    // TEST QUICKBOOKS CONFIG PRIVATE CONSTRUCTOR
    // ========================================================
    
    @IsTest
    static void testConfigConstructor() {
        
        QuickBooksConfig config = new QuickBooksConfig();
        
        System.assertNotEquals(
            null,
            config,
            'Configuration constructor should be accessible in tests.'
        );
    }  
    
    // ========================================================
    // TEST EXPENSE CONTROLLER - NO ELIGIBLE EXPENSES
    // ========================================================
    @IsTest
    static void testExpenseControllerNoExpenses() {
        
        Test.setMock(
            HttpCalloutMock.class,
            new ExpensePaginationMock('EMPTY')
        );
        
        QuickBooksExpenseController controller =
            buildExpenseController();
        
        Test.startTest();
        
        controller.synchronizeExpenses();
        
        Test.stopTest();
        
        System.assertEquals(
            true,
            controller.syncPerformed
        );
        
        System.assertEquals(0, controller.processed);
        System.assertEquals(0, controller.created);
        System.assertEquals(0, controller.updated);
        System.assertEquals(0, controller.failed);
        System.assertEquals(false, controller.hasMore);
        
        System.assertEquals(
            true,
            ApexPages.hasMessages(
                ApexPages.Severity.INFO
            )
        );
        
        Boolean messageFound = false;
        
        for (ApexPages.Message message : ApexPages.getMessages()) {
            
            if (
                message.getSummary().contains(
                    'No eligible expenses were found'
                )
            ) {
                messageFound = true;
            }
        }
        
        System.assertEquals(
            true,
            messageFound,
            'The no eligible expenses message should be displayed.'
        );
    }
    
    // ========================================================
    // TEST EXPENSE CONTROLLER - WARNINGS
    // ========================================================
    @IsTest
    static void testExpenseControllerWarnings() {
        
        Test.setMock(
            HttpCalloutMock.class,
            new ExpensePaginationMock('WARNING')
        );
        
        QuickBooksExpenseController controller =
            buildExpenseController();
        
        Test.startTest();
        
        controller.synchronizeExpenses();
        
        Test.stopTest();
        
        System.assertEquals(
            true,
            controller.syncPerformed
        );
        
        System.assertEquals(0, controller.created);
        
        System.assertEquals(1, controller.skipped);
        
        System.assertEquals(
            true,
            ApexPages.hasMessages(
                ApexPages.Severity.WARNING
            )
        );
        
        System.assert(
            !controller.syncMessages.isEmpty(),
            'Synchronization warnings should be collected.'
        );
        
        for (String message : controller.syncMessages) {
            
            System.assert(
                message.length() <= 500,
                'Synchronization messages must not exceed 500 characters.'
            );
        }
    }
    
    // ========================================================
    // TEST EXPENSE CONTROLLER - PAGINATION
    // ========================================================
    @IsTest
    static void testExpenseControllerPagination() {
        
        Test.setMock(
            HttpCalloutMock.class,
            new ExpensePaginationMock('PAGINATION')
        );
        
        QuickBooksExpenseController controller =
            buildExpenseController();
        
        Test.startTest();
        
        // Process the first page.
        controller.synchronizeExpenses();
        
        System.assertEquals(
            true,
            controller.syncPerformed
        );
        
        System.assertEquals(
            true,
            controller.hasMore
        );
        
        System.assertEquals(
            QuickBooksConfig.QUERY_PAGE_SIZE + 1,
            controller.startPosition
        );
        
        System.assertEquals(
            0,
            controller.created
        );
        
        System.assertEquals(
            true,
            ApexPages.hasMessages(
                ApexPages.Severity.INFO
            )
        );
        
        // Process the second page.
        controller.synchronizeNextPage();
        
        Test.stopTest();
        
        System.assertEquals(
            false,
            controller.hasMore
        );
        
        System.assertEquals(
            1,
            controller.created,
            JSON.serialize(controller.syncMessages)
        );
        
        System.assertEquals(
            0,
            controller.failed
        );
        
        System.assertEquals(
            true,
            ApexPages.hasMessages(
                ApexPages.Severity.CONFIRM
            )
        );
    }
    
    // ========================================================
    // TEST EXPENSE CONTROLLER - DATE RANGE CHANGED
    // ========================================================
    @IsTest
    static void testExpenseControllerDateRangeChanged() {
        
        Test.setMock(
            HttpCalloutMock.class,
            new ExpensePaginationMock('PAGINATION')
        );
        
        QuickBooksExpenseController controller =
            buildExpenseController();
        
        Test.startTest();
        
        controller.synchronizeExpenses();
        
        System.assertEquals(
            true,
            controller.hasMore
        );
        
        Integer previousPosition =
            controller.startPosition;
        
        Integer previousProcessed =
            controller.processed;
        
        Integer previousCallouts =
            Limits.getCallouts();
        
        // Change the selected date range.
        controller.fromDate =
            controller.fromDate.addDays(-1);
        
        // Attempt to process the next page.
        PageReference result =
            controller.synchronizeNextPage();
        
        System.assertEquals(
            previousCallouts,
            Limits.getCallouts(),
            'No additional callout should be made.'
        );
        
        Test.stopTest();
        
        System.assertEquals(null, result);
        
        System.assertEquals(
            previousPosition,
            controller.startPosition
        );
        
        System.assertEquals(
            previousProcessed,
            controller.processed
        );
        
        System.assertEquals(
            true,
            ApexPages.hasMessages(
                ApexPages.Severity.ERROR
            )
        );
        
        Boolean messageFound = false;
        
        for (ApexPages.Message message : ApexPages.getMessages()) {
            
            if (
                message.getSummary().contains(
                    'The date range has changed'
                )
            ) {
                messageFound = true;
            }
        }
        
        System.assertEquals(
            true,
            messageFound,
            'The date range change error should be displayed.'
        );
    }
    
    // ========================================================
    // TEST EXPENSE CONTROLLER - CUMULATIVE WARNINGS
    // ========================================================
    @IsTest
    static void testExpenseControllerCumulativeWarnings() {
        
        Test.setMock(
            HttpCalloutMock.class,
            new ExpensePaginationMock('PAGINATION_WARNING')
        );
        
        QuickBooksExpenseController controller =
            buildExpenseController();
        
        Test.startTest();
        
        // First page: unsupported expenses.
        controller.synchronizeExpenses();
        
        System.assertEquals(
            true,
            controller.hasMore
        );
        
        System.assert(
            controller.skipped > 0
        );
        
        System.assertEquals(
            0,
            controller.created
        );
        
        Integer previousSkipped =
            controller.skipped;
        
        // Second page: valid expense.
        controller.synchronizeNextPage();
        
        Test.stopTest();
        
        System.assertEquals(
            false,
            controller.hasMore
        );
        
        System.assertEquals(
            1,
            controller.created,
            JSON.serialize(controller.syncMessages)
        );
        
        System.assertEquals(
            previousSkipped,
            controller.skipped
        );
        
        Boolean finalWarningFound = false;
        
        for (ApexPages.Message message : ApexPages.getMessages()) {
            
            if (
                message.getSeverity() ==
                ApexPages.Severity.WARNING &&
                message.getSummary().contains(
                    'Synchronization finished with warnings'
                )
            ) {
                finalWarningFound = true;
            }
        }
        
        System.assertEquals(
            true,
            finalWarningFound,
            'Cumulative warnings should be displayed.'
        );
    }
    
    // ========================================================
    // TEST EXPENSE CONTROLLER - MESSAGE LIMIT
    // ========================================================
    @IsTest
    static void testExpenseControllerMessageLimit() {
        
        Test.setMock(
            HttpCalloutMock.class,
            new ExpensePaginationMock('PAGINATION_WARNING')
        );
        
        QuickBooksExpenseController controller =
            buildExpenseController();
        
        Test.startTest();
        
        controller.synchronizeExpenses();
        
        System.assertEquals(
            true,
            controller.hasMore
        );
        
        System.assert(
            controller.syncMessages.size() <= 100
        );
        
        // Simulate accumulated messages from previous pages.
        while (controller.syncMessages.size() < 100) {
            
            controller.syncMessages.add(
                'Previous synchronization warning'
            );
        }
        
        System.assertEquals(
            100,
            controller.syncMessages.size()
        );
        
        // Return another expense with a warning.
        Test.setMock(
            HttpCalloutMock.class,
            new ExpensePaginationMock('WARNING')
        );
        
        controller.synchronizeNextPage();
        
        Test.stopTest();
        
        System.assertEquals(
            100,
            controller.syncMessages.size(),
            'The controller must not collect more than 100 messages.'
        );
        
        System.assertEquals(
            false,
            controller.hasMore
        );
    }
    
    // ========================================================
    // GET TEST LOAD FOR INVOICE CONTROLLER
    // ========================================================
    private static FreightTM__Load__c getInvoiceControllerTestLoad() {
        
        return [
            SELECT Id,
            Name,
            FreightTM__Carrier_Obj__c,
            FreightTM__Customer__c,
            QB_Invoice_Id__c
            FROM FreightTM__Load__c
            WHERE FreightTM__Customer__c != null
            ORDER BY CreatedDate, Id
            LIMIT 1
        ];
    }
    
    // ========================================================
    // INVOICE FAILURE HTTP MOCK
    // ========================================================
    private class InvoiceControllerErrorMock
        implements HttpCalloutMock {
            
            public HttpResponse respond(HttpRequest req) {
                
                HttpResponse res = new HttpResponse();
                
                res.setStatusCode(400);
                
                res.setHeader(
                    'Content-Type',
                    'application/json'
                );
                
                res.setBody(
                    '{"Fault":{"Error":[{' +
                    '"Message":"Invoice synchronization failed",' +
                    '"Detail":"Test QuickBooks API error",' +
                    '"code":"6000"' +
                    '}],"type":"ValidationFault"}}'
                );
                
                return res;
            }
        }
    
    // ========================================================
    // TEST INVOICE CONTROLLER - SYNCHRONIZATION FAILURE
    // ========================================================
    @IsTest
    static void testInvoiceControllerSyncFailure() {
        
        FreightTM__Load__c loadRecord =
            getInvoiceControllerTestLoad();
        
        Test.setCurrentPage(Page.QuickBooksInvoice);
        
        QuickBooksInvoiceController controller =
            new QuickBooksInvoiceController(
                new ApexPages.StandardController(loadRecord)
            );
        
        Test.setMock(
            HttpCalloutMock.class,
            new InvoiceControllerErrorMock()
        );
        
        Test.startTest();
        
        PageReference result = controller.syncInvoice();
        
        Test.stopTest();
        
        System.assertEquals(null, result);
        
        System.assertEquals(
            true,
            ApexPages.hasMessages(
                ApexPages.Severity.ERROR
            ),
            'An error message should be displayed.'
        );
        
        FreightTM__Load__c refreshedLoad = [
            SELECT Id,
            QB_Sync_Status__c,
            QB_Last_Error__c
            FROM FreightTM__Load__c
            WHERE Id = :loadRecord.Id
        ];
        
        System.assertEquals(
            'Error',
            refreshedLoad.QB_Sync_Status__c
        );
        
        System.assert(
            !String.isBlank(refreshedLoad.QB_Last_Error__c),
            'The synchronization error should be recorded.'
        );
    }
    
    // ========================================================
    // TEST INVOICE CONTROLLER - SHIP VIA WITH CARRIER
    // ========================================================
    @IsTest
    static void testInvoiceControllerShipViaWithCarrier() {
        
        FreightTM__Load__c loadRecord =
            getInvoiceControllerTestLoad();
        
        // Create a Carrier using the correct lookup object.
        Schema.SObjectType carrierType =
            FreightTM__Load__c.FreightTM__Carrier_Obj__c
            .getDescribe()
            .getReferenceTo()[0];
        
        SObject carrier = carrierType.newSObject();
        
        if (
            carrierType.getDescribe()
            .fields.getMap().get('Name')
            .getDescribe().isCreateable()
        ) {
            carrier.put('Name', 'Test QuickBooks Carrier');
        }
        
        insert carrier;
        
        Id carrierId = (Id) carrier.get('Id');
        
        SObject savedCarrier = Database.query(
            'SELECT Id, Name FROM ' +
            carrierType.getDescribe().getName() +
            ' WHERE Id = :carrierId'
        );
        
        update new FreightTM__Load__c(
            Id = loadRecord.Id,
            FreightTM__Carrier_Obj__c = carrierId
        );
        
        Test.setCurrentPage(Page.QuickBooksInvoice);
        
        Test.startTest();
        
        QuickBooksInvoiceController controller =
            new QuickBooksInvoiceController(
                new ApexPages.StandardController(loadRecord)
            );
        
        String shipVia = controller.getShipVia();
        
        Test.stopTest();
        
        System.assertEquals(
            carrierId,
            controller.loadRecord.FreightTM__Carrier_Obj__c
        );
        
        System.assertEquals(
            (String) savedCarrier.get('Name'),
            shipVia,
            'Ship Via should display the assigned Carrier name.'
        );
    }
    
    // ========================================================
    // TEST INVOICE CONTROLLER - SHIP VIA WITHOUT CARRIER
    // ========================================================
    @IsTest
    static void testInvoiceControllerShipViaWithoutCarrier() {
        
        FreightTM__Load__c loadRecord =
            getInvoiceControllerTestLoad();
        
        update new FreightTM__Load__c(
            Id = loadRecord.Id,
            FreightTM__Carrier_Obj__c = null
        );
        
        Test.setCurrentPage(Page.QuickBooksInvoice);
        
        Test.startTest();
        
        QuickBooksInvoiceController controller =
            new QuickBooksInvoiceController(
                new ApexPages.StandardController(loadRecord)
            );
        
        String shipVia = controller.getShipVia();
        
        Test.stopTest();
        
        System.assertEquals(
            '',
            shipVia,
            'Ship Via should be empty when no Carrier is assigned.'
        );
    }
    
    // ========================================================
    // TEST INVOICE CONTROLLER - EXCEPTION HANDLING
    // ========================================================
    @IsTest
    static void testInvoiceControllerException() {
        
        FreightTM__Load__c loadRecord =
            getInvoiceControllerTestLoad();
        
        Test.setCurrentPage(Page.QuickBooksInvoice);
        
        QuickBooksInvoiceController controller =
            new QuickBooksInvoiceController(
                new ApexPages.StandardController(loadRecord)
            );
        
        // The controller already contains the Load ID.
        delete loadRecord;
        
        Test.startTest();
        
        PageReference result = controller.syncInvoice();
        
        Test.stopTest();
        
        System.assertEquals(
            null,
            result
        );
        
        System.assertEquals(
            true,
            ApexPages.hasMessages(
                ApexPages.Severity.ERROR
            ),
            'The controller should handle the missing Load.'
        );
        
        Boolean exceptionMessageFound = false;
        
        for (
            ApexPages.Message message :
            ApexPages.getMessages()
        ) {
            
            if (
                message.getSeverity() ==
                ApexPages.Severity.ERROR &&
                message.getSummary().contains(
                    'List has no rows'
                )
            ) {
                exceptionMessageFound = true;
            }
        }
        
        System.assertEquals(
            true,
            exceptionMessageFound,
            'The query exception should be handled.'
        );
    }
    
    @IsTest
    static void testInvoiceServiceWithoutCustomer() {
        
        FreightTM__Load__c loadRecord =
            getInvoiceControllerTestLoad();
        
        update new FreightTM__Load__c(
            Id = loadRecord.Id,
            FreightTM__Customer__c = null
        );
        
        Test.setMock(
            HttpCalloutMock.class,
            new QuickBooksMock()
        );
        
        Test.startTest();
        
        QuickBooksInvoiceService.SyncResult result =
            QuickBooksInvoiceService.syncInvoice(loadRecord.Id);
        
        Test.stopTest();
        
        System.assertEquals(false, result.success);
        
        System.assert(
            result.message.contains(
                'A Customer must be assigned'
            ),
            result.message
        );
        
        FreightTM__Load__c refreshedLoad = [
            SELECT QB_Sync_Status__c,
            QB_Last_Error__c
            FROM FreightTM__Load__c
            WHERE Id = :loadRecord.Id
        ];
        
        System.assertEquals(
            'Error',
            refreshedLoad.QB_Sync_Status__c
        );
        
        System.assert(
            !String.isBlank(refreshedLoad.QB_Last_Error__c)
        );
    }
    
    @IsTest
    static void testInvoiceServiceUnsynchronizedCustomer() {
        
        FreightTM__Load__c loadRecord =
            getInvoiceControllerTestLoad();
        
        update new Account(
            Id = loadRecord.FreightTM__Customer__c,
            QB_Customer_Id__c = null
        );
        
        Test.setMock(
            HttpCalloutMock.class,
            new QuickBooksMock()
        );
        
        Test.startTest();
        
        QuickBooksInvoiceService.SyncResult result =
            QuickBooksInvoiceService.syncInvoice(loadRecord.Id);
        
        Test.stopTest();
        
        System.assertEquals(false, result.success);
        
        System.assert(
            result.message.contains(
                'The Customer has not been synchronized'
            ),
            result.message
        );
    }
    
    @IsTest
    static void testInvoiceServiceWithoutCharges() {
        
        FreightTM__Load__c loadRecord =
            getInvoiceControllerTestLoad();
        
        delete [
            SELECT Id
            FROM FreightTM__Line_Item__c
            WHERE FreightTM__Load__c = :loadRecord.Id
        ];
        
        update new FreightTM__Load__c(
            Id = loadRecord.Id,
            FreightTM__Rate__c = 0
        );
        
        Test.setMock(
            HttpCalloutMock.class,
            new QuickBooksMock()
        );
        
        Test.startTest();
        
        QuickBooksInvoiceService.SyncResult result =
            QuickBooksInvoiceService.syncInvoice(loadRecord.Id);
        
        Test.stopTest();
        
        System.assertEquals(false, result.success);
        
        System.assert(
            result.message.contains(
                'The Load does not contain a Freight Rate'
            ),
            result.message
        );
    }
    
    // ========================================================
    // TEST EXISTING INVOICE MATCH BY DOC NUMBER
    // ========================================================
    @IsTest
    static void testInvoiceServiceMatchByDocNumber() {
        
        FreightTM__Load__c loadRecord =
            getInvoiceControllerTestLoad();
        
        update new FreightTM__Load__c(
            Id = loadRecord.Id,
            QB_Invoice_Id__c = null,
            Invoice_Sent_to_QB__c = false
        );
        
        Test.setMock(
            HttpCalloutMock.class,
            new ExistingInvoiceQueryMock()
        );
        
        Test.startTest();
        
        QuickBooksInvoiceService.SyncResult result =
            QuickBooksInvoiceService.syncInvoice(loadRecord.Id);
        
        Test.stopTest();
        
        System.assertEquals(
            true,
            result.success,
            result.message
        );
        
        System.assertEquals(
            '146',
            result.qbInvoiceId
        );
        
        System.assertEquals(
            'Invoice has been updated in QuickBooks.',
            result.message
        );
        
        FreightTM__Load__c refreshedLoad = [
            SELECT QB_Invoice_Id__c,
            Invoice_Sent_to_QB__c,
            QB_Sync_Status__c
            FROM FreightTM__Load__c
            WHERE Id = :loadRecord.Id
        ];
        
        System.assertEquals(
            '146',
            refreshedLoad.QB_Invoice_Id__c
        );
        
        System.assertEquals(
            true,
            refreshedLoad.Invoice_Sent_to_QB__c
        );
        
        System.assertEquals(
            'Success',
            refreshedLoad.QB_Sync_Status__c
        );
    }
    
    // ========================================================
    // CREATE TEST FACILITY
    // ========================================================
    private static SObject createQBTestFacility(
        String facilityName,
        String street,
        String city,
        String state,
        String postalCode
    ) {
        
        Schema.SObjectType facilityType =
            FreightTM__Load__c.FreightTM__PickupFacility__c
            .getDescribe()
            .getReferenceTo()[0];
        
        SObject facility = facilityType.newSObject();
        
        if (
            facilityType.getDescribe()
            .fields.getMap().get('Name')
            .getDescribe().isCreateable()
        ) {
            facility.put('Name', facilityName);
        }
        
        facility.put(
            'FreightTM__Street__c',
            street
        );
        
        facility.put(
            'FreightTM__City__c',
            city
        );
        
        facility.put(
            'FreightTM__State__c',
            state
        );
        
        facility.put(
            'FreightTM__Zip_Code__c',
            postalCode
        );
        
        facility.put(
            'FreightTM__Country__c',
            'United States'
        );
        
        insert facility;
        
        return facility;
    }
    
    // ========================================================
    // CREATE TEST CARRIER
    // ========================================================
    private static SObject createQBTestCarrier() {
        
        Schema.SObjectType carrierType =
            FreightTM__Load__c.FreightTM__Carrier_Obj__c
            .getDescribe()
            .getReferenceTo()[0];
        
        SObject carrier = carrierType.newSObject();
        
        if (
            carrierType.getDescribe()
            .fields.getMap().get('Name')
            .getDescribe().isCreateable()
        ) {
            carrier.put(
                'Name',
                'QB Invoice Test Carrier'
            );
        }
        
        insert carrier;
        
        Id carrierId = (Id) carrier.get('Id');
        
        return Database.query(
            'SELECT Id, Name FROM ' +
            carrierType.getDescribe().getName() +
            ' WHERE Id = :carrierId'
        );
    }
    
    // ========================================================
    // BUILD TEST LOAD LINE ITEM
    // ========================================================
    private static FreightTM__Line_Item__c buildQBInvoiceLine(
        Id loadId,
        String description,
        Decimal quantity,
        Decimal unitPrice,
        String taxTreatment
    ) {
        
        FreightTM__Line_Item__c lineItem =
            new FreightTM__Line_Item__c();
        
        // Identify the parent lookup from the child relationship.
        for (
            Schema.ChildRelationship relationship :
            FreightTM__Load__c.SObjectType
            .getDescribe().getChildRelationships()
        ) {
            
            if (
                relationship.getRelationshipName() ==
                'FreightTM__Line_Items__r'
            ) {
                
                lineItem.put(
                    relationship.getField()
                    .getDescribe().getName(),
                    loadId
                );
                
                break;
            }
        }
        
        if (
            FreightTM__Line_Item__c.Name
            .getDescribe().isCreateable()
        ) {
            
        }
        
        lineItem.FreightTM__Description__c =
            description;
        
        lineItem.FreightTM__Number_of_Units__c =
            quantity;
        
        lineItem.FreightTM__Unit_Price__c =
            unitPrice;
        
        lineItem.QB_Tax_Treatment__c =
            taxTreatment;
        
        return lineItem;
    }
    
    // ========================================================
    // COMPLETE INVOICE PAYLOAD MOCK
    // ========================================================
    private class CompleteInvoicePayloadMock
        implements HttpCalloutMock {
            
            private String expectedCarrierName;
            
            public Boolean invoicePosted = false;
            
            public CompleteInvoicePayloadMock(
                String carrierName
            ) {
                
                expectedCarrierName = carrierName;
            }
            
            public HttpResponse respond(HttpRequest req) {
                
                String endpoint = EncodingUtil.urlDecode(
                    req.getEndpoint(),
                    'UTF-8'
                ).toLowerCase();
                
                if (
                    endpoint.contains('/invoice') &&
                    req.getMethod() == 'POST'
                ) {
                    
                    invoicePosted = true;
                    
                    Map<String, Object> payload =
                        (Map<String, Object>)
                        JSON.deserializeUntyped(req.getBody());
                    
                    // =================================================
                    // SHIPPING ADDRESS
                    // =================================================
                    Map<String, Object> shipAddr =
                        (Map<String, Object>)
                        payload.get('ShipAddr');
                    
                    System.assertNotEquals(
                        null,
                        shipAddr,
                        'Shipping address is required.'
                    );
                    
                    System.assertEquals(
                        '200 Delivery Street',
                        shipAddr.get('Line1')
                    );
                    
                    System.assertEquals(
                        'Washington',
                        shipAddr.get('City')
                    );
                    
                    System.assertEquals(
                        'DC',
                        shipAddr.get('CountrySubDivisionCode')
                    );
                    
                    System.assertEquals(
                        '20560',
                        shipAddr.get('PostalCode')
                    );
                    
                    System.assertEquals(
                        'United States',
                        shipAddr.get('Country')
                    );
                    
                    // =================================================
                    // SHIP VIA
                    // =================================================
                    Map<String, Object> shipMethod =
                        (Map<String, Object>)
                        payload.get('ShipMethodRef');
                    
                    System.assertNotEquals(
                        null,
                        shipMethod
                    );
                    
                    System.assertEquals(
                        expectedCarrierName,
                        shipMethod.get('value')
                    );
                    
                    System.assertEquals(
                        expectedCarrierName,
                        shipMethod.get('name')
                    );
                    
                    // =================================================
                    // INVOICE LINES
                    // =================================================
                    List<Object> lines =
                        (List<Object>) payload.get('Line');
                    
                    System.assertEquals(
                        4,
                        lines.size()
                    );
                    
                    Boolean taxableFound = false;
                    Boolean nonTaxableFound = false;
                    Boolean defaultTaxFound = false;
                    Boolean freightFound = false;
                    
                    Decimal totalAmount = 0;
                    
                    for (Object rawLine : lines) {
                        
                        Map<String, Object> line =
                            (Map<String, Object>) rawLine;
                        
                        String description =
                            (String) line.get('Description');
                        
                        Decimal amount = Decimal.valueOf(
                            String.valueOf(line.get('Amount'))
                        );
                        
                        totalAmount += amount;
                        
                        System.assert(
                            description.contains(
                                'New York, NY to Washington, DC'
                            ),
                            'Route description is missing.'
                        );
                        
                        Map<String, Object> detail =
                            (Map<String, Object>)
                            line.get('SalesItemLineDetail');
                        
                        // QuickBooks Item.
                        Map<String, Object> itemRef =
                            (Map<String, Object>)
                            detail.get('ItemRef');
                        
                        System.assertEquals(
                            QuickBooksConfig.DEFAULT_QB_ITEM_ID,
                            itemRef.get('value')
                        );
                        
                        // Equipment Class.
                        Map<String, Object> classRef =
                            (Map<String, Object>)
                            detail.get('ClassRef');
                        
                        System.assertNotEquals(
                            null,
                            classRef
                        );
                        
                        System.assertEquals(
                            '1000000001',
                            classRef.get('value')
                        );
                        
                        Map<String, Object> taxCode =
                            (Map<String, Object>)
                            detail.get('TaxCodeRef');
                        
                        if (
                            description.startsWith('Freight Charge')
                        ) {
                            
                            freightFound = true;
                            
                            System.assertEquals(
                                1000,
                                amount
                            );
                            
                        } else if (
                            description.startsWith('Detention Charge')
                        ) {
                            
                            taxableFound = true;
                            
                            System.assertEquals(
                                'TAX',
                                taxCode.get('value')
                            );
                            
                            System.assertEquals(200, amount);
                            
                            System.assertEquals(
                                2,
                                Decimal.valueOf(
                                    String.valueOf(detail.get('Qty'))
                                )
                            );
                            
                        } else if (
                            description.startsWith('Additional Stop')
                        ) {
                            
                            nonTaxableFound = true;
                            
                            System.assertEquals(
                                'NON',
                                taxCode.get('value')
                            );
                            
                            System.assertEquals(150, amount);
                            
                        } else if (
                            description.startsWith('Handling Charge')
                        ) {
                            
                            defaultTaxFound = true;
                            
                            System.assertEquals(
                                null,
                                taxCode,
                                'Default tax should not send TaxCodeRef.'
                            );
                            
                            System.assertEquals(50, amount);
                        }
                    }
                    
                    System.assertEquals(true, freightFound);
                    
                    System.assertEquals(true, taxableFound);
                    
                    System.assertEquals(true, nonTaxableFound);
                    
                    System.assertEquals(true, defaultTaxFound);
                    
                    System.assertEquals(
                        1400,
                        totalAmount
                    );
                }
                
                return new QuickBooksMock().respond(req);
            }
        }
    
    // ========================================================
    // TEST COMPLETE INVOICE PAYLOAD
    // ========================================================
    @IsTest
    static void testInvoiceServiceCompletePayload() {
        
        FreightTM__Load__c loadRecord =
            getInvoiceControllerTestLoad();
        
        // ====================================================
        // CREATE PICKUP FACILITY
        // ====================================================
        SObject pickupFacility = createQBTestFacility(
            'QB Test Pickup',
            '100 Pickup Street',
            'New York',
            'NY',
            '10001'
        );
        
        // ====================================================
        // CREATE DELIVERY FACILITY
        // ====================================================
        SObject deliveryFacility = createQBTestFacility(
            'QB Test Delivery',
            '200 Delivery Street',
            'Washington',
            'DC',
            '20560'
        );
        
        // ====================================================
        // CREATE CARRIER
        // ====================================================
        SObject carrier = createQBTestCarrier();
        
        // ====================================================
        // GET EXISTING TEST EQUIPMENT
        // ====================================================
        FreightTM__Truck__c truck = [
            SELECT Id,
            QB_Class_Id__c
            FROM FreightTM__Truck__c
            WHERE QB_Class_Id__c = '1000000001'
            LIMIT 1
        ];
        
        // ====================================================
        // UPDATE LOAD
        // ====================================================
        update new FreightTM__Load__c(
            
            Id = loadRecord.Id,
            
            FreightTM__PickupFacility__c =
            (Id) pickupFacility.get('Id'),
            
            FreightTM__DeliveryFacility__c =
            (Id) deliveryFacility.get('Id'),
            
            FreightTM__Carrier_Obj__c =
            (Id) carrier.get('Id'),
            
            FreightTM__Truck__c = truck.Id,
            
            FreightTM__Rate__c = 1000,
            
            FreightTM__Pickup_Date__c = Date.today(),
            
            QB_Invoice_Id__c = null
        );
        
        // ====================================================
        // ADDITIONAL LOAD CHARGES
        // ====================================================
        List<FreightTM__Line_Item__c> lines =
            new List<FreightTM__Line_Item__c>{
                
                buildQBInvoiceLine(
                    loadRecord.Id,
                    'Detention Charge',
                    2,
                    100,
                    'Taxable'
                ),
                    
                    buildQBInvoiceLine(
                        loadRecord.Id,
                        'Additional Stop',
                        1,
                        150,
                        'Non-Taxable'
                    ),
                    
                    buildQBInvoiceLine(
                        loadRecord.Id,
                        'Handling Charge',
                        1,
                        50,
                        'Use QuickBooks Default'
                    )
                    };
                        
                        insert lines;
        
        // ====================================================
        // VERIFY SALESFORCE TOTAL
        // ====================================================
        FreightTM__Load__c preparedLoad = [
            SELECT Id,
            FreightTM__Rate__c,
            FreightTM__Total_Line_Items__c,
            FreightTM__Total__c
            FROM FreightTM__Load__c
            WHERE Id = :loadRecord.Id
        ];
        
        System.assertEquals(
            400,
            preparedLoad.FreightTM__Total_Line_Items__c,
            'Additional Load charges should total 400.'
        );
        
        System.assertEquals(
            1400,
            preparedLoad.FreightTM__Total__c,
            'Load total should be 1400.'
        );
        
        // ====================================================
        // SYNCHRONIZE INVOICE
        // ====================================================
        CompleteInvoicePayloadMock mock =
            new CompleteInvoicePayloadMock(
                (String) carrier.get('Name')
            );
        
        Test.setMock(
            HttpCalloutMock.class,
            mock
        );
        
        Test.startTest();
        
        QuickBooksInvoiceService.SyncResult result =
            QuickBooksInvoiceService.syncInvoice(
                loadRecord.Id
            );
        
        Test.stopTest();
        
        System.assertEquals(
            true,
            result.success,
            result.message
        );
        
        System.assertEquals(
            true,
            mock.invoicePosted,
            'Invoice payload must be sent to QuickBooks.'
        );
        
        System.assertEquals(
            '146',
            result.qbInvoiceId
        );
        
        FreightTM__Load__c refreshedLoad = [
            SELECT QB_Invoice_Id__c,
            QB_Sync_Status__c,
            Invoice_Sent_to_QB__c
            FROM FreightTM__Load__c
            WHERE Id = :loadRecord.Id
        ];
        
        System.assertEquals(
            'Success',
            refreshedLoad.QB_Sync_Status__c
        );
        
        System.assertEquals(
            true,
            refreshedLoad.Invoice_Sent_to_QB__c
        );
    }
    
    // ========================================================
    // TEST ROUTE DESCRIPTION VARIATIONS
    // ========================================================
    @IsTest
    static void testInvoiceServiceRouteVariations() {
        
        Schema.SObjectType facilityType =
            FreightTM__Load__c.FreightTM__PickupFacility__c
            .getDescribe()
            .getReferenceTo()[0];
        
        SObject pickup = facilityType.newSObject();
        
        pickup.put(
            'FreightTM__City__c',
            'New York'
        );
        
        pickup.put(
            'FreightTM__State__c',
            'NY'
        );
        
        SObject delivery = facilityType.newSObject();
        
        delivery.put(
            'FreightTM__City__c',
            'Washington'
        );
        
        delivery.put(
            'FreightTM__State__c',
            'DC'
        );
        
        FreightTM__Load__c loadRecord =
            new FreightTM__Load__c();
        
        // ====================================================
        // SCENARIO 1: BOTH FACILITIES
        // ====================================================
        loadRecord.putSObject(
            'FreightTM__PickupFacility__r',
            pickup
        );
        
        loadRecord.putSObject(
            'FreightTM__DeliveryFacility__r',
            delivery
        );
        
        System.assertEquals(
            'New York, NY to Washington, DC',
            QuickBooksInvoiceService.buildRouteDescription(
                loadRecord
            )
        );
        
        // ====================================================
        // SCENARIO 2: PICKUP ONLY
        // ====================================================
        loadRecord.putSObject(
            'FreightTM__DeliveryFacility__r',
            null
        );
        
        System.assertEquals(
            'New York, NY',
            QuickBooksInvoiceService.buildRouteDescription(
                loadRecord
            )
        );
        
        // ====================================================
        // SCENARIO 3: DELIVERY ONLY
        // ====================================================
        loadRecord.putSObject(
            'FreightTM__PickupFacility__r',
            null
        );
        
        loadRecord.putSObject(
            'FreightTM__DeliveryFacility__r',
            delivery
        );
        
        System.assertEquals(
            'Washington, DC',
            QuickBooksInvoiceService.buildRouteDescription(
                loadRecord
            )
        );
        
        // ====================================================
        // SCENARIO 4: CITY ONLY
        // ====================================================
        delivery.put(
            'FreightTM__State__c',
            null
        );
        
        System.assertEquals(
            'Washington',
            QuickBooksInvoiceService.buildRouteDescription(
                loadRecord
            )
        );
        
        // ====================================================
        // SCENARIO 5: STATE ONLY
        // ====================================================
        delivery.put(
            'FreightTM__City__c',
            null
        );
        
        delivery.put(
            'FreightTM__State__c',
            'DC'
        );
        
        System.assertEquals(
            'DC',
            QuickBooksInvoiceService.buildRouteDescription(
                loadRecord
            )
        );
        
        // ====================================================
        // SCENARIO 6: EMPTY ADDRESS
        // ====================================================
        delivery.put(
            'FreightTM__State__c',
            null
        );
        
        System.assertEquals(
            '',
            QuickBooksInvoiceService.buildRouteDescription(
                loadRecord
            )
        );
        
        // ====================================================
        // SCENARIO 7: NO FACILITIES
        // ====================================================
        loadRecord.putSObject(
            'FreightTM__DeliveryFacility__r',
            null
        );
        
        System.assert(
            String.isBlank(
                QuickBooksInvoiceService.buildRouteDescription(
                    loadRecord
                )
            )
        );
    }
    
    
}