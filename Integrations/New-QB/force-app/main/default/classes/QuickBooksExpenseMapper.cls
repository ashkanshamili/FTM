public without sharing class QuickBooksExpenseMapper {

    // ============================================================
    // EXPENSE TYPE MAPPING
    // ============================================================
    public static String getExpenseType(
        String qbAccountId,
        String qbAccountName,
        String equipmentType
    ) {
        
        String expenseType =
            QuickBooksConfig.DEFAULT_EXPENSE_TYPE;
        
        // ========================================================
        // SANDBOX ACCOUNT MAPPING
        // ========================================================
        if (
            QuickBooksConfig.REALM_ID ==
            '9341458855080243'
        ) {
            
            switch on qbAccountId {
                
                // Fuel
                when '56' {
                    expenseType = 'Fuel Card Use';
                }
                
                // Advertising
                when '7' {
                    expenseType = 'Advertising';
                }
                
                // Equipment Repairs / Maintenance
                when '75', '72', '61' {
                    
                    if (
                        equipmentType ==
                        QuickBooksConfig.TRUCK_TYPE
                    ) {
                        expenseType = 'Truck Repair';
                        
                    } else if (
                        equipmentType ==
                        QuickBooksConfig.TRAILER_TYPE
                    ) {
                        expenseType = 'Trailer Repair';
                    }
                }
                
                // Unmapped accounting categories
                when else {
                    expenseType =
                        QuickBooksConfig.DEFAULT_EXPENSE_TYPE;
                }
            }
        }
        
        // ========================================================
        // EXPENSE CATEGORY NAME MAPPING
        // ========================================================
        if (!String.isBlank(qbAccountName)) {
            
            String normalizedName = qbAccountName.trim().toLowerCase();
            
            // IFTA Expenses
            if (
                normalizedName == 'ifta' ||
                normalizedName.endsWith(':ifta')
            ) {
                
                expenseType = 'IFTA';
                
            }
            
            // Dispatcher Expenses
            else if (
                normalizedName == 'dispatcher expenses' ||
                normalizedName.endsWith(':dispatcher expenses')
            ) {
                
                expenseType = 'Dispatcher Expense';
                
            }
        }
        
        // ========================================================
        // VALIDATE SALESFORCE EXPENSE TYPE
        // ========================================================
        for (
            Schema.PicklistEntry entry :
            FreightTM__Expense__c.FreightTM__Type__c
            .getDescribe().getPicklistValues()
        ) {
            
            if (
                entry.isActive() &&
                entry.getValue() == expenseType
            ) {
                return expenseType;
            }
        }
        
        return QuickBooksConfig.DEFAULT_EXPENSE_TYPE;
    }

    // ============================================================
    // BACKWARD COMPATIBILITY
    // ============================================================
    public static String getExpenseType(
        String qbAccountId,
        String qbAccountName
    ) {
        return getExpenseType(
            qbAccountId,
            qbAccountName,
            null
        );
    }

    // ============================================================
    // PAYMENT METHOD
    // ============================================================
    public static String getPaymentMethod(
        String qbPaymentType
    ) {

        if (String.isBlank(qbPaymentType)) {
            return null;
        }

        String paymentMethod;

        switch on qbPaymentType {
            when 'CreditCard' {
                paymentMethod = 'Credit Card';
            }
            when 'Cash' {
                paymentMethod = 'Cash';
            }
            when 'Check' {
                paymentMethod = 'Check';
            }
            when else {
                return null;
            }
        }

        // Validate the Salesforce picklist.
        for (Schema.PicklistEntry entry : FreightTM__Expense__c.FreightTM__Payment_Method__c.getDescribe().getPicklistValues()) {

            if (
                entry.isActive() &&
                entry.getValue() == paymentMethod
            ) {

                return paymentMethod;
            }
        }

        return null;
    }

    // ============================================================
    // EXPENSE EXTERNAL KEY
    // ============================================================
    public static String buildExternalKey(
        String transactionType,
        String transactionId,
        String lineId
    ) {

        if (
            String.isBlank(transactionType) ||
            String.isBlank(transactionId) ||
            String.isBlank(lineId)
        ) {

            throw new QuickBooksApi.QuickBooksException(
                'Incomplete QuickBooks transaction identity.'
            );
        }

        return
            QuickBooksConfig.REALM_ID + ':' +
            transactionType + ':' +
            transactionId + ':' +
            lineId;
    }

    // ============================================================
    // DESCRIPTION LENGTH
    // ============================================================
    public static String truncate(
        String value,
        Integer maxLength
    ) {

        if (value == null) {
            return null;
        }

        if (value.length() <= maxLength) {
            return value;
        }

        return value.substring(0, maxLength);
    }
}