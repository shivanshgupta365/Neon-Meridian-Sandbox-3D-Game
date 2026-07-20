const ENTITLEMENT_KEY = 'mini-action-city-entitlement-v1';

function createMemoryStorage() {
  const data = new Map();
  return {
    getItem: (key) => data.get(key) ?? null,
    setItem: (key, value) => data.set(key, String(value)),
    removeItem: (key) => data.delete(key)
  };
}

function getSafeStorage() {
  try {
    const testKey = `${ENTITLEMENT_KEY}-test`;
    window.localStorage.setItem(testKey, '1');
    window.localStorage.removeItem(testKey);
    return window.localStorage;
  } catch {
    return createMemoryStorage();
  }
}

function isLocalRuntime() {
  return ['localhost', '127.0.0.1', '::1'].includes(window.location.hostname);
}

export class EntitlementSystem {
  constructor(storage = getSafeStorage()) {
    this.storage = storage;
    this.state = this.#load();
  }

  #load() {
    if (isLocalRuntime()) {
      return { tier: 'story', expiresAt: null, source: 'local-dev' };
    }
    try {
      const saved = JSON.parse(this.storage.getItem(ENTITLEMENT_KEY));
      if (saved?.tier) return saved;
    } catch {
      // Ignore corrupt local entitlement and recreate below.
    }

    return {
      tier: 'free',
      expiresAt: null,
      source: 'free-demo'
    };
  }

  save() {
    this.storage.setItem(ENTITLEMENT_KEY, JSON.stringify(this.state));
  }

  setTier(tier, source = 'local-debug') {
    this.state = { tier, expiresAt: null, source };
    this.save();
  }

  canAccessStory() {
    return this.state.tier === 'story' || this.state.tier === 'online';
  }

  canAccessOnline() {
    return this.state.tier === 'online';
  }

  getSummary() {
    if (this.state.tier === 'online') return 'Online tier';
    if (this.state.tier === 'story') return this.state.source === 'local-dev' ? 'Story tier (local)' : 'Story tier';
    return 'Free roam demo';
  }
}
