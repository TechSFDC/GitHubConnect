import { LightningElement, wire } from 'lwc';
import { refreshApex } from '@salesforce/apex';
import CURRENCY from '@salesforce/i18n/currency';
import getLeaderboard from '@salesforce/apex/SalesDashboardController.getLeaderboard';

export default class SalesLeaderboard extends LightningElement {
    currency = CURRENCY;
    rows = [];
    errorMessage;
    isLoading = true;
    wiredResult;

    @wire(getLeaderboard)
    handleRows(result) {
        this.wiredResult = result;
        const { data, error } = result;
        if (data) {
            this.rows = [...data]
                .sort((a, b) => b.percent - a.percent || b.achieved - a.achieved)
                .map((r, index) => ({
                    ...r,
                    rank: index + 1,
                    bar: Math.min(r.percent, 100),
                    cssClass: r.isMe ? 'row me' : 'row'
                }));
            this.errorMessage = undefined;
            this.isLoading = false;
        } else if (error) {
            this.rows = [];
            this.errorMessage = error.body?.message || 'Could not load targets.';
            this.isLoading = false;
        }
    }

    get mine() {
        return this.rows.find((r) => r.isMe);
    }

    get hasRows() {
        return this.rows.length > 0;
    }

    get isEmpty() {
        return !this.isLoading && !this.errorMessage && !this.hasRows;
    }

    refresh() {
        return refreshApex(this.wiredResult);
    }
}