import { BankingFormatters } from "./formatters.js";
import { axios } from "./api.js";

export class AccountActions {
    openAccount() {
                if (!this.createAccountName || this.createAccountAmount < 0) {
                    return;
                }
    
                axios
                    .post("https://od_banking/openAccount", {
                        accountName: this.createAccountName,
                        amount: this.createAccountAmount,
                    })
                    .then((response) => {
                        if (response.data.success) {
                            const checkingAccount = this.accounts.find((acc) => acc.name === "checking");
                            checkingAccount.balance -= this.createAccountAmount;
                            this.accounts.push({
                                name: this.createAccountName,
                                type: "shared",
                                balance: this.createAccountAmount,
                                users: JSON.stringify([]),
                            });
                            this.addStatement(this.accountNumber, "checking", "Initial deposit for " + this.createAccountName, this.createAccountAmount, "withdraw");
                            this.addStatement(this.accountNumber, this.createAccountName, "Initial deposit", this.createAccountAmount, "deposit");
                            this.createAccountName = "";
                            this.createAccountAmount = 0;
                            this.addNotification(response.data.message, "success");
                        } else {
                            this.createAccountName = "";
                            this.createAccountAmount = 0;
                            this.addNotification(response.data.message, "error");
                        }
                    });
            }

    renameAccount() {
                if (!this.editAccount || !this.editAccountName) {
                    return;
                }
    
                axios
                    .post("https://od_banking/renameAccount", {
                        oldName: this.editAccount.name,
                        newName: this.editAccountName,
                    })
                    .then((response) => {
                        if (response.data.success) {
                            const account = this.accounts.find((acc) => acc.name === this.editAccount.name);
                            const oldName = this.editAccount.name;
                            if (account) account.name = this.editAccountName;
                            if (this.statements[oldName]) {
                                this.statements[this.editAccountName] = this.statements[oldName];
                                delete this.statements[oldName];
                            }
                            if (this.selectedAccountStatement === oldName) {
                                this.selectedAccountStatement = this.editAccountName;
                            }
                            this.editAccount = null;
                            this.editAccountName = "";
                            this.addNotification(response.data.message, "success");
                        } else {
                            this.addNotification(response.data.message, "error");
                        }
                    });
            }

    deleteAccount() {
                if (!this.editAccount) {
                    return;
                }
    
                axios
                    .post("https://od_banking/deleteAccount", {
                        accountName: this.editAccount.name,
                    })
                    .then((response) => {
                        if (response.data.success) {
                            const deletedName = this.editAccount.name;
                            this.accounts = this.accounts.filter((acc) => acc.name !== deletedName);
                            delete this.statements[deletedName];
                            if (this.selectedAccountStatement === deletedName) {
                                this.selectedAccountStatement = 'checking';
                            }
                            this.editAccount = null;
                            this.addNotification(response.data.message, "success");
                        } else {
                            this.addNotification(response.data.message, "error");
                        }
                    });
            }

    addUserToAccount() {
                if (!this.manageAccountName || !this.manageUserName) {
                    return;
                }
                axios
                    .post("https://od_banking/addUser", {
                        accountName: this.manageAccountName.name,
                        userName: this.manageUserName,
                    })
                    .then((response) => {
                        if (response.data.success) {
                            let usersArray = BankingFormatters.parseUsers(this.manageAccountName.users);
                            usersArray.push(this.manageUserName);
                            this.manageAccountName.users = JSON.stringify(usersArray);
                            this.manageUserName = "";
                            this.addNotification(response.data.message, "success");
                        } else {
                            this.addNotification(response.data.message, "error");
                        }
                    });
            }

    removeUserFromAccount() {
                if (!this.manageAccountName || !this.manageUserName) {
                    return;
                }
    
                axios
                    .post("https://od_banking/removeUser", {
                        accountName: this.manageAccountName.name,
                        userName: this.manageUserName,
                    })
                    .then((response) => {
                        if (response.data.success) {
                            let usersArray = BankingFormatters.parseUsers(this.manageAccountName.users);
                            usersArray = usersArray.filter((user) => user !== this.manageUserName);
                            this.manageAccountName.users = JSON.stringify(usersArray);
                            this.manageUserName = "";
                            this.addNotification(response.data.message, "success");
                        } else {
                            this.addNotification(response.data.message, "error");
                        }
                    });
            }
}
