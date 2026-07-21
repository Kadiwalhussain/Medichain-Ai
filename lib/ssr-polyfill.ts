/**
 * Minimal indexedDB stub for Node SSR so WalletConnect/wagmi connectors
 * don't throw "indexedDB is not defined" during server render.
 * Browser uses the real indexedDB.
 */
export function ensureSsrPolyfills() {
  if (typeof window !== "undefined") return;

  const g = globalThis as typeof globalThis & {
    indexedDB?: IDBFactory;
    __medichainIdbStub?: boolean;
  };

  if (g.__medichainIdbStub || g.indexedDB) return;
  g.__medichainIdbStub = true;

  const store = new Map<string, unknown>();

  const makeRequest = <T>(result: T): IDBRequest<T> => {
    const req = {
      result,
      error: null,
      source: null,
      transaction: null,
      readyState: "done" as IDBRequestReadyState,
      onsuccess: null as ((this: IDBRequest<T>, ev: Event) => unknown) | null,
      onerror: null as ((this: IDBRequest<T>, ev: Event) => unknown) | null,
      addEventListener() {},
      removeEventListener() {},
      dispatchEvent() {
        return false;
      },
    };
    queueMicrotask(() => {
      if (typeof req.onsuccess === "function") {
        req.onsuccess.call(
          req as unknown as IDBRequest<T>,
          { target: req } as unknown as Event
        );
      }
    });
    return req as unknown as IDBRequest<T>;
  };

  const objectStore = {
    get: (key: string) => makeRequest(store.get(String(key))),
    put: (value: unknown, key?: string) => {
      const k = key != null ? String(key) : String((value as { id?: string })?.id ?? Math.random());
      store.set(k, value);
      return makeRequest(k);
    },
    delete: (key: string) => {
      store.delete(String(key));
      return makeRequest(undefined);
    },
    getAll: () => makeRequest(Array.from(store.values())),
    clear: () => {
      store.clear();
      return makeRequest(undefined);
    },
    createIndex: () => ({}),
    index: () => objectStore,
  };

  const db = {
    name: "ssr-stub",
    version: 1,
    objectStoreNames: {
      contains: () => true,
      length: 0,
      item: () => null,
      [Symbol.iterator]: function* () {},
    },
    createObjectStore: () => objectStore,
    deleteObjectStore: () => {},
    transaction: () => ({
      objectStore: () => objectStore,
      abort: () => {},
      commit: () => {},
      oncomplete: null,
      onerror: null,
      onabort: null,
    }),
    close: () => {},
    onversionchange: null,
    onclose: null,
    onerror: null,
    onabort: null,
  };

  g.indexedDB = {
    open: () => {
      const req = makeRequest(db as unknown as IDBDatabase);
      (req as unknown as { result: typeof db }).result = db;
      return req as unknown as IDBOpenDBRequest;
    },
    deleteDatabase: () => makeRequest(undefined) as unknown as IDBOpenDBRequest,
    cmp: () => 0,
    databases: async () => [],
  } as unknown as IDBFactory;
}
