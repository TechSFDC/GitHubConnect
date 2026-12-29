trigger SalesTargetTrigger1 on Sales_Target__c (before insert, before update, after insert, after update, after undelete) {
    SalesTargetTriggerHandler.run();
}