public without sharing class QuickBooksFleetService {

    // ============================================================
    // GET EQUIPMENT MAPPED TO QUICKBOOKS CLASSES
    // ============================================================
    public static Map<String, FreightTM__Truck__c>
        getEquipmentByClassId() {

        Map<String, FreightTM__Truck__c> result =
            new Map<String, FreightTM__Truck__c>();

        for (FreightTM__Truck__c equipment : [

            SELECT Id,
                   Name,
                   FreightTM__Type__c,
                   FreightTM__Active__c,
                   QB_Class_Id__c,
                   QB_Class_Name__c,
                   QB_Expense_Sync_Enabled__c

            FROM FreightTM__Truck__c

            WHERE FreightTM__Active__c = true
            AND QB_Expense_Sync_Enabled__c = true
            AND QB_Class_Id__c != null
            WITH USER_MODE

        ]) {

            String classId =
                equipment.QB_Class_Id__c.trim();

            if (result.containsKey(classId)) {

                throw new QuickBooksApi.QuickBooksException(
                    'Multiple Equipment records are mapped ' +
                    'to QuickBooks Class ' + classId
                );
            }

            result.put(
                classId,
                equipment
            );
        }

        return result;
    }

    // ============================================================
    // GET ACTIVE TRUCKS FOR FUTURE ALLOCATION
    // ============================================================
    public static List<FreightTM__Truck__c>
        getEligibleTrucks() {

        return [

            SELECT Id,
                   Name,
                   FreightTM__Type__c,
                   QB_Class_Id__c,
                   QB_Class_Name__c

            FROM FreightTM__Truck__c

            WHERE FreightTM__Active__c = true

            AND FreightTM__Type__c =
                :QuickBooksConfig.TRUCK_TYPE

            AND QB_Expense_Sync_Enabled__c = true
            AND QB_Class_Id__c != null

            WITH USER_MODE
            ORDER BY Name, Id
        ];
    }

    // ============================================================
    // GET QUICKBOOKS CLASSES
    // ============================================================
    public static List<Object> getQuickBooksClasses(
        Integer startPosition
    ) {

        return QuickBooksApi.queryPage(
            'Class',
            'Active = true',
            startPosition,
            QuickBooksConfig.QUERY_PAGE_SIZE
        );
    }
}