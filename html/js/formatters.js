/** Pure presentation helpers; no FiveM or Vue dependencies. */
export class BankingFormatters {
    static formatCurrency(amount) {
        return new Intl.NumberFormat().format(Number(amount) || 0);
    }

    static formatDate(timestamp) {
        const date = timestamp instanceof Date ? timestamp : new Date(timestamp);
        if (Number.isNaN(date.getTime())) return '—';
        return new Intl.DateTimeFormat(undefined, {
            month: '2-digit', day: '2-digit', year: 'numeric'
        }).format(date);
    }

    static parseUsers(rawUsers) {
        if (Array.isArray(rawUsers)) return rawUsers;
        if (typeof rawUsers !== 'string') return [];
        try {
            const parsed = JSON.parse(rawUsers);
            return Array.isArray(parsed) ? parsed : [];
        } catch (_) {
            return [];
        }
    }
}
