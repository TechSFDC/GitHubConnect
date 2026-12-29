@IsTest
private class AchievementServiceTest {
    private static Sales_Target__c newTarget() {
        User me = [SELECT Name FROM User WHERE Id = :UserInfo.getUserId()];
        return new Sales_Target__c(Name = 'Logistics Target', Sales_User__c = me.Name,
            Period_Start__c = Date.today().toStartOfMonth(),
            Period_End__c = Date.today().toStartOfMonth().addMonths(1).addDays(-1),
            Target_Amount__c = 500000);
    }

    private static Decimal achieved() {
        return [SELECT Achieved_Amount__c FROM Sales_Target__c LIMIT 1].Achieved_Amount__c;
    }

    private static Opportunity newWon(String name, Decimal amount) {
        return new Opportunity(Name = name, StageName = 'Closed Won',
            CloseDate = Date.today(), Amount = amount);
    }

    @IsTest
    static void bulkWinChangeReopenDelete() {
        insert newTarget();
        List<Opportunity> opps = new List<Opportunity>();
        for (Integer i = 0; i < 200; i++) opps.add(newWon('Freight ' + i, 100));

        Test.startTest();
        insert opps;
        System.assertEquals(20000, achieved());

        for (Opportunity o : opps) o.Amount = 150;
        update opps;
        System.assertEquals(30000, achieved());

        for (Opportunity o : opps) o.StageName = 'Prospecting';
        update opps;
        System.assertEquals(0, [SELECT COUNT() FROM Target_Achievement__c]);

        for (Opportunity o : opps) o.StageName = 'Closed Won';
        update opps;
        delete opps;
        Test.stopTest();
        System.assertEquals(0, [SELECT COUNT() FROM Target_Achievement__c]);
    }

    @IsTest
    static void lateTargetPicksUpWonDeal() {
        insert newWon('Warehousing', 900);
        insert newTarget();
        System.assertEquals(900, achieved());
    }

    @IsTest
    static void duplicateTargetIsBlocked() {
        insert newTarget();
        System.assert(!Database.insert(newTarget(), false).isSuccess());
    }
}
