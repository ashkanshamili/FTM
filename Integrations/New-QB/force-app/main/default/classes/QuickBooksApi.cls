public without sharing class QuickBooksApi {

    public class QuickBooksException extends Exception {}
    
    // ============================================================
    // BUILD QUICKBOOKS API ENDPOINT
    // ============================================================
    private static String buildEndpoint(String path) {
        
        if (String.isBlank(path)) {
            
            throw new QuickBooksException(
                'QuickBooks API path is required.'
            );
        }
        
        if (String.isBlank(QuickBooksConfig.REALM_ID)) {
            
            throw new QuickBooksException(
                'QuickBooks Realm ID is not configured.'
            );
        }
        
        String normalizedPath = path.startsWith('/')
            ? path
            : '/' + path;
        
        return 'callout:' +
            QuickBooksConfig.NAMED_CREDENTIAL +
            '/v3/company/' +
            QuickBooksConfig.REALM_ID +
            normalizedPath;
    }

    // ============================================================
    // GET
    // ============================================================
    public static Map<String, Object> get(String path) {
        
        HttpRequest req = new HttpRequest();
        
        req.setEndpoint(buildEndpoint(path));
        
        req.setMethod('GET');
        req.setHeader('Accept', 'application/json');
        req.setHeader('Content-Type', 'application/json');
        req.setTimeout(QuickBooksConfig.TIMEOUT_MS);
        
        return send(req);
    }

    // ============================================================
    // POST
    // ============================================================
    public static Map<String, Object> post(
        String path,
        Map<String, Object> body
    ) {
        
        HttpRequest req = new HttpRequest();
        
        req.setEndpoint(buildEndpoint(path));
        
        req.setMethod('POST');
        
        req.setHeader(
            'Content-Type',
            'application/json'
        );
        
        req.setHeader(
            'Accept',
            'application/json'
        );
        
        req.setTimeout(
            QuickBooksConfig.TIMEOUT_MS
        );
        
        req.setBody(
            JSON.serialize(body)
        );
        
        return send(req);
    }

    // ============================================================
    // QUERY
    // ============================================================
    public static Map<String, Object> query(String queryString) {

        String encodedQuery =
            EncodingUtil.urlEncode(
                queryString,
                'UTF-8'
            )
            .replace('+', '%20');

        return get(
            '/query?query=' +
            encodedQuery
        );
    }

    // ============================================================
    // HTTP PROCESSOR
    // ============================================================
    private static Map<String, Object> send(
        HttpRequest req
    ) {

        System.debug(
            LoggingLevel.INFO,
            'QB ENDPOINT: ' + req.getEndpoint()
        );
        
        System.debug(
            LoggingLevel.INFO,
            'QB METHOD: ' + req.getMethod()
        );
        Http http = new Http();
        HttpResponse res;

        try {
            res = http.send(req);
        } catch (Exception ex) {
            throw new QuickBooksException(
                'Unable to connect to QuickBooks: ' +
                ex.getMessage()
            );
        }

        Integer statusCode = res.getStatusCode();

        String responseBody = res.getBody();

        System.debug(
            LoggingLevel.DEBUG,
            'QB Status: ' + statusCode
        );

        //System.debug(
        //    LoggingLevel.DEBUG,
        //    'QB Response: ' + responseBody
        //);

        if (
            statusCode >= 200 &&
            statusCode < 300
        ) {

            if (String.isBlank(responseBody)) {
                return new Map<String, Object>();
            }

            return (Map<String, Object>)
                JSON.deserializeUntyped(
                    responseBody
                );
        }

        throw new QuickBooksException(
            getErrorMessage(
                statusCode,
                responseBody
            )
        );
    }


    //===================================================================
    // ============================================================
    // ERROR PARSER
    // ============================================================
    //
    // Displays the actual error returned from QuickBooks.
    //===================================================================
    private static String getErrorMessage(
        Integer statusCode,
        String body
    ) {

        String message =
            'QuickBooks API Error (' +
            statusCode +
            ')';

        if (String.isBlank(body)) {
            return message;
        }

        try {
            Map<String, Object> parsed = (Map<String, Object>) JSON.deserializeUntyped(body);

            if (
                parsed.containsKey('Fault')
            ) {
                Map<String, Object> fault = (Map<String, Object>) parsed.get('Fault');

                if (
                    fault != null &&
                    fault.containsKey('Error')
                ) {

                    List<Object> errors = (List<Object>) fault.get('Error');

                    List<String> messages = new List<String>();

                    if (errors != null) {
                        for (Object errorObj : errors) {
                            Map<String, Object> error =
                                (Map<String, Object>)
                                errorObj;

                            String errorMessage =
                                error.containsKey('Message')
                                ? String.valueOf(
                                    error.get('Message')
                                )
                                : null;

                            String detail =
                                error.containsKey('Detail')
                                ? String.valueOf(
                                    error.get('Detail')
                                )
                                : null;

                            String code =
                                error.containsKey('code')
                                ? String.valueOf(
                                    error.get('code')
                                )
                                : null;

                            String oneMessage = '';

                            if (
                                !String.isBlank(errorMessage)
                            ) {
                                oneMessage += errorMessage;
                            }

                            if (
                                !String.isBlank(detail)
                            ) {

                                if (
                                    !String.isBlank(oneMessage)
                                ) {
                                    oneMessage += ' - ';
                                }

                                oneMessage += detail;
                            }

                            if (!String.isBlank(code)) {
                                oneMessage +=
                                    ' [Code: ' +
                                    code +
                                    ']';
                            }

                            if (
                                !String.isBlank(oneMessage)
                            ) {
                                messages.add(
                                    oneMessage
                                );
                            }
                        }
                    }

                    if (!messages.isEmpty()) {

                        return String.join(
                            messages,
                            ' | '
                        );
                    }
                }
            }

        } catch (Exception ignoreException) {
            System.debug(
                LoggingLevel.WARN,
                'Could not parse QB error: ' +
                ignoreException.getMessage()
            );
        }

        return message +
            ': ' +
            body;
    }

    // ============================================================
    // HELPERS
    // ============================================================
    public static Map<String, Object> getObject(
        Map<String, Object> parent,
        String key
    ) {

        if (
            parent == null ||
            !parent.containsKey(key) ||
            parent.get(key) == null
        ) {
            return null;
        }

        return (Map<String, Object>)
            parent.get(key);
    }

    public static List<Object> getList(
        Map<String, Object> parent,
        String key
    ) {
        if (
            parent == null ||
            !parent.containsKey(key) ||
            parent.get(key) == null
        ) {
            return null;
        }

        return (List<Object>)
            parent.get(key);
    }

    public static String getString(
        Map<String, Object> parent,
        String key
    ) {
        if (
            parent == null ||
            !parent.containsKey(key) ||
            parent.get(key) == null
        ) {
            return null;
        }

        return String.valueOf(
            parent.get(key)
        );
    }
    
    public static List<Object> queryRecords(
        String entityName,
        String queryString
    ) {
        
        Map<String, Object> response = query(queryString);
        
        Map<String, Object> queryResponse =
            getObject(response, 'QueryResponse');
        
        List<Object> records =
            getList(queryResponse, entityName);
        
        return records == null
            ? new List<Object>()
            : records;
    }
    
    public static List<Object> queryPage(
        String entityName,
        String whereClause,
        Integer startPosition,
        Integer pageSize
    ) {
        
        Set<String> supportedEntities = new Set<String>{
            'Purchase',
                'Bill',
                'JournalEntry',
                'VendorCredit',
                'Class',
                'Account',
                'Customer',
                'Vendor',
                'Item',
                'Department'
                };
                    
                    if (!supportedEntities.contains(entityName)) {
                        throw new QuickBooksException(
                            'Unsupported QuickBooks entity: ' + entityName
                        );
                    }
        
        if (
            startPosition == null ||
            startPosition < 1 ||
            pageSize == null ||
            pageSize < 1 ||
            pageSize > 1000
        ) {
            throw new QuickBooksException(
                'Invalid pagination parameters.'
            );
        }
        
        String queryString =
            'SELECT * FROM ' + entityName;
        
        if (!String.isBlank(whereClause)) {
            queryString += ' WHERE ' + whereClause;
        }
        
        queryString +=
            ' ORDER BY Id' +
            ' STARTPOSITION ' + startPosition +
            ' MAXRESULTS ' + pageSize;
        
        return queryRecords(
            entityName,
            queryString
        );
    }
    
    public static Decimal getDecimal(
        Map<String, Object> parent,
        String key
    ) {
        
        if (
            parent == null ||
            parent.get(key) == null
        ) {
            return null;
        }
        
        return Decimal.valueOf(
            String.valueOf(parent.get(key))
        );
    }
    
    
}