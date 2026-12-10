public without sharing class QuickBooksTermService {

    private static final Map<String, Integer> TERM_DAYS =
        new Map<String, Integer>{
            'Net 5' => 5,
            'Net 10' => 10,
            'Net 15' => 15,
            'Net 20' => 20,
            'Net 25' => 25,
            'Net 30' => 30,
            'Due to Receipt' => 0
        };

    public class TermResult {

        public String termId;
        public String termName;
        public Integer dueDays;
    }

    // ====================================================
    // GET SALESFORCE TERM DAYS
    // ====================================================
    public static Integer getDueDays(String salesforceTerm) {

        if (String.isBlank(salesforceTerm)) {
            return QuickBooksConfig.DEFAULT_DUE_DAYS;
        }

        if (!TERM_DAYS.containsKey(salesforceTerm)) {

            throw new QuickBooksApi.QuickBooksException(
                'Unsupported Salesforce payment term: ' +
                salesforceTerm
            );
        }

        return TERM_DAYS.get(salesforceTerm);
    }

    // ====================================================
    // RESOLVE QUICKBOOKS TERM
    // ====================================================
    public static TermResult resolveTerm(
        String salesforceTerm
    ) {

        String termName = String.isBlank(salesforceTerm)
            ? 'Net ' + QuickBooksConfig.DEFAULT_DUE_DAYS
            : salesforceTerm;

        Integer dueDays = getDueDays(salesforceTerm);

        if (termName == 'Due to Receipt') {
            termName = 'Due on receipt';
        }

        String query =
            'SELECT * FROM Term ' +
            'WHERE Name = \'' +
            String.escapeSingleQuotes(termName) +
            '\' MAXRESULTS 10';

        Map<String, Object> response =
            QuickBooksApi.query(query);

        Map<String, Object> queryResponse =
            QuickBooksApi.getObject(
                response,
                'QueryResponse'
            );

        List<Object> terms =
            QuickBooksApi.getList(
                queryResponse,
                'Term'
            );

        if (terms != null) {

            for (Object termObj : terms) {

                Map<String, Object> term =
                    (Map<String, Object>) termObj;

                if (term.get('Active') == false) {
                    continue;
                }

                String termId =
                    QuickBooksApi.getString(term, 'Id');

                Decimal configuredDays =
                    QuickBooksApi.getDecimal(
                        term,
                        'DueDays'
                    );

                if (
                    !String.isBlank(termId) &&
                    configuredDays != null &&
                    configuredDays == dueDays
                ) {

                    TermResult result = new TermResult();

                    result.termId = termId;
                    result.termName = termName;
                    result.dueDays = dueDays;

                    return result;
                }
            }
        }

        throw new QuickBooksApi.QuickBooksException(
            'QuickBooks payment term "' +
            termName +
            '" was not found with the expected due days. ' +
            'Please configure it in QuickBooks.'
        );
    }
}