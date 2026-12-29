public with sharing class SalesDashboardController {
    public class Row {
        @AuraEnabled public Id id;
        @AuraEnabled public String userName;
        @AuraEnabled public Decimal target;
        @AuraEnabled public Decimal achieved;
        @AuraEnabled public Decimal percent;
        @AuraEnabled public Boolean isMe;
    }

    // Targets whose period includes today, best percentage first.
    @AuraEnabled(cacheable=true)
    public static List<Row> getLeaderboard() {
        String me = [SELECT Name FROM User WHERE Id = :UserInfo.getUserId()].Name;
        List<Row> rows = new List<Row>();
        for (Sales_Target__c t : [SELECT Id, Sales_User__c, Target_Amount__c, Achieved_Amount__c
                                  FROM Sales_Target__c
                                  WHERE Period_Start__c <= TODAY AND Period_End__c >= TODAY
                                  WITH USER_MODE
                                  ORDER BY Achieved_Amount__c DESC NULLS LAST
                                  LIMIT 200]) {
            Row r = new Row();
            r.id = t.Id;
            r.userName = t.Sales_User__c;
            r.target = t.Target_Amount__c == null ? 0 : t.Target_Amount__c;
            r.achieved = t.Achieved_Amount__c == null ? 0 : t.Achieved_Amount__c;
            r.percent = r.target > 0 ? (r.achieved * 100 / r.target).setScale(1) : 0;
            r.isMe = me.equalsIgnoreCase(t.Sales_User__c);
            rows.add(r);
        }
        return rows;
    }
}
