import { LightningElement } from 'lwc';

export default class HelloWorld extends LightningElement {
    greeting = 'World';
    phone = '';
    email = '';

    changeHandler(event) {
        // data-field on each input says which property to update
        const field = event.target.dataset.field;
        this[field] = event.target.value;
    }
}