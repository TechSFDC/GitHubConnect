public with sharing class OpportunityTriggerHandler {
    public static void run() {
        if (Trigger.isDelete) {
            // Before delete: the Opportunity__c lookup is still filled in.
            AchievementService.removeFor(Trigger.oldMap.keySet());
            return;
        }
        Set<Id> ids = new Set<Id>();
        for (Opportunity o : (List<Opportunity>) Trigger.new) {
            if (Trigger.isUpdate) {
                Opportunity old = (Opportunity) Trigger.oldMap.get(o.Id);
                Boolean changed = o.IsWon != old.IsWon || o.Amount != old.Amount
                    || o.OwnerId != old.OwnerId || o.CloseDate != old.CloseDate;
                if (changed && (o.IsWon || old.IsWon)) ids.add(o.Id);
            } else if (o.IsWon) {
                ids.add(o.Id);
            }
        }
        if (!ids.isEmpty()) AchievementService.sync(ids);
    }
}
