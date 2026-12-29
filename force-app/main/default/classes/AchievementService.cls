public without sharing class AchievementService {

    public static String nameKey(String userName) {
        return userName == null ? '' : userName.trim().toLowerCase();
    }

    public static void removeFor(Set<Id> oppIds) {
        delete [SELECT Id FROM Target_Achievement__c WHERE Opportunity__c IN :oppIds];
    }

    // Makes achievements match the current opportunities. Safe to re-run.
    public static void sync(Set<Id> oppIds) {
        List<Opportunity> won = [SELECT Id, Name, Amount, CloseDate, Owner.Name
                                 FROM Opportunity WHERE Id IN :oppIds AND IsWon = true];

        Set<String> userNames = new Set<String>();
        Date minDate;
        Date maxDate;
        for (Opportunity o : won) {
            userNames.add(o.Owner.Name);
            if (minDate == null || o.CloseDate < minDate) minDate = o.CloseDate;
            if (maxDate == null || o.CloseDate > maxDate) maxDate = o.CloseDate;
        }

        Map<String, List<Sales_Target__c>> targets = new Map<String, List<Sales_Target__c>>();
        for (Sales_Target__c t : [SELECT Id, Sales_User__c, Period_Start__c, Period_End__c
                                  FROM Sales_Target__c
                                  WHERE Sales_User__c IN :userNames
                                  AND Period_Start__c <= :maxDate AND Period_End__c >= :minDate]) {
            String key = nameKey(t.Sales_User__c);
            if (!targets.containsKey(key)) targets.put(key, new List<Sales_Target__c>());
            targets.get(key).add(t);
        }

        Map<Id, Target_Achievement__c> existing = new Map<Id, Target_Achievement__c>();
        List<Target_Achievement__c> removals = new List<Target_Achievement__c>();
        for (Target_Achievement__c a : [SELECT Id, Opportunity__c, Sales_Target__c
                                        FROM Target_Achievement__c WHERE Opportunity__c IN :oppIds]) {
            if (existing.containsKey(a.Opportunity__c)) removals.add(a);
            else existing.put(a.Opportunity__c, a);
        }

        List<Target_Achievement__c> inserts = new List<Target_Achievement__c>();
        List<Target_Achievement__c> updates = new List<Target_Achievement__c>();
        for (Opportunity o : won) {
            Id targetId;
            List<Sales_Target__c> candidates = targets.get(nameKey(o.Owner.Name));
            if (candidates != null) {
                for (Sales_Target__c t : candidates) {
                    if (o.CloseDate >= t.Period_Start__c && o.CloseDate <= t.Period_End__c) {
                        targetId = t.Id;
                        break;
                    }
                }
            }
            if (targetId == null) continue; // master-detail needs a parent

            Target_Achievement__c a = new Target_Achievement__c(
                Name = o.Name.abbreviate(80),
                Amount__c = o.Amount == null ? 0 : o.Amount,
                Closed_Date__c = o.CloseDate
            );
            Target_Achievement__c old = existing.get(o.Id);
            if (old != null && old.Sales_Target__c == targetId) {
                a.Id = old.Id;
                updates.add(a);
                existing.remove(o.Id);
            } else {
                // New, or moved to another target (no reparenting setting needed).
                a.Opportunity__c = o.Id;
                a.Sales_Target__c = targetId;
                inserts.add(a);
            }
        }

        removals.addAll(existing.values()); // reopened, moved or no matching target
        delete removals;
        update updates;
        insert inserts;
    }
}
