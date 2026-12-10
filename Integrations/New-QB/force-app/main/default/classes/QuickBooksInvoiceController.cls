public with sharing class QuickBooksInvoiceController {

    public FreightTM__Load__c loadRecord { get; private set; }

    private Id loadId;

    public QuickBooksInvoiceController(
        ApexPages.StandardController controller
    ) {
        loadId = controller.getId();
        loadLoad();
    }

    // ====================================================
    // LOAD RECORD
    // ====================================================
    private void loadLoad() {

        loadRecord = [
            SELECT Id,
                   Name,
                   FreightTM__Customer__c,
                   FreightTM__Customer__r.Name,

                   // Customer Physical Address
                   FreightTM__Customer__r.BillingStreet,
                   FreightTM__Customer__r.BillingCity,
                   FreightTM__Customer__r.BillingState,
                   FreightTM__Customer__r.BillingPostalCode,
                   FreightTM__Customer__r.BillingCountry,

                   FreightTM__Customer__r.FreightTM__General_Email__c,
            FreightTM__Customer__r.Terms__c,
            // Carrier Information
            FreightTM__Carrier_Obj__c,
            FreightTM__Carrier_Obj__r.Name,

            FreightTM__Rate__c,
            FreightTM__Total_Line_Items__c,
            FreightTM__Total__c,
            FreightTM__Billed_On__c,
                   FreightTM__Pickup_Date__c,
                   FreightTM__Delivery_Date__c,
                   FreightTM__Delivery_Remarks__c,

                   // Pickup Facility
                   FreightTM__PickupFacility__c,
                   FreightTM__PickupFacility__r.Name,
                   FreightTM__PickupFacility__r.FreightTM__City__c,
                   FreightTM__PickupFacility__r.FreightTM__State__c,

                   // Delivery Facility
                   FreightTM__DeliveryFacility__c,
                   FreightTM__DeliveryFacility__r.Name,
                   FreightTM__DeliveryFacility__r.FreightTM__Street__c,
                   FreightTM__DeliveryFacility__r.FreightTM__City__c,
                   FreightTM__DeliveryFacility__r.FreightTM__State__c,
                   FreightTM__DeliveryFacility__r.FreightTM__Zip_Code__c,
                   FreightTM__DeliveryFacility__r.FreightTM__Country__c,

                   // QuickBooks Information
                   QB_Invoice_Id__c,
                   Invoice_Sent_to_QB__c,
                   QB_Sync_Status__c,
                   QB_Last_Error__c,
                   QB_Last_Sync__c,

                   // Load Line Items
                   (
                       SELECT Id,
                              Name,
                              FreightTM__Description__c,
                              FreightTM__Number_of_Units__c,
                              FreightTM__Unit_Price__c,
                              FreightTM__Amount__c, QB_Tax_Treatment__c
                       FROM FreightTM__Line_Items__r
                       ORDER BY CreatedDate
                   )

            FROM FreightTM__Load__c
            WHERE Id = :loadId
            WITH USER_MODE
            LIMIT 1
        ];
    }

    // ====================================================
    // SYNCHRONIZE INVOICE
    // ====================================================
    public PageReference syncInvoice() {

        try {

            // Recheck record and field access.
            loadLoad();

            if (
                !FreightTM__Load__c.SObjectType.getDescribe().isUpdateable() ||
                !FreightTM__Load__c.QB_Invoice_Id__c.getDescribe().isUpdateable() ||
                !FreightTM__Load__c.Invoice_Sent_to_QB__c.getDescribe().isUpdateable() ||
                !FreightTM__Load__c.QB_Sync_Status__c.getDescribe().isUpdateable() ||
                !FreightTM__Load__c.QB_Last_Error__c.getDescribe().isUpdateable() ||
                !FreightTM__Load__c.QB_Last_Sync__c.getDescribe().isUpdateable()
            ) {

                ApexPages.addMessage(
                    new ApexPages.Message(
                        ApexPages.Severity.ERROR,
                        'You do not have permission to synchronize this Load.'
                    )
                );

                return null;
            }

            QuickBooksInvoiceService.SyncResult result =
                QuickBooksInvoiceService.syncInvoice(loadId);

            ApexPages.addMessage(
                new ApexPages.Message(
                    result.success
                        ? ApexPages.Severity.CONFIRM
                        : ApexPages.Severity.ERROR,
                    result.message
                )
            );

            loadLoad();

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

    // ====================================================
    // CHECK EXISTING INVOICE
    // ====================================================
    public Boolean getInvoiceExistsInQuickBooks() {

        return loadRecord != null &&
            !String.isBlank(
                loadRecord.QB_Invoice_Id__c
            );
    }

    // ====================================================
    // BUTTON LABEL
    // ====================================================
    public String getActionLabel() {
        
        return getInvoiceExistsInQuickBooks()
            ? 'Update Invoice in QuickBooks'
            : 'Create Invoice in QuickBooks';
    }
    
    // ============================================================
    // CHECK BASE FREIGHT RATE
    // ============================================================
    
    public Boolean getHasBaseRate() {
        
        return loadRecord != null &&
            loadRecord.FreightTM__Rate__c != null &&
            loadRecord.FreightTM__Rate__c != 0;
    }
    
    // ============================================================
    // BASE FREIGHT DESCRIPTION
    // ============================================================
    
    public String getBaseFreightDescription() {
        
        String description = 'Freight Charge';
        
        if (loadRecord == null) {
            return description;
        }
        
        String routeDescription =
            QuickBooksInvoiceService.buildRouteDescription(
                loadRecord
            );
        
        if (!String.isBlank(routeDescription)) {
            
            description += ' - ' + routeDescription;
        }
        
        return description;
    }
    
    // ============================================================
    // BASE FREIGHT RATE
    // ============================================================
    
    public Decimal getBaseFreightRate() {
        
        return loadRecord.FreightTM__Rate__c != null
            ? loadRecord.FreightTM__Rate__c
            : 0;
    }
    
    // ============================================================
    // ADDITIONAL CHARGES
    // ============================================================
    
    public Decimal getAdditionalCharges() {
        
        return loadRecord.FreightTM__Total_Line_Items__c != null
            ? loadRecord.FreightTM__Total_Line_Items__c
            : 0;
    }
    
    // ============================================================
    // INVOICE DATE
    // ============================================================
    
    public Date getInvoiceDate() {
        
        return loadRecord.FreightTM__Billed_On__c != null
            ? loadRecord.FreightTM__Billed_On__c
            : Date.today();
    }
    
    // ============================================================
    // SHIP VIA - CARRIER NAME
    // ============================================================
    
    public String getShipVia() {
        
        if (
            loadRecord == null ||
            loadRecord.FreightTM__Carrier_Obj__c == null ||
            loadRecord.FreightTM__Carrier_Obj__r == null
        ) {
            return '';
        }
        
        return loadRecord.FreightTM__Carrier_Obj__r.Name;
    }


}