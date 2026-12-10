public without sharing class QuickBooksExpenseService {

    public class SyncResult {
        
        public Integer processed = 0;
        public Integer created = 0;
        public Integer updated = 0;
        public Integer skipped = 0;
        public Integer failed = 0;
        
        public Boolean hasMore = false;
        
        public List<String> messages = new List<String>();
    }

    // ============================================================
    // SYNCHRONIZE ONE QUICKBOOKS PURCHASE
    // ============================================================
    public static SyncResult syncPurchase(
        String transactionId
    ) {

        if (String.isBlank(transactionId)) {

            throw new QuickBooksApi.QuickBooksException(
                'QuickBooks Purchase ID is required.'
            );
        }

        Map<String, Object> response =
            QuickBooksApi.get(
                '/purchase/' +
                EncodingUtil.urlEncode(
                    transactionId,
                    'UTF-8'
                )
            );

        Map<String, Object> purchase =
            QuickBooksApi.getObject(
                response,
                'Purchase'
            );

        if (purchase == null) {

            throw new QuickBooksApi.QuickBooksException(
                'QuickBooks Purchase was not found.'
            );
        }

        return processPurchases(
            new List<Object>{ purchase }
        );
    }

    // ============================================================
    // SYNCHRONIZE A PAGE OF PURCHASES
    // ============================================================
    public static SyncResult syncPurchasePage(
        Date fromDate,
        Date toDate,
        Integer startPosition
    ) {

        if (
            fromDate == null ||
            toDate == null ||
            fromDate > toDate
        ) {

            throw new QuickBooksApi.QuickBooksException(
                'Invalid expense synchronization date range.'
            );
        }

        String whereClause =
            'TxnDate >= \'' +
            String.valueOf(fromDate) +
            '\' AND TxnDate <= \'' +
            String.valueOf(toDate) +
            '\'';

        List<Object> purchases =
            QuickBooksApi.queryPage(
                'Purchase',
                whereClause,
                startPosition,
                QuickBooksConfig.QUERY_PAGE_SIZE
            );

        return processPurchases(purchases);
    }

    // ============================================================
    // PROCESS PURCHASES - ALL MAPPED EQUIPMENT
    // ============================================================
    public static SyncResult processPurchases(
        List<Object> purchases
    ) {
        
        return processPurchases(
            purchases,
            QuickBooksFleetService.getEquipmentByClassId()
        );
    }
    
    // ============================================================
    // PROCESS PURCHASES - PROVIDED EQUIPMENT MAPPING
    // ============================================================
    private static SyncResult processPurchases(
        List<Object> purchases,
        Map<String, FreightTM__Truck__c> equipmentMap
    ) {
        
        SyncResult result = new SyncResult();
        
        if (
            purchases == null ||
            purchases.isEmpty()
        ) {
            return result;
        }

        Map<String, FreightTM__Expense__c> expenseMap = new Map<String, FreightTM__Expense__c>();

        for (Object purchaseObj : purchases) {

            result.processed++;

            Map<String, Object> purchase = (Map<String, Object>) purchaseObj;

            String transactionId =
                QuickBooksApi.getString(
                    purchase,
                    'Id'
                );

            String transactionDate =
                QuickBooksApi.getString(
                    purchase,
                    'TxnDate'
                );

            String paymentType =
                QuickBooksApi.getString(
                    purchase,
                    'PaymentType'
                );

            Map<String, Object> vendorRef =
                QuickBooksApi.getObject(
                    purchase,
                    'EntityRef'
                );

            String vendorName =
                QuickBooksApi.getString(
                    vendorRef,
                    'name'
                );

            Map<String, Object> currencyRef =
                QuickBooksApi.getObject(
                    purchase,
                    'CurrencyRef'
                );

            String currencyCode =
                QuickBooksApi.getString(
                    currencyRef,
                    'value'
                );

            // Initial integration supports USD only.
            if (
                String.isBlank(transactionId) ||
                String.isBlank(transactionDate) ||
                (
                    currencyCode != null &&
                    currencyCode != 'USD'
                )
            ) {

                result.skipped++;

                result.messages.add(
                    'Unsupported Purchase: ' + transactionId
                );

                continue;
            }

            // Credits require separate reconciliation.
            if (purchase.get('Credit') == true) {

                result.skipped++;

                result.messages.add(
                    'Credit Purchase requires review: ' +
                    transactionId
                );

                continue;
            }

            List<Object> lines =
                QuickBooksApi.getList(
                    purchase,
                    'Line'
                );

            if (
                lines == null ||
                lines.isEmpty()
            ) {
                continue;
            }

            for (Object lineObj : lines) {

                try {

                    Map<String, Object> line = (Map<String, Object>) lineObj;
                    
                    // Only consider lines belonging to the selected mappings.
                    String detailType = QuickBooksApi.getString(line, 'DetailType');
                    
                    Map<String, Object> detail = QuickBooksApi.getObject(line, detailType);
                    
                    Map<String, Object> classRef = QuickBooksApi.getObject(detail, 'ClassRef');
                    
                    String lineClassId = QuickBooksApi.getString(classRef, 'value');
                    
                    if (
                        String.isBlank(lineClassId) ||
                        !equipmentMap.containsKey(lineClassId)
                    ) {
                        continue;
                    }
                    
                    FreightTM__Expense__c expense =
                        buildExpense(
                            purchase,
                            line,
                            equipmentMap
                        );

                    if (expense == null) {

                        result.skipped++;

                        result.messages.add(
                            'Skipped Purchase ' +
                            transactionId +
                            ', Line ' +
                            QuickBooksApi.getString(
                                line,
                                'Id'
                            )
                        );

                        continue;
                    }

                    expenseMap.put(
                        expense.QB_External_Key__c,
                        expense
                    );

                } catch (Exception ex) {

                    result.failed++;

                    result.messages.add(
                        'Purchase ' +
                        transactionId +
                        ': ' +
                        ex.getMessage()
                    );
                }
            }
        }

        if (expenseMap.isEmpty()) {
            return result;
        }

        // ========================================================
        // DUPLICATE PREVENTION
        // ========================================================
        List<FreightTM__Expense__c> expenses = expenseMap.values();

        Database.UpsertResult[] saveResults = Database.upsert(
                expenses,
                FreightTM__Expense__c.QB_External_Key__c,
                false,
                AccessLevel.USER_MODE
            );

        for (
            Integer i = 0;
            i < saveResults.size();
            i++
        ) {

            Database.UpsertResult saveResult =
                saveResults[i];

            if (saveResult.isSuccess()) {

                if (saveResult.isCreated()) {
                    result.created++;
                } else {
                    result.updated++;
                }

                System.debug(
                    LoggingLevel.INFO,
                    'QB EXPENSE SUCCESS | Salesforce ID: ' +
                    saveResult.getId() +
                    ' | External Key: ' +
                    expenses[i].QB_External_Key__c
                );

            } else {

                result.failed++;

                for (
                    Database.Error error :
                    saveResult.getErrors()
                ) {

                    result.messages.add(
                        expenses[i].QB_External_Key__c +
                        ' | ' +
                        error.getMessage()
                    );
                }
            }
        }

        return result;
    }

    // ============================================================
    // BUILD SALESFORCE EXPENSE
    // ============================================================
    private static FreightTM__Expense__c buildExpense(
        Map<String, Object> purchase,
        Map<String, Object> line,
        Map<String, FreightTM__Truck__c> equipmentMap

    ) {

        String detailType =
            QuickBooksApi.getString(
                line,
                'DetailType'
            );

        // Initial phase: account-based expense lines.
        if (
            detailType !=
            'AccountBasedExpenseLineDetail'
        ) {
            return null;
        }

        Map<String, Object> detail =
            QuickBooksApi.getObject(
                line,
                detailType
            );

        Map<String, Object> classRef =
            QuickBooksApi.getObject(
                detail,
                'ClassRef'
            );

        Map<String, Object> accountRef =
            QuickBooksApi.getObject(
                detail,
                'AccountRef'
            );

        String classId =
            QuickBooksApi.getString(
                classRef,
                'value'
            );

        String className =
            QuickBooksApi.getString(
                classRef,
                'name'
            );

        String accountId =
            QuickBooksApi.getString(
                accountRef,
                'value'
            );

        String accountName =
            QuickBooksApi.getString(
                accountRef,
                'name'
            );

        // General overhead will be processed separately.
        if (
            classId == QuickBooksConfig.GENERAL_OVERHEAD_CLASS_ID
        ) {

            System.debug(
                LoggingLevel.WARN,
                'QB OVERHEAD EXPENSE REQUIRES ALLOCATION'
            );

            return null;
        }

        if (
            String.isBlank(classId) ||
            String.isBlank(accountId) ||
            !equipmentMap.containsKey(classId)
        ) {
            return null;
        }

        FreightTM__Truck__c equipment = equipmentMap.get(classId);

        String transactionId =
            QuickBooksApi.getString(
                purchase,
                'Id'
            );

        String lineId =
            QuickBooksApi.getString(
                line,
                'Id'
            );

        if (String.isBlank(lineId)) {
            return null;
        }

        Decimal amount =
            QuickBooksApi.getDecimal(
                line,
                'Amount'
            );

        if (
            amount == null ||
            amount <= 0
        ) {
            return null;
        }

        String externalKey =
            QuickBooksExpenseMapper.buildExternalKey(
                'Purchase',
                transactionId,
                lineId
            );

        String description =
            QuickBooksApi.getString(
                line,
                'Description'
            );

        Map<String, Object> vendorRef =
            QuickBooksApi.getObject(
                purchase,
                'EntityRef'
            );

        String vendorName =
            QuickBooksApi.getString(
                vendorRef,
                'name'
            );

        String paymentType =
            QuickBooksApi.getString(
                purchase,
                'PaymentType'
            );

        Date expenseDate =
            Date.valueOf(
                QuickBooksApi.getString(
                    purchase,
                    'TxnDate'
                )
            );

        FreightTM__Expense__c expense = new FreightTM__Expense__c();

        // ========================================================
        // STANDARD FTM FIELDS
        // ========================================================
        expense.FreightTM__Truck__c = equipment.Id;
        expense.FreightTM__Amount__c = amount;
        expense.FreightTM__Date__c = expenseDate;

        expense.FreightTM__Description__c =
            QuickBooksExpenseMapper.truncate(
                description,
                255
            );

        expense.FreightTM__Payee__c =
            QuickBooksExpenseMapper.truncate(
                vendorName,
                40
            );

        expense.FreightTM__Type__c =
            QuickBooksExpenseMapper.getExpenseType(
                accountId,
                accountName,
                equipment.FreightTM__Type__c
            );

        expense.FreightTM__Status__c = 'Paid';

        expense.FreightTM__Payment_Method__c =
            QuickBooksExpenseMapper.getPaymentMethod(
                paymentType
            );

        // Imported accounting costs must not automatically
        // become driver settlement deductions.
        expense.FreightTM__Include_in_Settlement__c = false;
        expense.FreightTM__Paid_by_Worker__c = false;

        // ========================================================
        // QUICKBOOKS FIELDS
        // ========================================================
        expense.QB_External_Key__c = externalKey;
        expense.QB_Realm_Id__c = QuickBooksConfig.REALM_ID;
        expense.QB_Transaction_Id__c = transactionId;
        expense.QB_Line_Id__c = lineId;
        expense.QB_Transaction_Type__c = 'Purchase';
        expense.QB_Class_Id__c = classId;
        expense.QB_Class_Name__c = className;
        expense.QB_Account_Id__c = accountId;
        expense.QB_Account_Name__c = accountName;
        expense.QB_Original_Amount__c = amount;
        expense.QB_Sync_Status__c = QuickBooksConfig.EXPENSE_SYNC_SUCCESS;
        expense.Expense_Source__c = QuickBooksConfig.EXPENSE_SOURCE;

        return expense;
    }
    
    // ============================================================
    // MANUAL EXPENSE SYNCHRONIZATION FOR SPECIFIC EQUIPMENT
    // ============================================================
    public static SyncResult syncEquipmentExpenses(
        Id equipmentId,
        Date fromDate,
        Date toDate,
        Integer startPosition
    ) {
        
        if (equipmentId == null) {
            throw new QuickBooksApi.QuickBooksException(
                'Equipment ID is required.'
            );
        }
        
        if (
            fromDate == null ||
            toDate == null ||
            fromDate > toDate
        ) {
            throw new QuickBooksApi.QuickBooksException(
                'Please provide a valid date range.'
            );
        }
        
        if (startPosition == null || startPosition < 1) {
            startPosition = 1;
        }
        
        // ========================================================
        // GET SELECTED EQUIPMENT
        // ========================================================
        FreightTM__Truck__c equipment = [
            SELECT Id,
            Name,
            FreightTM__Type__c,
            FreightTM__Active__c,
            QB_Class_Id__c,
            QB_Class_Name__c,
            QB_Expense_Sync_Enabled__c
            
            FROM FreightTM__Truck__c
            WHERE Id = :equipmentId
            WITH USER_MODE
            LIMIT 1
        ];
        
        if (!equipment.FreightTM__Active__c) {
            throw new QuickBooksApi.QuickBooksException(
                'The selected Equipment is not active.'
            );
        }
        
        if (!equipment.QB_Expense_Sync_Enabled__c) {
            throw new QuickBooksApi.QuickBooksException(
                'QuickBooks Expense synchronization is not enabled ' +
                'for this Equipment.'
            );
        }
        
        if (String.isBlank(equipment.QB_Class_Id__c)) {
            throw new QuickBooksApi.QuickBooksException(
                'The selected Equipment is not mapped ' +
                'to a QuickBooks Class.'
            );
        }
        
        String classId = equipment.QB_Class_Id__c.trim();
        
        if (classId == QuickBooksConfig.GENERAL_OVERHEAD_CLASS_ID) {
            throw new QuickBooksApi.QuickBooksException(
                'General Overhead cannot be imported as a direct Equipment expense.'
            );
        }
        
        // Validate existing mappings.
        Map<String, FreightTM__Truck__c> allMappings =
            QuickBooksFleetService.getEquipmentByClassId();
        
        if (
            !allMappings.containsKey(classId) ||
            allMappings.get(classId).Id != equipmentId
        ) {
            throw new QuickBooksApi.QuickBooksException(
                'Invalid Equipment to QuickBooks Class mapping.'
            );
        }
        
        // ========================================================
        // BUILD QUICKBOOKS QUERY
        // ========================================================
        String whereClause =
            'TxnDate >= \'' +
            String.valueOf(fromDate) +
            '\' AND TxnDate <= \'' +
            String.valueOf(toDate) +
            '\'';
        
        List<Object> purchases = QuickBooksApi.queryPage(
            QuickBooksConfig.PURCHASE,
            whereClause,
            startPosition,
            QuickBooksConfig.QUERY_PAGE_SIZE
        );
        
        // ========================================================
        // ONLY PROCESS THE SELECTED EQUIPMENT
        // ========================================================
        Map<String, FreightTM__Truck__c> selectedMapping =
            new Map<String, FreightTM__Truck__c>{
                classId => equipment
                    };
                        
                        SyncResult result = processPurchases(
                            purchases,
                            selectedMapping
                        );
        
        result.hasMore = purchases.size() == QuickBooksConfig.QUERY_PAGE_SIZE;
        
        return result;
    }
    
}