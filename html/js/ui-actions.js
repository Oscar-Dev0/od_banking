import { postNui } from "./api.js";
import { BankingFormatters } from "./formatters.js";

export class UIActions {
    openBank(bankData) {
                const playerData = bankData.playerData;
                this.playerName = playerData.charinfo.firstname;
                this.accountNumber = playerData.citizenid;
                this.playerCash = playerData.money.cash;
                this.accounts = [];
                bankData.accounts.forEach((account) => {
                    this.accounts.push({
                        name: account.account_name,
                        type: account.account_type,
                        balance: account.account_balance,
                        users: account.users,
                        id: account.id,
                    });
                });
                this.statements = {};
                Object.keys(bankData.statements).forEach((accountKey) => {
                    this.statements[accountKey] = bankData.statements[accountKey].map((statement) => ({
                        id: statement.id,
                        date: statement.date,
                        reason: statement.reason,
                        amount: statement.amount,
                        type: statement.statement_type,
                        user: statement.citizenid,
                    }));
                });
                this.isBankOpen = true;
            }

    openATM(bankData) {
                const playerData = bankData.playerData;
                this.playerName = playerData.charinfo.firstname;
                this.accountNumber = playerData.citizenid;
                this.playerCash = playerData.money.cash;
                this.accounts = [];
                bankData.accounts.forEach((account) => {
                    this.accounts.push({
                        name: account.account_name,
                        type: account.account_type,
                        balance: account.account_balance,
                        users: account.users,
                        id: account.id,
                    });
                });
                this.isATMOpen = true;
            }

    async pinPrompt(enteredPin) {
        if (this.pinVerifying) return;
        if (!/^\d{4}$/.test(String(enteredPin))) {
            this.pinError = 'Enter a valid 4-digit PIN.';
            return;
        }

        this.pinVerifying = true;
        try {
            const response = await postNui('verifyCardPin', { pin: enteredPin });
            if (!this.showPinPrompt) return;
            if (!response || response.success !== true) {
                this.pinError = (response && response.message) || 'Invalid PIN.';
                this.enteredPin = '';
                return;
            }

            this.showPinPrompt = false;
            this.pinError = '';
            this.enteredPin = '';
            this.openATM(response);
        } finally {
            this.pinVerifying = false;
        }
    }

    addStatement(accountNumber, accountName, reason, amount, type) {
                let newStatement = {
                    date: Date.now(),
                    user: accountNumber,
                    reason: reason,
                    amount: amount,
                    type: type,
                };
    
                if (!this.statements[accountName]) {
                    this.statements[accountName] = [];
                }
    
                this.statements[accountName].push(newStatement);
            }

    addNotification(message, type) {
                this.notification = {
                    message: message,
                    type: type,
                };
    
                setTimeout(() => {
                    this.notification = null;
                }, 3000);
            }

    appendNumber(number) {
        if (this.enteredPin.length < 4) this.enteredPin += number.toString();
    }

    selectAccount(account) {
                this.selectedAccountStatement = account.name;
            }

    setTransferType(type) {
                this.transferType = type;
            }

    setActiveView(view) {
                this.activeView = view;
            }

    formatCurrency(amount) {
                return BankingFormatters.formatCurrency(amount);
            }

    filterUsers() {
                if (!this.manageAccountName || typeof this.manageAccountName.users !== "string") {
                    this.filteredUsers = [];
                    return;
                }
                const usersArray = BankingFormatters.parseUsers(this.manageAccountName.users);
                if (this.manageUserName === "") {
                    this.filteredUsers = usersArray;
                } else {
                    this.filteredUsers = usersArray.filter((user) => user.toLowerCase().includes(this.manageUserName.toLowerCase()));
                }
            }

    selectUser(user) {
                this.manageUserName = user;
                this.showUsersDropdown = false;
            }

    hideDropdown() {
                setTimeout(() => {
                    this.showUsersDropdown = false;
                }, 100);
            }

    formatDate(timestamp) {
                return BankingFormatters.formatDate(timestamp);
            }

    balanceClass(statementType) {
                return statementType === "deposit" ? "positive-balance" : "negative-balance";
            }

    handleMessage(event) {
                const action = event.data.action;
                if (action === "openBank") {
                    this.openBank(event.data);
                } else if (action === "openATM") {
                    this.pinError = "";
                    this.enteredPin = "";
                    this.showPinPrompt = true;
                }
            }

    handleKeydown(event) {
                if (event.key === "Escape") {
                    this.closeApplication();
                }
            }

    closeApplication() {
                if (this.isBankOpen) {
                    this.isBankOpen = false;
                } else if (this.isATMOpen) {
                    this.isATMOpen = false;
                } else if (this.showPinPrompt) {
                    this.showPinPrompt = false;
                    this.enteredPin = "";
                    this.pinError = "";
                }
                postNui("closeApp", {});
            }
}
