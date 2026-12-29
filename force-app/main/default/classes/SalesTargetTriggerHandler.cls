public without sharing class SalesTargetTriggerHandler {
    public static void run() {
        List<Sales_Target__c> changed = new List<Sales_Target__c>();
        for (Sales_Target__c t : (List<Sales_Target__c>) Trigger.new) {
            if (!Trigger.isUpdate) {
                changed.add(t);
                continue;
            }
            Sales_Target__c old = (Sales_Target__c) Trigger.oldMap.get(t.Id);
            if (t.Sales_User__c != old.Sales_User__c || t.Period_Start__c != old.Period_Start__c
                || t.Period_End__c != old.Period_End__c) {
                changed.add(t);
            }
        }
        if (changed.isEmpty()) return;

        if (Trigger.isBefore) {
            validate(changed);
        } else {
            if (Trigger.isUndelete) validate(changed);
            resync(changed);
        }
    }

    private static void validate(List<Sales_Target__c> records) {
        Set<String> names = new Set<String>();
        Set<Id> ids = new Set<Id>();
        for (Sales_Target__c t : records) {
            names.add(t.Sales_User__c);
            if (t.Id != null) ids.add(t.Id);
        }

        Map<String, Integer> userCount = new Map<String, Integer>();
        for (User u : [SELECT Name FROM User WHERE Name IN :names AND IsActive = true]) {
            String key = AchievementService.nameKey(u.Name);
            userCount.put(key, userCount.containsKey(key) ? userCount.get(key) + 1 : 1);
        }

        Map<String, List<Sales_Target__c>> taken = new Map<String, List<Sales_Target__c>>();
        for (Sales_Target__c t : [SELECT Sales_User__c, Period_Start__c, Period_End__c
                                  FROM Sales_Target__c
                                  WHERE Sales_User__c IN :names AND Id NOT IN :ids]) {
            String key = AchievementService.nameKey(t.Sales_User__c);
            if (!taken.containsKey(key)) taken.put(key, new List<Sales_Target__c>());
            taken.get(key).add(t);
        }

        for (Sales_Target__c t : records) {
            String key = AchievementService.nameKey(t.Sales_User__c);
            if (t.Period_Start__c == null || t.Period_End__c == null
                || t.Period_End__c < t.Period_Start__c) {
                t.addError('Enter a valid Period Start and Period End.');
            } else if (userCount.get(key) != 1) {
                t.addError('Sales User must be the full name of exactly one active user.');
            } else {
                if (!taken.containsKey(key)) taken.put(key, new List<Sales_Target__c>());
                for (Sales_Target__c other : taken.get(key)) {
                    if (t.Period_Start__c <= other.Period_End__c
                        && t.Period_End__c >= other.Period_Start__c) {
                        t.addError('This user already has a target overlapping this period.');
                        break;
                    }
                }
                taken.get(key).add(t); // also catches duplicates within the batch
            }
        }
    }

    private static void resync(List<Sales_Target__c> records) {
        Set<Id> targetIds = new Set<Id>();
        Set<String> names = new Set<String>();
        Date minDate;
        Date maxDate;
        for (Sales_Target__c t : records) {
            if (t.Period_Start__c == null || t.Period_End__c == null) continue;
            targetIds.add(t.Id);
            names.add(t.Sales_User__c);
            if (minDate == null || t.Period_Start__c < minDate) minDate = t.Period_Start__c;
            if (maxDate == null || t.Period_End__c > maxDate) maxDate = t.Period_End__c;
        }

        Set<Id> oppIds = new Map<Id, Opportunity>(
            [SELECT Id FROM Opportunity WHERE IsWon = true AND Owner.Name IN :names
             AND CloseDate >= :minDate AND CloseDate <= :maxDate]).keySet().clone();
        for (Target_Achievement__c a : [SELECT Opportunity__c FROM Target_Achievement__c
                                        WHERE Sales_Target__c IN :targetIds
                                        AND Opportunity__c != null]) {
            oppIds.add(a.Opportunity__c);
        }
        if (!oppIds.isEmpty()) AchievementService.sync(oppIds);
    }
}
