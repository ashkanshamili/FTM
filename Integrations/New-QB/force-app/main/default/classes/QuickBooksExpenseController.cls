public without sharing class QuickBooksExpenseController {

    public FreightTM__Truck__c equipmentRecord {
        get;
        private set;
    }

    private Id equipmentId;

    public Date fromDate { get; set; }
    public Date toDate { get; set; }

    public Date syncFromDate { get; private set; }
    public Date syncToDate { get; private set; }

    public Integer processed { get; private set; }
    public Integer created { get; private set; }
    public Integer updated { get; private set; }
    public Integer skipped { get; private set; }
    public Integer failed { get; private set; }

    public Integer startPosition {
        get;
        private set;
    }

    public Boolean hasMore {
        get;
        private set;
    }

    public Boolean syncPerformed {
        get;
        private set;
    }

    public List<String> syncMessages {
        get;
        private set;
    }

    // ========================================================
    // CONSTRUCTOR
    // ========================================================
    public QuickBooksExpenseController(
        ApexPages.StandardController controller
    ) {

        equipmentId = controller.getId();

        fromDate = Date.today().toStartOfMonth();
        toDate = Date.today();

        resetResults();
        loadEquipment();
    }

    // ========================================================
    // LOAD EQUIPMENT
    // ========================================================
    private void loadEquipment() {

        equipmentRecord = [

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
    }

    // ========================================================
    // CHECK WHETHER SYNCHRONIZATION IS AVAILABLE
    // ========================================================
    public Boolean getCanSynchronize() {

        return equipmentRecord != null &&
            equipmentRecord.FreightTM__Active__c &&
            equipmentRecord.QB_Expense_Sync_Enabled__c &&
            !String.isBlank(equipmentRecord.QB_Class_Id__c) &&
            equipmentRecord.QB_Class_Id__c.trim() != QuickBooksConfig.GENERAL_OVERHEAD_CLASS_ID;
    }

    // ========================================================
    // START MANUAL SYNCHRONIZATION
    // ========================================================
    public PageReference synchronizeExpenses() {

        resetResults();

        syncFromDate = fromDate;
        syncToDate = toDate;

        return processPage();
    }

    // ========================================================
    // PROCESS NEXT PAGE
    // ========================================================
    public PageReference synchronizeNextPage() {

        if (!hasMore) {
            return null;
        }

        if (
            fromDate != syncFromDate ||
            toDate != syncToDate
        ) {

            ApexPages.addMessage(
                new ApexPages.Message(
                    ApexPages.Severity.ERROR,
                    'The date range has changed. ' +
                    'Please start a new synchronization.'
                )
            );

            return null;
        }

        return processPage();
    }

    // ========================================================
    // EXECUTE SYNCHRONIZATION
    // ========================================================
    private PageReference processPage() {

        try {

            loadEquipment();

            if (!getCanSynchronize()) {

                throw new QuickBooksApi.QuickBooksException(
                    'QuickBooks Expense synchronization ' +
                    'is not configured for this Equipment.'
                );
            }

            if (
                syncFromDate == null ||
                syncToDate == null ||
                syncFromDate > syncToDate
            ) {

                throw new QuickBooksApi.QuickBooksException(
                    'Please select a valid date range.'
                );
            }

            QuickBooksExpenseService.SyncResult result =
                QuickBooksExpenseService.syncEquipmentExpenses(
                    equipmentId,
                    syncFromDate,
                    syncToDate,
                    startPosition
                );

            // Accumulate results across all requested pages.
            processed += result.processed;
            created += result.created;
            updated += result.updated;
            skipped += result.skipped;
            failed += result.failed;

            hasMore = result.hasMore;
            syncPerformed = true;

            if (result.messages != null) {

                for (String message : result.messages) {

                    // Avoid excessively large Visualforce view state.
                    if (syncMessages.size() >= 100) {
                        break;
                    }

                    syncMessages.add(
                        QuickBooksExpenseMapper.truncate(
                            message,
                            500
                        )
                    );
                }
            }

            if (hasMore) {
                startPosition +=
                    QuickBooksConfig.QUERY_PAGE_SIZE;
            }

            if (result.failed > 0 || result.skipped > 0) {

                ApexPages.addMessage(
                    new ApexPages.Message(
                        ApexPages.Severity.WARNING,
                        'Synchronization page processed with warnings. ' +
                        'Please review the synchronization summary.'
                    )
                );

            } else if (hasMore) {

                ApexPages.addMessage(
                    new ApexPages.Message(
                        ApexPages.Severity.INFO,
                        'Current page synchronized. ' +
                        'Click Synchronize Next Page to continue.'
                    )
                );

            } else if (created == 0 && updated == 0) {

                ApexPages.addMessage(
                    new ApexPages.Message(
                        ApexPages.Severity.INFO,
                        'No eligible expenses were found ' +
                        'for the selected Equipment and date range.'
                    )
                );

            } else if (failed > 0 || skipped > 0) {

                ApexPages.addMessage(
                    new ApexPages.Message(
                        ApexPages.Severity.WARNING,
                        'Synchronization finished with warnings.'
                    )
                );

            } else {

                ApexPages.addMessage(
                    new ApexPages.Message(
                        ApexPages.Severity.CONFIRM,
                        'QuickBooks Expense synchronization completed successfully.'
                    )
                );
            }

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

    // ========================================================
    // RESET SYNCHRONIZATION RESULTS
    // ========================================================
    private void resetResults() {

        processed = 0;
        created = 0;
        updated = 0;
        skipped = 0;
        failed = 0;

        startPosition = 1;

        hasMore = false;
        syncPerformed = false;

        syncMessages = new List<String>();
    }

    // ========================================================
    // RETURN TO EQUIPMENT RECORD
    // ========================================================
    public PageReference backToEquipment() {

        PageReference pageRef = new PageReference(
            '/' + equipmentId
        );

        pageRef.setRedirect(true);

        return pageRef;
    }
}