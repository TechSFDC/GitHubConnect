@IsTest
private class SalesDashboardControllerTest {
    @IsTest
    static void returnsCurrentTarget() {
        User me = [SELECT Name FROM User WHERE Id = :UserInfo.getUserId()];
        insert new Sales_Target__c(Name = 'Test', Sales_User__c = me.Name,
            Period_Start__c = Date.today(), Period_End__c = Date.today(), Target_Amount__c = 1000);
        insert new Opportunity(Name = 'Freight', StageName = 'Closed Won',
            CloseDate = Date.today(), Amount = 250);

        List<SalesDashboardController.Row> rows = SalesDashboardController.getLeaderboard();

        Boolean found = false;
        for (SalesDashboardController.Row r : rows) {
            if (r.isMe) {
                found = true;
                System.assertEquals(25, r.percent);
            }
        }
        System.assert(found);
    }
}
