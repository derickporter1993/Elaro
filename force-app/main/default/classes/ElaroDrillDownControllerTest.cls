/**
 * Test class for ElaroDrillDownController
 * Comprehensive test coverage for drill-down viewer
 * @author Derick Porter
 * @date 2026-01-03
 */
@IsTest(testFor=ElaroDrillDownController.class)
private class ElaroDrillDownControllerTest {

    @testSetup
    static void setupTestData() {
        List<Account> accounts = new List<Account>();
        for (Integer i = 0; i < 30; i++) {
            accounts.add(new Account(Name = 'Test Account ' + i));
        }
        insert accounts;
    }

    @isTest
    static void testGetRecords() {
        String contextJson = JSON.serialize(new Map<String, Object>{
            'objectApiName' => 'Account',
            'displayFields' => new List<String>{'Name', 'CreatedDate'},
            'filters' => new List<Object>(),
            'pageSize' => 10,
            'offset' => 0
        });

        Test.startTest();
        ElaroDrillDownController.DrillDownResult result =
            ElaroDrillDownController.getRecords(contextJson);
        Test.stopTest();

        Assert.areNotEqual(null, result, 'Result should not be null');
        Assert.areNotEqual(0, result.totalCount, 'Should return records');
        Assert.areNotEqual(null, result.columns, 'Columns should be set');
    }

    @isTest
    static void testGetRecordsWithFilters() {
        String contextJson = JSON.serialize(new Map<String, Object>{
            'objectApiName' => 'Account',
            'displayFields' => new List<String>{'Name'},
            'filters' => new List<Object>{
                new Map<String, Object>{
                    'field' => 'Name',
                    'operator' => 'LIKE',
                    'value' => 'Test'
                }
            },
            'pageSize' => 10,
            'offset' => 0
        });

        Test.startTest();
        ElaroDrillDownController.DrillDownResult result =
            ElaroDrillDownController.getRecords(contextJson);
        Test.stopTest();

        Assert.areNotEqual(null, result, 'Result should not be null');
    }

    @isTest
    static void testGetRecordsPagination() {
        String contextJson = JSON.serialize(new Map<String, Object>{
            'objectApiName' => 'Account',
            'displayFields' => new List<String>{'Name'},
            'filters' => new List<Object>(),
            'pageSize' => 5,
            'offset' => 5
        });

        Test.startTest();
        ElaroDrillDownController.DrillDownResult result =
            ElaroDrillDownController.getRecords(contextJson);
        Test.stopTest();

        Assert.areNotEqual(null, result, 'Result should not be null');
        Assert.areEqual(5, result.currentOffset, 'Offset should match');
        Assert.areEqual(5, result.pageSize, 'Page size should match');
    }

    @isTest
    static void testGetRecordsHasMore() {
        String contextJson = JSON.serialize(new Map<String, Object>{
            'objectApiName' => 'Account',
            'displayFields' => new List<String>{'Name'},
            'filters' => new List<Object>(),
            'pageSize' => 10,
            'offset' => 0
        });

        Test.startTest();
        ElaroDrillDownController.DrillDownResult result =
            ElaroDrillDownController.getRecords(contextJson);
        Test.stopTest();

        Assert.areNotEqual(null, result, 'Result should not be null');
        if (result.totalCount > 10) {
            Assert.areEqual(true, result.hasMore, 'Should indicate more records available');
        }
    }

    @isTest
    static void testGetRecordsEmptyContext() {
        Boolean exceptionThrown = false;
        Test.startTest();
        try {
            ElaroDrillDownController.getRecords('');
        } catch (Exception e) {
            exceptionThrown = true;
        }
        Test.stopTest();
        Assert.isTrue(exceptionThrown, 'Should have thrown exception for empty context');
    }

    @isTest
    static void testGetRecordsNullContext() {
        Boolean exceptionThrown = false;
        Test.startTest();
        try {
            ElaroDrillDownController.getRecords(null);
        } catch (Exception e) {
            exceptionThrown = true;
        }
        Test.stopTest();
        Assert.isTrue(exceptionThrown, 'Should have thrown exception for null context');
    }

    @isTest
    static void testGetRecordsInvalidJson() {
        Boolean exceptionThrown = false;
        Test.startTest();
        try {
            ElaroDrillDownController.getRecords('invalid json');
        } catch (Exception e) {
            exceptionThrown = true;
        }
        Test.stopTest();
        Assert.isTrue(exceptionThrown, 'Should have thrown exception for invalid JSON');
    }

    @isTest
    static void testGetRecordsInvalidObject() {
        String contextJson = JSON.serialize(new Map<String, Object>{
            'objectApiName' => 'Invalid__c',
            'displayFields' => new List<String>{'Name'},
            'filters' => new List<Object>(),
            'pageSize' => 10,
            'offset' => 0
        });

        Boolean exceptionThrown = false;
        Test.startTest();
        try {
            ElaroDrillDownController.getRecords(contextJson);
        } catch (Exception e) {
            exceptionThrown = true;
        }
        Test.stopTest();
        Assert.isTrue(exceptionThrown, 'Should have thrown exception for invalid object');
    }

    @isTest
    static void testGetRecordsNullPageSize() {
        String contextJson = JSON.serialize(new Map<String, Object>{
            'objectApiName' => 'Account',
            'displayFields' => new List<String>{'Name'},
            'filters' => new List<Object>(),
            'pageSize' => null,
            'offset' => 0
        });

        Test.startTest();
        ElaroDrillDownController.DrillDownResult result =
            ElaroDrillDownController.getRecords(contextJson);
        Test.stopTest();

        Assert.areNotEqual(null, result, 'Result should not be null');
    }

    @isTest
    static void testGetRecordsNullOffset() {
        String contextJson = JSON.serialize(new Map<String, Object>{
            'objectApiName' => 'Account',
            'displayFields' => new List<String>{'Name'},
            'filters' => new List<Object>(),
            'pageSize' => 10,
            'offset' => null
        });

        Test.startTest();
        ElaroDrillDownController.DrillDownResult result =
            ElaroDrillDownController.getRecords(contextJson);
        Test.stopTest();

        Assert.areNotEqual(null, result, 'Result should not be null');
        Assert.areEqual(0, result.currentOffset, 'Offset should default to 0');
    }

    @isTest
    static void testGetRecordsWithOrderBy() {
        String contextJson = JSON.serialize(new Map<String, Object>{
            'objectApiName' => 'Account',
            'displayFields' => new List<String>{'Name'},
            'filters' => new List<Object>(),
            'pageSize' => 10,
            'offset' => 0,
            'orderBy' => 'Name',
            'orderDirection' => 'DESC'
        });

        Test.startTest();
        ElaroDrillDownController.DrillDownResult result =
            ElaroDrillDownController.getRecords(contextJson);
        Test.stopTest();

        Assert.areNotEqual(null, result, 'Result should not be null');
    }

    @isTest
    static void testGetRecordsNullFilter() {
        String contextJson = JSON.serialize(new Map<String, Object>{
            'objectApiName' => 'Account',
            'displayFields' => new List<String>{'Name'},
            'filters' => new List<Object>{
                new Map<String, Object>{
                    'field' => 'ParentId',
                    'operator' => '=',
                    'value' => 'null'
                }
            },
            'pageSize' => 10,
            'offset' => 0
        });

        Test.startTest();
        ElaroDrillDownController.DrillDownResult result =
            ElaroDrillDownController.getRecords(contextJson);
        Test.stopTest();

        Assert.areNotEqual(null, result, 'Result should not be null');
    }

    @isTest
    static void testExportToCSV() {
        String contextJson = JSON.serialize(new Map<String, Object>{
            'objectApiName' => 'Account',
            'displayFields' => new List<String>{'Name'},
            'filters' => new List<Object>(),
            'pageSize' => 10,
            'offset' => 0
        });

        Test.startTest();
        String csv = ElaroDrillDownController.exportToCSV(contextJson);
        Test.stopTest();

        Assert.areNotEqual(null, csv, 'CSV should not be null');
        Assert.isTrue(csv.contains('Name'), 'CSV should contain headers');
    }

    @isTest
    static void testExportToCSVEmptyContext() {
        Boolean exceptionThrown = false;
        Test.startTest();
        try {
            ElaroDrillDownController.exportToCSV('');
        } catch (Exception e) {
            exceptionThrown = true;
        }
        Test.stopTest();
        Assert.isTrue(exceptionThrown, 'Should have thrown exception for empty context');
    }

    @isTest
    static void testExportToCSVNullContext() {
        Boolean exceptionThrown = false;
        Test.startTest();
        try {
            ElaroDrillDownController.exportToCSV(null);
        } catch (Exception e) {
            exceptionThrown = true;
        }
        Test.stopTest();
        Assert.isTrue(exceptionThrown, 'Should have thrown exception for null context');
    }

    @isTest
    static void testExportToCSVInvalidJson() {
        Boolean exceptionThrown = false;
        Test.startTest();
        try {
            ElaroDrillDownController.exportToCSV('invalid json');
        } catch (Exception e) {
            exceptionThrown = true;
        }
        Test.stopTest();
        Assert.isTrue(exceptionThrown, 'Should have thrown exception for invalid JSON');
    }

    @isTest
    static void testExportToCSVWithFilters() {
        String contextJson = JSON.serialize(new Map<String, Object>{
            'objectApiName' => 'Account',
            'displayFields' => new List<String>{'Name'},
            'filters' => new List<Object>{
                new Map<String, Object>{
                    'field' => 'Name',
                    'operator' => 'LIKE',
                    'value' => 'Test'
                }
            },
            'pageSize' => 10,
            'offset' => 0
        });

        Test.startTest();
        String csv = ElaroDrillDownController.exportToCSV(contextJson);
        Test.stopTest();

        Assert.areNotEqual(null, csv, 'CSV should not be null');
    }

    @isTest
    static void testExportToCSVRelationshipField() {
        Account acc = new Account(Name = 'Parent Account');
        insert acc;
        Contact con = new Contact(FirstName = 'Test', LastName = 'Contact', AccountId = acc.Id);
        insert con;

        String contextJson = JSON.serialize(new Map<String, Object>{
            'objectApiName' => 'Contact',
            'displayFields' => new List<String>{'FirstName', 'LastName', 'Account.Name'},
            'filters' => new List<Object>(),
            'pageSize' => 10,
            'offset' => 0
        });

        Test.startTest();
        String csv = ElaroDrillDownController.exportToCSV(contextJson);
        Test.stopTest();

        Assert.areNotEqual(null, csv, 'CSV should not be null');
    }

    @isTest
    static void testDrillDownResultClassStructure() {
        ElaroDrillDownController.DrillDownResult result =
            new ElaroDrillDownController.DrillDownResult();

        result.records = new List<SObject>();
        result.columns = new List<ElaroDrillDownController.ColumnDef>();
        result.totalCount = 10;
        result.pageSize = 5;
        result.currentOffset = 0;
        result.hasMore = true;
        result.objectLabel = 'Account';

        Assert.areNotEqual(null, result.records, 'Records should be set');
        Assert.areNotEqual(null, result.columns, 'Columns should be set');
        Assert.areEqual(10, result.totalCount, 'Total count should be set');
        Assert.areEqual(5, result.pageSize, 'Page size should be set');
    }

    @isTest
    static void testColumnDefClassStructure() {
        ElaroDrillDownController.ColumnDef col =
            new ElaroDrillDownController.ColumnDef();

        col.fieldName = 'Name';
        col.label = 'Account Name';
        col.type = 'text';
        col.sortable = true;

        Assert.areEqual('Name', col.fieldName, 'Field name should be set');
        Assert.areEqual('Account Name', col.label, 'Label should be set');
        Assert.areEqual('text', col.type, 'Type should be set');
        Assert.areEqual(true, col.sortable, 'Sortable should be set');
    }

    @isTest
    static void testFilterContextClassStructure() {
        ElaroDrillDownController.FilterContext ctx =
            new ElaroDrillDownController.FilterContext();

        ctx.objectApiName = 'Account';
        ctx.displayFields = new List<String>{'Name'};
        ctx.filters = new List<ElaroDrillDownController.Filter>();
        ctx.orderBy = 'Name';
        ctx.orderDirection = 'ASC';
        ctx.pageSize = 10;
        ctx.offset = 0;

        Assert.areEqual('Account', ctx.objectApiName, 'Object API name should be set');
    }

    @isTest
    static void testFilterClassStructure() {
        ElaroDrillDownController.Filter f =
            new ElaroDrillDownController.Filter();

        f.field = 'Name';
        f.operator = '=';
        f.value = 'Test';

        Assert.areEqual('Name', f.field, 'Field should be set');
        Assert.areEqual('=', f.operator, 'Operator should be set');
        Assert.areEqual('Test', f.value, 'Value should be set');
    }

    private static String buildFilterContext(String field, String op, String value) {
        return JSON.serialize(new Map<String, Object>{
            'objectApiName' => 'Account',
            'displayFields' => new List<String>{'Name'},
            'filters' => new List<Object>{
                new Map<String, Object>{
                    'field' => field,
                    'operator' => op,
                    'value' => value
                }
            },
            'pageSize' => 50,
            'offset' => 0
        });
    }

    @isTest
    static void testDateLiteralInjectionNotExecuted() {
        // If the payload were inlined, "OR Name != null" would match all 30 accounts.
        Integer rows = -1;
        Test.startTest();
        try {
            ElaroDrillDownController.DrillDownResult result = ElaroDrillDownController.getRecords(
                buildFilterContext('Name', '=', 'LAST_N_DAYS:1 OR Name != null'));
            rows = result.totalCount;
        } catch (Exception e) {
            rows = 0; // rejection is also acceptable
        }
        Test.stopTest();
        Assert.areEqual(0, rows, 'Injected value must be treated as plain text, not SOQL');
    }

    @isTest
    static void testDateLiteralInjectionNotExecutedInExport() {
        String csv;
        Test.startTest();
        try {
            csv = ElaroDrillDownController.exportToCSV(
                buildFilterContext('Name', '=', 'TODAY OR Name != null'));
        } catch (Exception e) {
            csv = null; // rejection is also acceptable
        }
        Test.stopTest();
        Assert.isFalse(csv != null && csv.contains('Test Account 1'),
            'Injected value must not widen the export');
    }

    @isTest
    static void testValidDateLiteralsStillWork() {
        Test.startTest();
        ElaroDrillDownController.DrillDownResult r1 = ElaroDrillDownController.getRecords(
            buildFilterContext('CreatedDate', '=', 'TODAY'));
        ElaroDrillDownController.DrillDownResult r2 = ElaroDrillDownController.getRecords(
            buildFilterContext('CreatedDate', '>=', 'LAST_N_DAYS:30'));
        Test.stopTest();
        Assert.areEqual(30, r1.totalCount, 'TODAY literal should match accounts created today');
        Assert.areEqual(30, r2.totalCount, 'LAST_N_DAYS:30 literal should match recent accounts');
    }
}
