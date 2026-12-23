import { FieldPath } from 'firebase-admin/firestore';

type Doc = Record<string, unknown>;
type Filter = { field: string; op: string; value: unknown };
type Order = { field: string; dir: 'asc' | 'desc' };

export class FakeDocSnapshot {
  constructor(
    readonly id: string,
    private readonly value: Doc | undefined,
    readonly ref: FakeDocRef,
  ) {}

  get exists(): boolean {
    return this.value !== undefined;
  }

  data(): Doc | undefined {
    return this.value ? { ...this.value } : undefined;
  }
}

export class FakeDocRef {
  constructor(
    private readonly store: Map<string, Doc>,
    readonly id: string,
  ) {}

  async get(): Promise<FakeDocSnapshot> {
    return new FakeDocSnapshot(this.id, this.store.get(this.id), this);
  }

  async set(value: Doc, options?: { merge?: boolean }): Promise<void> {
    this.store.set(
      this.id,
      options?.merge ? { ...(this.store.get(this.id) ?? {}), ...value } : { ...value },
    );
  }

  async update(value: Doc): Promise<void> {
    if (!this.store.has(this.id)) throw new Error('NOT_FOUND');
    this.store.set(this.id, { ...this.store.get(this.id), ...value });
  }

  async delete(): Promise<void> {
    this.store.delete(this.id);
  }
}

function compare(a: unknown, b: unknown): number {
  if (a === b) return 0;
  if (a === undefined || a === null) return -1;
  if (b === undefined || b === null) return 1;
  return (a as string | number) < (b as string | number) ? -1 : 1;
}

export class FakeQuery {
  constructor(
    protected readonly store: Map<string, Doc>,
    private readonly filters: Filter[] = [],
    private readonly orders: Order[] = [],
    private readonly cursor: unknown[] | null = null,
    private readonly max: number | null = null,
  ) {}

  private clone(patch: {
    filters?: Filter[];
    orders?: Order[];
    cursor?: unknown[] | null;
    max?: number | null;
  }): FakeQuery {
    return new FakeQuery(
      this.store,
      patch.filters ?? this.filters,
      patch.orders ?? this.orders,
      patch.cursor === undefined ? this.cursor : patch.cursor,
      patch.max === undefined ? this.max : patch.max,
    );
  }

  where(field: string, op: string, value: unknown): FakeQuery {
    return this.clone({ filters: [...this.filters, { field, op, value }] });
  }

  orderBy(field: string | FieldPath, dir: 'asc' | 'desc' = 'asc'): FakeQuery {
    const name = typeof field === 'string' ? field : '__name__';
    return this.clone({ orders: [...this.orders, { field: name, dir }] });
  }

  startAfter(...values: unknown[]): FakeQuery {
    return this.clone({ cursor: values });
  }

  limit(count: number): FakeQuery {
    return this.clone({ max: count });
  }

  select(..._fields: string[]): FakeQuery {
    return this.clone({});
  }

  count() {
    return {
      get: async () => {
        const total = this.rows().length;
        return { data: () => ({ count: total }) };
      },
    };
  }

  private matches(doc: Doc): boolean {
    return this.filters.every(({ field, op, value }) => {
      const actual = doc[field];
      switch (op) {
        case '==':
          return actual === value;
        case '>=':
          return compare(actual, value) >= 0;
        case '<=':
          return compare(actual, value) <= 0;
        case 'in':
          return Array.isArray(value) && value.includes(actual);
        default:
          throw new Error(`Unsupported operator ${op}`);
      }
    });
  }

  private rows(): Array<{ id: string; data: Doc }> {
    let rows = [...this.store.entries()]
      .map(([id, data]) => ({ id, data }))
      .filter((row) => this.matches(row.data));

    const valueOf = (row: { id: string; data: Doc }, field: string) =>
      field === '__name__' ? row.id : row.data[field];

    if (this.orders.length > 0) {
      rows.sort((a, b) => {
        for (const order of this.orders) {
          const result = compare(valueOf(a, order.field), valueOf(b, order.field));
          if (result !== 0) return order.dir === 'asc' ? result : -result;
        }
        return 0;
      });
    }

    if (this.cursor) {
      const cursor = this.cursor;
      rows = rows.filter((row) => {
        for (let i = 0; i < this.orders.length; i++) {
          const order = this.orders[i];
          const result = compare(valueOf(row, order.field), cursor[i]);
          if (result !== 0) return order.dir === 'asc' ? result > 0 : result < 0;
        }
        return false;
      });
    }

    return this.max === null ? rows : rows.slice(0, this.max);
  }

  async get(): Promise<{
    docs: FakeDocSnapshot[];
    size: number;
    empty: boolean;
  }> {
    const docs = this.rows().map(
      (row) =>
        new FakeDocSnapshot(row.id, row.data, new FakeDocRef(this.store, row.id)),
    );
    return { docs, size: docs.length, empty: docs.length === 0 };
  }

  aggregate(spec: Record<string, { aggregateType: string; _field?: string }>) {
    return {
      get: async () => {
        const rows = this.rows();
        const result: Record<string, number> = {};
        for (const [alias, field] of Object.entries(spec)) {
          result[alias] =
            field.aggregateType === 'count'
              ? rows.length
              : rows.reduce(
                  (sum, row) => sum + Number(row.data[field._field ?? ''] ?? 0),
                  0,
                );
        }
        return { data: () => result };
      },
    };
  }
}

export class FakeCollection extends FakeQuery {
  doc(id: string): FakeDocRef {
    return new FakeDocRef(this.store, id);
  }

  async add(value: Doc): Promise<FakeDocRef> {
    const id = `auto-${this.store.size + 1}-${Math.random().toString(36).slice(2, 8)}`;
    this.store.set(id, { ...value });
    return new FakeDocRef(this.store, id);
  }
}

export class FakeFirestore {
  private readonly collections = new Map<string, Map<string, Doc>>();

  store(name: string): Map<string, Doc> {
    let existing = this.collections.get(name);
    if (!existing) {
      existing = new Map();
      this.collections.set(name, existing);
    }
    return existing;
  }

  collection(name: string): FakeCollection {
    return new FakeCollection(this.store(name));
  }

  async runTransaction<T>(
    fn: (tx: {
      get: (ref: FakeDocRef | FakeQuery) => Promise<unknown>;
      set: (ref: FakeDocRef, value: Doc, options?: { merge?: boolean }) => void;
      update: (ref: FakeDocRef, value: Doc) => void;
      delete: (ref: FakeDocRef) => void;
      create: (ref: FakeDocRef, value: Doc) => void;
    }) => Promise<T>,
  ): Promise<T> {
    const writes = this.batch();
    const result = await fn({
      get: (ref) => ref.get(),
      set: writes.set,
      update: writes.update,
      delete: writes.delete,
      create: (ref, value) => writes.set(ref, value),
    });
    await writes.commit();
    return result;
  }

  batch() {
    const ops: Array<() => Promise<void>> = [];
    return {
      set: (ref: FakeDocRef, value: Doc, options?: { merge?: boolean }) => {
        ops.push(() => ref.set(value, options));
      },
      update: (ref: FakeDocRef, value: Doc) => {
        ops.push(() => ref.update(value));
      },
      delete: (ref: FakeDocRef) => {
        ops.push(() => ref.delete());
      },
      commit: async () => {
        for (const op of ops) await op();
      },
    };
  }
}

interface FakeAuthUser {
  uid: string;
  email: string;
  password: string;
  displayName?: string;
  disabled: boolean;
  claims: Record<string, unknown>;
}

export class FakeAuth {
  private readonly users = new Map<string, FakeAuthUser>();
  private readonly revokedAt = new Map<string, number>();
  private clock = 1;
  private nextUid = 1;

  async createUser(input: {
    uid?: string;
    email: string;
    password: string;
    displayName?: string;
    disabled?: boolean;
  }): Promise<{ uid: string }> {
    const email = input.email.toLowerCase();
    if ([...this.users.values()].some((u) => u.email === email)) {
      throw { code: 'auth/email-already-exists' };
    }
    const uid = input.uid ?? `uid-${this.nextUid++}`;
    this.users.set(uid, {
      uid,
      email,
      password: input.password,
      displayName: input.displayName,
      disabled: input.disabled ?? false,
      claims: {},
    });
    return { uid };
  }

  async updateUser(
    uid: string,
    patch: {
      email?: string;
      password?: string;
      displayName?: string;
      disabled?: boolean;
    },
  ): Promise<void> {
    const user = this.users.get(uid);
    if (!user) throw { code: 'auth/user-not-found' };
    if (patch.email !== undefined) {
      const email = patch.email.toLowerCase();
      if ([...this.users.values()].some((u) => u.uid !== uid && u.email === email)) {
        throw { code: 'auth/email-already-exists' };
      }
      user.email = email;
    }
    if (patch.password !== undefined) user.password = patch.password;
    if (patch.displayName !== undefined) user.displayName = patch.displayName;
    if (patch.disabled !== undefined) user.disabled = patch.disabled;
  }

  async setCustomUserClaims(uid: string, claims: Record<string, unknown>): Promise<void> {
    const user = this.users.get(uid);
    if (user) user.claims = claims;
  }

  async revokeRefreshTokens(uid: string): Promise<void> {
    this.revokedAt.set(uid, this.clock++);
  }

  async deleteUser(uid: string): Promise<void> {
    this.users.delete(uid);
  }

  signIn(email: string, password: string): string | null {
    const user = [...this.users.values()].find((u) => u.email === email.toLowerCase());
    if (!user || user.password !== password || user.disabled) return null;
    return `${user.uid}|${this.clock++}`;
  }

  async verifyIdToken(
    token: string,
    checkRevoked = false,
  ): Promise<{ uid: string; email?: string; auth_time: number }> {
    const [uid, issuedAt] = token.split('|');
    const user = this.users.get(uid);
    if (!user || user.disabled) throw new Error('invalid');
    const revoked = this.revokedAt.get(uid);
    if (checkRevoked && revoked !== undefined && Number(issuedAt) <= revoked) {
      throw new Error('revoked');
    }
    return { uid, email: user.email, auth_time: Math.floor(Date.now() / 1000) };
  }

  passwordOf(uid: string): string | undefined {
    return this.users.get(uid)?.password;
  }

  isDisabled(uid: string): boolean | undefined {
    return this.users.get(uid)?.disabled;
  }
}
