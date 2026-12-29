trigger OpportunityTrigger1 on Opportunity (after insert, after update, before delete, after undelete) {
    OpportunityTriggerHandler.run();
}
