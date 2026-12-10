public without sharing class QuickBooksInvoiceService {

    public class SyncResult {
        public Boolean success;
        public String message;
        public String qbInvoiceId;

        public SyncResult(
            Boolean success,
            String message,
            String qbInvoiceId
        ) {
            this.success = success;
            this.message = message;
            this.qbInvoiceId = qbInvoiceId;
        }
    }

    // ============================================================
    // PUBLIC ENTRY
    // ============================================================
    public static SyncResult syncInvoice(Id loadId) {
        FreightTM__Load__c loadRecord = getLoad(loadId);

        try {

            //-------------- Customer is required.
            if (
                loadRecord.FreightTM__Customer__c == null
            ) {
                return saveFailure(
                    loadRecord.Id,
                    'A Customer must be assigned to the Load before the invoice can be sent to QuickBooks.'
                );
            }

            //-------------- Customer must already exist in QB.
            if (String.isBlank(loadRecord.FreightTM__Customer__r.QB_Customer_Id__c)) {

                return saveFailure(
                    loadRecord.Id,
                    'The Customer has not been synchronized to QuickBooks. Please synchronize the Account first.'
                );
            }

            // ============================================================
            // CHECK BILLABLE LOAD CHARGES
            // ============================================================
            
            Boolean hasBaseRate =
                loadRecord.FreightTM__Rate__c != null &&
                loadRecord.FreightTM__Rate__c != 0;
            
            Boolean hasLineItems =
                loadRecord.FreightTM__Line_Items__r != null &&
                !loadRecord.FreightTM__Line_Items__r.isEmpty();
            
            if (!hasBaseRate && !hasLineItems) {
                
                return saveFailure(
                    loadRecord.Id,
                    'The Load does not contain a Freight Rate or any Line Items.'
                );
            }

            //---------------- Make sure generic QB item is configured.
            if (
                String.isBlank(QuickBooksConfig.DEFAULT_QB_ITEM_ID) || 
                QuickBooksConfig.DEFAULT_QB_ITEM_ID.startsWith('REPLACE')) {

                return saveFailure(
                    loadRecord.Id,
                    'QuickBooks DEFAULT_QB_ITEM_ID has not been configured.'
                );
            }

            String qbInvoiceId = loadRecord.QB_Invoice_Id__c;

            // ====================================================
            // EXISTING STORED INVOICE ID
            // ====================================================
            if (!String.isBlank(qbInvoiceId)) {
                return updateInvoice(
                    loadRecord,
                    qbInvoiceId
                );
            }

            // ====================================================
            // NO STORED ID
            //
            // Search by Salesforce Load Name / QBO DocNumber.
            // ====================================================
            Map<String, Object> existing = findInvoiceByDocNumber(loadRecord.Name);
            if (existing != null) {
                qbInvoiceId =
                    QuickBooksApi.getString(
                        existing,
                        'Id'
                    );

                if (!String.isBlank(qbInvoiceId)) {
                    
                    return updateInvoice(
                        loadRecord,
                        qbInvoiceId
                    );
                }
            }

            // ====================================================
            // CREATE
            // ====================================================
            return createInvoice(
                loadRecord
            );

        } catch (Exception ex) {
            return saveFailure(
                loadRecord.Id,
                ex.getMessage()
            );
        }
    }

    // ============================================================
    // CREATE
    // ============================================================
    private static SyncResult createInvoice(FreightTM__Load__c loadRecord) {
        Map<String, Object> payload = buildInvoicePayload(loadRecord);
        Map<String, Object> response =
            QuickBooksApi.post(
                '/invoice',
                payload
            );

        Map<String, Object> invoice =
            QuickBooksApi.getObject(
                response,
                'Invoice'
            );

        if (invoice == null) {
            throw new QuickBooksApi.QuickBooksException(
                'QuickBooks returned a successful response but no Invoice object.'
            );
        }

        String qbInvoiceId = QuickBooksApi.getString(
                invoice,
                'Id'
            );

        if (String.isBlank(qbInvoiceId)) {
            throw new QuickBooksApi.QuickBooksException(
                'QuickBooks did not return an Invoice ID.'
            );
        }

        update new FreightTM__Load__c(
            Id = loadRecord.Id,
            QB_Invoice_Id__c = qbInvoiceId,
            Invoice_Sent_to_QB__c = true,
            QB_Sync_Status__c = 'Success',
            QB_Last_Error__c = null,
            QB_Last_Sync__c = System.now()
        );

        return new SyncResult(
            true,
            'Invoice has been created in QuickBooks.',
            qbInvoiceId
        );
    }

    // ============================================================
    // UPDATE
    // ============================================================
    private static SyncResult updateInvoice(FreightTM__Load__c loadRecord, String qbInvoiceId) {

        //-------------------------------
        // Retrieve current QB invoice.
        //
        // We need the latest SyncToken.
        //-------------------------------
        Map<String, Object> response = QuickBooksApi.get(
                '/invoice/' +
                EncodingUtil.urlEncode(
                    qbInvoiceId,
                    'UTF-8'
                )
            );

        Map<String, Object> existing = QuickBooksApi.getObject(
                response,
                'Invoice'
            );

        if (existing == null) {
            throw new QuickBooksApi.QuickBooksException(
                'QuickBooks Invoice ID ' +
                qbInvoiceId +
                ' could not be found.'
            );
        }

        String syncToken = QuickBooksApi.getString(
                existing,
                'SyncToken'
            );


        if (String.isBlank(syncToken)) {
            throw new QuickBooksApi.QuickBooksException(
                'QuickBooks did not return a SyncToken for Invoice ' +
                qbInvoiceId +
                '.'
            );
        }

        Map<String, Object> payload = buildInvoicePayload(loadRecord);

        //-------------------------------------------------
        // Full transaction update.
        //
        // The Salesforce lines become the authoritative
        // invoice lines.
        // ------------------------------------------------
        payload.put(
            'Id',
            qbInvoiceId
        );

        payload.put(
            'SyncToken',
            syncToken
        );

        Map<String, Object> updateResponse = QuickBooksApi.post(
                '/invoice',
                payload
            );

        Map<String, Object> updatedInvoice = QuickBooksApi.getObject(
                updateResponse,
                'Invoice'
            );

        if (updatedInvoice == null) {
            throw new QuickBooksApi.QuickBooksException(
                'QuickBooks did not return the updated Invoice.'
            );
        }

        update new FreightTM__Load__c(
            Id = loadRecord.Id,
            QB_Invoice_Id__c = qbInvoiceId,
            Invoice_Sent_to_QB__c = true,
            QB_Sync_Status__c = 'Success',
            QB_Last_Error__c = null,
            QB_Last_Sync__c = System.now()
        );

        return new SyncResult(
            true,
            'Invoice has been updated in QuickBooks.',
            qbInvoiceId
        );
    }

    // ============================================================
    // QUERY BY DOC NUMBER
    // ============================================================
    private static Map<String, Object> findInvoiceByDocNumber(String docNumber) {
        String safeDocNumber = String.escapeSingleQuotes(docNumber);

        String query =
            'select * from Invoice ' +
            'where DocNumber = \'' +
            safeDocNumber +
            '\' maxresults 1';

        Map<String, Object> response = QuickBooksApi.query(query);

        Map<String, Object> queryResponse = QuickBooksApi.getObject(
                response,
                'QueryResponse'
            );

        if (queryResponse == null) {
            return null;
        }

        List<Object> invoices = QuickBooksApi.getList(
                queryResponse,
                'Invoice'
            );

        if (
            invoices == null ||
            invoices.isEmpty()
        ) {
            return null;
        }

        return (Map<String, Object>)
            invoices[0];
    }

    // ============================================================
    // BUILD INVOICE
    // ============================================================
    private static Map<String, Object> buildInvoicePayload(FreightTM__Load__c loadRecord) {

        Map<String, Object> invoice = new Map<String, Object>();

        //---------------- Salesforce Load Name becomes QB Invoice Number.
        invoice.put(
            'DocNumber',
            loadRecord.Name
        );

        //-------------------------------
        // Invoice date.
        //
        // Prefer Billed On.
        // Otherwise today.
        //-------------------------------
        Date invoiceDate =
            loadRecord.FreightTM__Billed_On__c != null
            ? loadRecord.FreightTM__Billed_On__c
            : Date.today();

        invoice.put(
            'TxnDate',
            String.valueOf(invoiceDate)
        );

        // ========================================================
        // CUSTOMER PAYMENT TERMS
        // ========================================================
        QuickBooksTermService.TermResult paymentTerm =
            QuickBooksTermService.resolveTerm(
                loadRecord.FreightTM__Customer__r.Terms__c
            );
        
        invoice.put(
            'SalesTermRef',
            new Map<String, Object>{
                'value' => paymentTerm.termId
                    }
        );
        
        invoice.put(
            'DueDate',
            String.valueOf(
                invoiceDate.addDays(
                    paymentTerm.dueDays
                )
            )
        );

        //-------------- Customer
        invoice.put(
            'CustomerRef',
            new Map<String, Object>{
                'value' =>
                    loadRecord
                        .FreightTM__Customer__r
                        .QB_Customer_Id__c
            }
        );

        // ========================================================
        // CUSTOMER EMAIL
        // ========================================================
        if (!String.isBlank(
            loadRecord.FreightTM__Customer__r.FreightTM__General_Email__c
        )) {
            
            invoice.put(
                'BillEmail',
                new Map<String, Object>{
                    'Address' =>
                        loadRecord.FreightTM__Customer__r.FreightTM__General_Email__c
                        }
            );
        }
        
        
        // ========================================================
        // BILLING ADDRESS - ACCOUNT PHYSICAL ADDRESS
        // ========================================================
        
        Map<String, Object> billAddr = new Map<String, Object>();
        
        putIfNotBlank(
            billAddr,
            'Line1',
            loadRecord.FreightTM__Customer__r.BillingStreet
        );
        
        putIfNotBlank(
            billAddr,
            'City',
            loadRecord.FreightTM__Customer__r.BillingCity
        );
        
        putIfNotBlank(
            billAddr,
            'CountrySubDivisionCode',
            loadRecord.FreightTM__Customer__r.BillingState
        );
        
        putIfNotBlank(
            billAddr,
            'PostalCode',
            loadRecord.FreightTM__Customer__r.BillingPostalCode
        );
        
        putIfNotBlank(
            billAddr,
            'Country',
            loadRecord.FreightTM__Customer__r.BillingCountry
        );
        
        if (!billAddr.isEmpty()) {
            
            invoice.put('BillAddr', billAddr);
        }

        //-------------- Shipping Address
        if (loadRecord.FreightTM__DeliveryFacility__r != null) {

            Map<String, Object> shipAddr = new Map<String, Object>();

            putIfNotBlank(
                shipAddr,
                'Line1',
                loadRecord.FreightTM__DeliveryFacility__r.FreightTM__Street__c
            );

            putIfNotBlank(
                shipAddr,
                'City',
                loadRecord.FreightTM__DeliveryFacility__r.FreightTM__City__c
            );

            putIfNotBlank(
                shipAddr,
                'CountrySubDivisionCode',
                loadRecord.FreightTM__DeliveryFacility__r.FreightTM__State__c
            );

            putIfNotBlank(
                shipAddr,
                'PostalCode',
                loadRecord.FreightTM__DeliveryFacility__r.FreightTM__Zip_Code__c
            );

            putIfNotBlank(
                shipAddr,
                'Country',
                loadRecord.FreightTM__DeliveryFacility__r.FreightTM__Country__c
            );

            if (!shipAddr.isEmpty()) {
                invoice.put(
                    'ShipAddr',
                    shipAddr
                );
            }
        }
        
        // ========================================================
        // SHIPPING INFORMATION
        // ========================================================
        
        // Use Salesforce Load Number as the shipment reference.
        if (!String.isBlank(loadRecord.Name)) {
            invoice.put(
                'TrackingNum',
                loadRecord.Name
            );
        }
        
        // ========================================================
        // QUICKBOOKS EQUIPMENT CLASS
        // ========================================================
        String qbClassId;
        String qbClassName;
        
        if (loadRecord.FreightTM__Truck__r != null) {
            
            qbClassId =
                loadRecord.FreightTM__Truck__r.QB_Class_Id__c;
            
            qbClassName =
                loadRecord.FreightTM__Truck__r.QB_Class_Name__c;
        }
        
        // Shipping Date - Salesforce Pickup Date.
        if (loadRecord.FreightTM__Pickup_Date__c != null) {
            invoice.put(
                'ShipDate',
                String.valueOf(
                    loadRecord.FreightTM__Pickup_Date__c
                )
            );
        }
        
        // ========================================================
        // SHIP VIA - ASSIGNED CARRIER
        // ========================================================
        if (
            loadRecord.FreightTM__Carrier_Obj__r != null &&
            !String.isBlank(
                loadRecord.FreightTM__Carrier_Obj__r.Name
            )
        ) {
            String carrierName =
                loadRecord.FreightTM__Carrier_Obj__r.Name.trim();
            
            invoice.put(
                'ShipMethodRef',
                new Map<String, Object>{
                    'value' => carrierName,
                        'name'  => carrierName
                        }
            );
            
            System.debug(
                LoggingLevel.INFO,
                'QB SHIP VIA | Load: ' +
                loadRecord.Name +
                ' | Carrier: ' + carrierName +
                ' | ShipMethodRef: ' +
                JSON.serialize(invoice.get('ShipMethodRef'))
            );
        }


        // ========================================================
        // QUICKBOOKS INVOICE LINES
        // ========================================================
        
        List<Object> qbLines = new List<Object>();
        
        Decimal invoiceSubtotal = 0;
        
        // ========================================================
        // PART 1: BASE FREIGHT CHARGE
        // ========================================================
        
        Decimal baseRate =
            loadRecord.FreightTM__Rate__c != null
            ? loadRecord.FreightTM__Rate__c.setScale(2)
            : 0;
        
        if (baseRate != 0) {
            
            String freightDescription = 'Freight Charge';
            
            String freightRoute =
                buildRouteDescription(loadRecord);
            
            if (!String.isBlank(freightRoute)) {
                
                freightDescription += ' - ' + freightRoute;
            }
            
            // ----------------------------------------------------
            // SALES ITEM DETAIL
            // ----------------------------------------------------
            
            Map<String, Object> freightItemDetail =
                new Map<String, Object>{
                    
                    'ItemRef' => new Map<String, Object>{
                        'value' =>
                            QuickBooksConfig.DEFAULT_QB_ITEM_ID
                            },
                                
                                'Qty' => 1,
                                
                                'UnitPrice' => baseRate
                                };
                                    
                                    // ----------------------------------------------------
                                    // QUICKBOOKS EQUIPMENT CLASS
                                    // ----------------------------------------------------
                                    
                                    if (!String.isBlank(qbClassId)) {
                                        
                                        freightItemDetail.put(
                                            'ClassRef',
                                            new Map<String, Object>{
                                                'value' => qbClassId
                                                    }
                                        );
                                    }
            
            // ----------------------------------------------------
            // BASE FREIGHT TAX TREATMENT
            //
            // Use QuickBooks default tax configuration.
            // Do not force TAX or NON until the freight tax
            // treatment has been confirmed.
            // ----------------------------------------------------
            
            // ----------------------------------------------------
            // BUILD BASE FREIGHT INVOICE LINE
            // ----------------------------------------------------
            
            Map<String, Object> freightLine = new Map<String, Object>{
                    
                    'Description' => freightDescription,
                        'Amount' => baseRate,
                        'DetailType' => 'SalesItemLineDetail',
                        'SalesItemLineDetail' => freightItemDetail
                        };
                            
                            qbLines.add(freightLine);
            
            invoiceSubtotal += baseRate;
            
            System.debug(
                LoggingLevel.INFO,
                'QB BASE FREIGHT CHARGE | Load: ' +
                loadRecord.Name +
                ' | Amount: ' + baseRate
            );
        }
        
        // ========================================================
        // PART 2: ADDITIONAL LOAD LINE ITEMS
        // ========================================================
        
        for (
            FreightTM__Line_Item__c sfLine :
            loadRecord.FreightTM__Line_Items__r
        ) {
            
            Decimal quantity = sfLine.FreightTM__Number_of_Units__c;
            
            if (quantity == null || quantity == 0) {
                quantity = 1;
            }
            
            Decimal unitPrice = sfLine.FreightTM__Unit_Price__c;
            
            Decimal amount = sfLine.FreightTM__Amount__c;
            
            if (unitPrice == null && amount != null) {
                unitPrice = amount / quantity;
            }
            
            if (amount == null && unitPrice != null) {
                amount = unitPrice * quantity;
            }
            
            if (amount == null) {
                amount = 0;
            }
            
            if (unitPrice == null) {
                unitPrice = 0;
            }
            
            amount = amount.setScale(2);
            
            invoiceSubtotal += amount;
            
            // ====================================================
            // DESCRIPTION
            // ====================================================
            String description = sfLine.FreightTM__Description__c;
            
            if (String.isBlank(description)) {
                description = sfLine.Name;
            }
            
            String routeDescription =  buildRouteDescription(loadRecord);
            
            if (!String.isBlank(routeDescription)) {
                
                description += ' - ' + routeDescription;
            }
            
            // ====================================================
            // QUICKBOOKS SALES ITEM DETAIL
            // ====================================================
            Map<String, Object> salesItemDetail =
                new Map<String, Object>{
                    
                    'ItemRef' => new Map<String, Object>{
                        'value' =>
                            QuickBooksConfig.DEFAULT_QB_ITEM_ID
                            },
                                
                                'Qty' => quantity,
                                
                                'UnitPrice' => unitPrice
                                };
                                    
                                    // ====================================================
                                    // QUICKBOOKS CLASS
                                    // ====================================================
                                    if (!String.isBlank(qbClassId)) {
                                        
                                        salesItemDetail.put(
                                            'ClassRef',
                                            new Map<String, Object>{
                                                'value' => qbClassId
                                                    }
                                        );
                                    }
            
            // ====================================================
            // QUICKBOOKS TAX TREATMENT
            // ====================================================
            String taxTreatment = sfLine.QB_Tax_Treatment__c;
            
            if (taxTreatment == 'Taxable') {
                
                salesItemDetail.put(
                    'TaxCodeRef',
                    new Map<String, Object>{
                        'value' => 'TAX'
                            }
                );
                
            } else if (taxTreatment == 'Non-Taxable') {
                
                salesItemDetail.put(
                    'TaxCodeRef',
                    new Map<String, Object>{
                        'value' => 'NON'
                            }
                );
            }
            
            // If the value is blank or 'Use QuickBooks Default',
            // do not explicitly send TaxCodeRef.
            // QuickBooks will apply its configured tax behavior.
            
            // ====================================================
            // BUILD QUICKBOOKS LINE
            // ====================================================
            Map<String, Object> qbLine =
                new Map<String, Object>{
                    
                    'Description' => description,
                        
                        'Amount' => amount,
                        
                        'DetailType' => 'SalesItemLineDetail',
                        
                        'SalesItemLineDetail' => salesItemDetail
                        };
                            
                                        qbLines.add(qbLine);
        }
        
        // ========================================================
        // VALIDATE INVOICE SUBTOTAL
        // ========================================================
        
        invoiceSubtotal = invoiceSubtotal.setScale(2);
        
        Decimal expectedTotal =
            loadRecord.FreightTM__Total__c != null
            ? loadRecord.FreightTM__Total__c.setScale(2)
            : null;
        
        System.debug(
            LoggingLevel.INFO,
            'QB INVOICE VALIDATION' +
            ' | Load: ' + loadRecord.Name +
            ' | Base Rate: ' + baseRate +
            ' | Total Line Items: ' +
            loadRecord.FreightTM__Total_Line_Items__c +
            ' | Salesforce Total: ' + expectedTotal +
            ' | QB Invoice Subtotal: ' + invoiceSubtotal
        );
        
        if (expectedTotal == null) {
            
            throw new QuickBooksApi.QuickBooksException(
                'The Salesforce Load Total is missing.'
            );
        }
        
        if (invoiceSubtotal != expectedTotal) {
            
            throw new QuickBooksApi.QuickBooksException(
                'Invoice amount mismatch. ' +
                'Salesforce Load Total: ' + expectedTotal +
                '. Base Freight Rate: ' + baseRate +
                '. Additional Charges: ' +
                (invoiceSubtotal - baseRate) +
                '. QuickBooks Invoice Subtotal: ' +
                invoiceSubtotal +
                '. Please review the Load charges.'
            );
        }
        
        // ========================================================
        // ADD INVOICE LINES
        // ========================================================
        
        invoice.put(
            'Line',
            qbLines
        );
        
        return invoice;
    }
        
        

    // ============================================================
    // LOAD QUERY
    // ============================================================
    private static FreightTM__Load__c getLoad(Id loadId) {
        return [ SELECT Id, Name, FreightTM__Customer__c,

                FreightTM__Customer__r.Name,
                FreightTM__Customer__r.QB_Customer_Id__c,
                FreightTM__Customer__r.Accounting_Email__c,
                FreightTM__Customer__r.FreightTM__General_Email__c,
                
                // Customer Physical Address
                FreightTM__Customer__r.BillingStreet,
                FreightTM__Customer__r.BillingCity,
                FreightTM__Customer__r.BillingState,
                FreightTM__Customer__r.BillingPostalCode,
                FreightTM__Customer__r.BillingCountry,
                
                // Carrier Information
                FreightTM__Carrier_Obj__c,
                FreightTM__Carrier_Obj__r.Name,
                
                // Equipment / QuickBooks Class Information
                FreightTM__Truck__c,
                FreightTM__Truck__r.Name,
                FreightTM__Truck__r.QB_Class_Id__c,
                FreightTM__Truck__r.QB_Class_Name__c,
                
                // Pickup Facility
                FreightTM__PickupFacility__c,
                FreightTM__PickupFacility__r.Name,
                FreightTM__PickupFacility__r.FreightTM__City__c,
                FreightTM__PickupFacility__r.FreightTM__State__c,

                FreightTM__Rate__c,
                FreightTM__Total_Line_Items__c,
                FreightTM__Total__c,
                FreightTM__Billed_On__c,

                FreightTM__Pickup_Date__c,
                FreightTM__Delivery_Date__c,
                FreightTM__DeliveryFacility__c,

                FreightTM__DeliveryFacility__r.Name,
                FreightTM__DeliveryFacility__r.FreightTM__Street__c,
                FreightTM__DeliveryFacility__r.FreightTM__City__c,
                FreightTM__DeliveryFacility__r.FreightTM__State__c,
                FreightTM__DeliveryFacility__r.FreightTM__Zip_Code__c,
                FreightTM__DeliveryFacility__r.FreightTM__Country__c,
                
                FreightTM__Customer__r.Terms__c,

                QB_Invoice_Id__c,
                Invoice_Sent_to_QB__c,
                QB_Sync_Status__c,
                QB_Last_Error__c,
                QB_Last_Sync__c,

                (SELECT Id, Name, FreightTM__Description__c, FreightTM__Number_of_Units__c, FreightTM__Unit_Price__c, FreightTM__Amount__c,
                 QB_Tax_Treatment__c
                    FROM FreightTM__Line_Items__r
                    ORDER BY CreatedDate)

                FROM FreightTM__Load__c
                WHERE Id = :loadId
                WITH USER_MODE
                LIMIT 1
        ];
    }

    // ============================================================
    // HELPERS
    // ============================================================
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
    private static SyncResult saveFailure(Id loadId, String errorMessage) {
        try {
            update new FreightTM__Load__c(
                Id = loadId,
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
    
    // ============================================================
    // BUILD ROUTE DESCRIPTION
    // ============================================================
    public static String buildRouteDescription(
        FreightTM__Load__c loadRecord
    ) {
        
        String pickupLocation;
        String deliveryLocation;
        
        if (loadRecord.FreightTM__PickupFacility__r != null) {
            
            pickupLocation = formatLocation(
                
                loadRecord.FreightTM__PickupFacility__r.FreightTM__City__c,
                
                loadRecord.FreightTM__PickupFacility__r.FreightTM__State__c
            );
        }
        
        if (loadRecord.FreightTM__DeliveryFacility__r != null) {
            
            deliveryLocation = formatLocation(
                
                loadRecord.FreightTM__DeliveryFacility__r.FreightTM__City__c,
                
                loadRecord.FreightTM__DeliveryFacility__r.FreightTM__State__c
            );
        }
        
        if (
            !String.isBlank(pickupLocation) &&
            !String.isBlank(deliveryLocation)
        ) {
            
            return pickupLocation +
                ' to ' +
                deliveryLocation;
        }
        
        if (!String.isBlank(pickupLocation)) {
            return pickupLocation;
        }
        
        return deliveryLocation;
    }
    
    // ============================================================
    // FORMAT LOCATION
    // ============================================================
    private static String formatLocation(
        String city,
        String state
    ) {
        
        List<String> values = new List<String>();
        
        if (!String.isBlank(city)) {
            values.add(city);
        }
        
        if (!String.isBlank(state)) {
            values.add(state);
        }
        
        return String.join(values, ', ');
    }
}