import { UIActions } from "./js/ui-actions.js";
import { TransactionActions } from "./js/transaction-actions.js";
import { AccountActions } from "./js/account-actions.js";

const Vue = window.Vue;

// Vue expects a plain methods object; these helpers expose each class prototype
// method while Vue binds the resulting functions to the component instance.
const exposeMethods = (ActionClass) => Object.fromEntries(
    Object.getOwnPropertyNames(ActionClass.prototype)
        .filter((name) => name !== "constructor")
        .map((name) => [name, ActionClass.prototype[name]])
);

const bankingApp = Vue.createApp({
    data() {
        return {
            isBankOpen: false,
            isATMOpen: false,
            showPinPrompt: false,
            notification: null,
            activeView: "home",
            accounts: [],
            statements: {},
            selectedAccountStatement: "checking",
            playerName: "",
            accountNumber: "",
            playerCash: 0,
            selectedMoneyAccount: null,
            selectedMoneyAmount: 0,
            moneyReason: "",
            transferType: "internal",
            internalFromAccount: null,
            internalToAccount: null,
            internalTransferAmount: 0,
            externalAccountNumber: "",
            externalFromAccount: null,
            externalTransferAmount: 0,
            transferReason: "",
            debitPin: "",
            enteredPin: "",
            pinError: "",
            pinVerifying: false,
            createAccountName: "",
            createAccountAmount: 0,
            editAccount: null,
            editAccountName: "",
            manageAccountName: null,
            manageUserName: "",
            filteredUsers: [],
            showUsersDropdown: false,
        };
    },
    computed: {
        accountStatements() {
            if (this.selectedAccountStatement && this.statements[this.selectedAccountStatement]) {
                return this.statements[this.selectedAccountStatement];
            }
            return [];
        },
    },
    watch: {
        "manageAccountName.users": function () {
            this.filterUsers();
        },
    },
    methods: {
        ...exposeMethods(UIActions),
        ...exposeMethods(TransactionActions),
        ...exposeMethods(AccountActions),

    },
    mounted() {
        document.addEventListener("keydown", this.handleKeydown);
        window.addEventListener("message", this.handleMessage);
    },
    beforeUnmount() {
        document.removeEventListener("keydown", this.handleKeydown);
    },
}).mount("#app");
