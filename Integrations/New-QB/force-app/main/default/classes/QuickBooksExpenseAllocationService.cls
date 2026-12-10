public without sharing class QuickBooksExpenseAllocationService {

    public class AllocationResult {

        public Id equipmentId;
        public Decimal amount;
        public Decimal percentage;
    }

    // ============================================================
    // EQUAL ALLOCATION
    // ============================================================
    public static List<AllocationResult> allocateEqually(
        Decimal totalAmount
    ) {

        List<AllocationResult> results = new List<AllocationResult>();

        if (totalAmount == null) {
            return results;
        }

        List<FreightTM__Truck__c> trucks = QuickBooksFleetService.getEligibleTrucks();

        if (trucks.isEmpty()) {

            throw new QuickBooksApi.QuickBooksException(
                'No eligible Equipment found for allocation.'
            );
        }

        Decimal roundedTotal =
            totalAmount.setScale(
                2,
                RoundingMode.HALF_UP
            );

        Decimal amountPerTruck =
            (roundedTotal / trucks.size()).setScale(
                2,
                RoundingMode.DOWN
            );

        Decimal allocatedAmount = 0;

        for (
            Integer i = 0;
            i < trucks.size();
            i++
        ) {

            AllocationResult allocation =
                new AllocationResult();

            allocation.equipmentId =
                trucks[i].Id;

            if (i == trucks.size() - 1) {

                allocation.amount =
                    roundedTotal - allocatedAmount;

            } else {

                allocation.amount =
                    amountPerTruck;
            }

            allocation.percentage =
                roundedTotal == 0
                ? 0
                : (
                    allocation.amount /
                    roundedTotal *
                    100
                ).setScale(6);

            allocatedAmount +=
                allocation.amount;

            results.add(allocation);
        }

        return results;
    }
}