import { axios } from "./api.js";

export class TransactionActions {
    withdrawMoney() {
                if (!this.selectedMoneyAccount || this.selectedMoneyAmount <= 0) {
                    return;
                }
                axios
                    .post("https://od_banking/withdraw", {
                        accountName: this.selectedMoneyAccount.name,
                        amount: this.selectedMoneyAmount,
                        reason: this.moneyReason,
                    })
                    .then((response) => {
                        if (response.data.success) {
                            const account = this.accounts.find((acc) => acc.name === this.selectedMoneyAccount.name);
                            if (account) {
                                account.balance -= this.selectedMoneyAmount;
                                this.playerCash += this.selectedMoneyAmount;
                                this.addStatement(this.accountNumber, this.selectedMoneyAccount.name, this.moneyReason, this.selectedMoneyAmount, "withdraw");
                                this.selectedMoneyAmount = 0;
                                this.moneyReason = "";
                                this.selectedMoneyAccount = null;
                            }
                            this.addNotification(response.data.message, "success");
                        } else {
                            this.addNotification(response.data.message, "error");
                        }
                    });
            }

    depositMoney() {
                if (!this.selectedMoneyAccount || this.selectedMoneyAmount <= 0) {
                    return;
                }
                axios
                    .post("https://od_banking/deposit", {
                        accountName: this.selectedMoneyAccount.name,
                        amount: this.selectedMoneyAmount,
                        reason: this.moneyReason,
                    })
                    .then((response) => {
                        if (response.data.success) {
                            const account = this.accounts.find((acc) => acc.name === this.selectedMoneyAccount.name);
                            if (account) {
                                account.balance += this.selectedMoneyAmount;
                                this.playerCash -= this.selectedMoneyAmount;
                                this.addStatement(this.accountNumber, this.selectedMoneyAccount.name, this.moneyReason, this.selectedMoneyAmount, "deposit");
                                this.selectedMoneyAmount = 0;
                                this.moneyReason = "";
                                this.selectedMoneyAccount = null;
                            }
                            this.addNotification(response.data.message, "success");
                        } else {
                            this.addNotification(response.data.message, "error");
                        }
                    });
            }

    internalTransfer() {
                if (!this.internalFromAccount || !this.internalToAccount || this.internalTransferAmount <= 0) {
                    return;
                }
                axios
                    .post("https://od_banking/internalTransfer", {
                        fromAccountName: this.internalFromAccount.name,
                        toAccountName: this.internalToAccount.name,
                        amount: this.internalTransferAmount,
                        reason: this.transferReason,
                    })
                    .then((response) => {
                        if (response.data.success) {
                            const fromAccount = this.accounts.find((acc) => acc.name === this.internalFromAccount.name);
                            if (fromAccount) {
                                fromAccount.balance -= this.internalTransferAmount;
                            }
                            const toAccount = this.accounts.find((acc) => acc.name === this.internalToAccount.name);
                            if (toAccount) {
                                toAccount.balance += this.internalTransferAmount;
                            }
                            this.addStatement(this.accountNumber, this.internalFromAccount.name, this.transferReason, this.internalTransferAmount, "withdraw");
                            this.addStatement(this.accountNumber, this.internalToAccount.name, this.transferReason, this.internalTransferAmount, "deposit");
                            this.internalTransferAmount = 0;
                            this.transferReason = "";
                            this.internalFromAccount = null;
                            this.internalToAccount = null;
                            this.addNotification(response.data.message, "success");
                        } else {
                            this.addNotification(response.data.message, "error");
                        }
                    });
            }

    externalTransfer() {
                if (!this.externalFromAccount || !this.externalAccountNumber || this.externalTransferAmount <= 0) {
                    return;
                }
                axios
                    .post("https://od_banking/externalTransfer", {
                        fromAccountName: this.externalFromAccount.name,
                        toAccountNumber: this.externalAccountNumber,
                        amount: this.externalTransferAmount,
                        reason: this.transferReason,
                    })
                    .then((response) => {
                        if (response.data.success) {
                            const fromAccount = this.accounts.find((acc) => acc.name === this.externalFromAccount.name);
                            if (fromAccount) {
                                fromAccount.balance -= this.externalTransferAmount;
                            }
                            this.addStatement(this.accountNumber, this.externalFromAccount.name, this.transferReason, this.externalTransferAmount, "withdraw");
                            this.externalTransferAmount = 0;
                            this.transferReason = "";
                            this.externalFromAccount = null;
                            this.externalAccountNumber = "";
                            this.addNotification(response.data.message, "success");
                        } else {
                            this.addNotification(response.data.message, "error");
                        }
                    });
            }

    orderDebitCard() {
                if (!this.debitPin) {
                    return;
                }
    
                axios
                    .post("https://od_banking/orderCard", {
                        pin: this.debitPin,
                    })
                    .then((response) => {
                        if (response.data.success) {
                            this.debitPin = "";
                            this.addNotification(response.data.message, "success");
                        } else {
                            this.addNotification(response.data.message, "error");
                        }
                    });
            }
}
