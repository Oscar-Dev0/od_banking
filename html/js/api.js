/**
 * NUI transport adapter. Keeps resource URLs and fetch details outside the UI.
 */
export class NuiApiClient {
    constructor(resourceNameResolver = null) {
        this.resourceNameResolver = resourceNameResolver || (() => {
            try {
                return typeof GetParentResourceName === 'function'
                    ? GetParentResourceName()
                    : 'od_banking';
            } catch (_) {
                return 'od_banking';
            }
        });
    }

    async post(endpoint, payload = {}) {
        try {
            const resourceName = this.resourceNameResolver();
            const response = await fetch(`https://${resourceName}/${endpoint}`, {
                method: 'POST',
                headers: { 'Content-Type': 'application/json; charset=UTF-8' },
                body: JSON.stringify(payload),
            });
            return await response.json();
        } catch (error) {
            console.error(`[od_banking] NUI request failed (${endpoint})`, error);
            return { success: false, message: 'The banking service could not be reached.' };
        }
    }
}

export const bankingApi = new NuiApiClient();
export const postNui = (endpoint, payload = {}) => bankingApi.post(endpoint, payload);

// Small compatibility facade for view actions carried over from the original UI.
export const axios = {
    post(url, payload) {
        const endpoint = String(url).split('/').pop();
        return bankingApi.post(endpoint, payload).then((data) => ({ data }));
    },
};
