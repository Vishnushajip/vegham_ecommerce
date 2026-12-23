import { PaginatedResult } from '../types/api.types';
import { CursorPayload, encodeCursor } from './helpers';

export interface ScannedEntry<T> {
  id: string;
  createdAt: string;
  value: T;
}

export interface ScanPageOptions<T> {
  query: FirebaseFirestore.Query;
  startAfter: CursorPayload | null;
  limit: number;
  toEntry: (doc: FirebaseFirestore.QueryDocumentSnapshot) => ScannedEntry<T>;
  matches?: (value: T) => boolean;
  batchSize?: number;
  maxScanned?: number;
}

const DEFAULT_BATCH_SIZE = 100;
const DEFAULT_MAX_SCANNED = 1000;

function cursorOf<T>(entry: ScannedEntry<T> | undefined | null): string | null {
  return entry ? encodeCursor(entry.createdAt, entry.id) : null;
}

export async function scanPage<T>(
  options: ScanPageOptions<T>,
): Promise<PaginatedResult<T>> {
  const { query, limit, toEntry, matches } = options;

  if (!matches) {
    const ref = options.startAfter
      ? query.startAfter(options.startAfter.createdAt, options.startAfter.id)
      : query;
    const snapshot = await ref.limit(limit + 1).get();
    const entries = snapshot.docs.map(toEntry);
    const hasMore = entries.length > limit;
    const page = entries.slice(0, limit);
    return {
      items: page.map((entry) => entry.value),
      nextCursor: hasMore ? cursorOf(page[page.length - 1]) : null,
      hasMore,
    };
  }

  const batchSize = options.batchSize ?? DEFAULT_BATCH_SIZE;
  const maxScanned = options.maxScanned ?? DEFAULT_MAX_SCANNED;
  const collected: ScannedEntry<T>[] = [];
  let position = options.startAfter;
  let lastScanned: ScannedEntry<T> | null = null;
  let scanned = 0;
  let exhausted = false;

  while (collected.length <= limit && scanned < maxScanned) {
    const size = Math.min(batchSize, maxScanned - scanned);
    const ref = position
      ? query.startAfter(position.createdAt, position.id)
      : query;
    const snapshot = await ref.limit(size).get();
    const entries = snapshot.docs.map(toEntry);
    scanned += entries.length;

    for (const entry of entries) {
      lastScanned = entry;
      if (matches(entry.value)) {
        collected.push(entry);
        if (collected.length > limit) {
          break;
        }
      }
    }

    if (entries.length < size) {
      exhausted = true;
      break;
    }
    if (lastScanned) {
      position = { createdAt: lastScanned.createdAt, id: lastScanned.id };
    }
  }

  if (collected.length > limit) {
    const page = collected.slice(0, limit);
    return {
      items: page.map((entry) => entry.value),
      nextCursor: cursorOf(page[page.length - 1]),
      hasMore: true,
    };
  }

  if (exhausted) {
    return {
      items: collected.map((entry) => entry.value),
      nextCursor: null,
      hasMore: false,
    };
  }

  return {
    items: collected.map((entry) => entry.value),
    nextCursor: cursorOf(lastScanned),
    hasMore: lastScanned !== null,
  };
}
