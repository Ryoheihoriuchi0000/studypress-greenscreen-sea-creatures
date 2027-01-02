import { createHash, verify as verifySignature, X509Certificate } from 'node:crypto';

export const BUNDLE_ID = process.env.WALLET_BUNDLE_ID || 'com.artemis.utakata';

export const CATALOG = {
  daily: [1, 1, 1, 1, 1, 1, 5],
  filter: 5,
  tips: { thanks: 1, fun: 1, again: 3, special: 10 },
  packs: {
    'com.artemis.utakata.points10': 10,
    'com.artemis.utakata.points35': 35,
    'com.artemis.utakata.points100': 100,
  },
  plus: { 'com.artemis.utakata.plus.monthly': 50 },
};
export const TAGS = ['sleepless', 'movies', 'music', 'games', 'books', 'work',
  'study', 'listen', 'trivial', 'firsttime', 'cats', 'night'];
export const MAX_TAGS = 2;


export function cleanFilter(raw) {
  const f = { gender: String(raw?.gender || ''), age: String(raw?.age || ''), tag: String(raw?.tag || '') };
  const ok = ['', 'female', 'male'].includes(f.gender) && ['', '20', '30', '40'].includes(f.age)
    && (!f.tag || TAGS.includes(f.tag));
  return ok && (f.gender || f.age || f.tag) ? f : null;
}

export function fits(filter, glimpse) {
  if (!filter) return true;
  const age = parseInt(glimpse?.ageBand, 10);
  return (!filter.gender || glimpse?.gender === filter.gender)
    && (!filter.age || (filter.age === '40' ? age >= 40 : age === Number(filter.age)))
    && (!filter.tag || !!glimpse?.deco?.tags?.includes(filter.tag));
}

export class WalletError extends Error {
  constructor(code, status = 400) { super(code); this.code = code; this.status = status; }
}

const APPLE_ROOT_G3 = '63343ABFB89A6A03EBB57E9B3F5FA7BE7C4F5C756F3017B3A8C488C3653E9179';
const OID_LEAF = Buffer.from('2a864886f76364060b01', 'hex');
const OID_INTERMEDIATE = Buffer.from('2a864886f76364060201', 'hex');

export function verifyAppleJws(jws, { root = APPLE_ROOT_G3 } = {}) {
  const parts = String(jws || '').split('.');
  if (parts.length !== 3) throw new WalletError('bad_jws');
  let header, payload;
  try {
    header = JSON.parse(Buffer.from(parts[0], 'base64url').toString('utf8'));
    payload = JSON.parse(Buffer.from(parts[1], 'base64url').toString('utf8'));
  } catch { throw new WalletError('bad_jws'); }
  if (header.alg !== 'ES256' || !Array.isArray(header.x5c) || header.x5c.length !== 3) {
    throw new WalletError('bad_jws');
  }
  let chain;
  try { chain = header.x5c.map((c) => new X509Certificate(Buffer.from(c, 'base64'))); }
  catch { throw new WalletError('bad_jws'); }
  const [leaf, mid, top] = chain;
  const fp = createHash('sha256').update(top.raw).digest('hex').toUpperCase();
  const at = Number(payload.signedDate || payload.receiptCreationDate) || Date.now();
  const alive = (c) => Date.parse(c.validFrom) <= at && at <= Date.parse(c.validTo);
  const ok = fp === root
    && mid.ca && mid.verify(top.publicKey) && leaf.verify(mid.publicKey)
    && leaf.raw.includes(OID_LEAF) && mid.raw.includes(OID_INTERMEDIATE)
    && chain.every(alive)
    && verifySignature('sha256', Buffer.from(`${parts[0]}.${parts[1]}`),
      { key: leaf.publicKey, dsaEncoding: 'ieee-p1363' }, Buffer.from(parts[2], 'base64url'));
  if (!ok) throw new WalletError('bad_signature');
  if (payload.bundleId !== BUNDLE_ID) throw new WalletError('bad_bundle');
  return payload;
}


export function memoryStore() {
  const wallets = new Map(), receipts = new Map();
  let lock = Promise.resolve();
  return {
    async update(ids, receiptIds, fn) {
      const run = lock.then(async () => {
        const w = ids.map((i) => structuredClone(wallets.get(i) ?? null));
        const r = receiptIds.map((i) => receipts.get(i) ?? null);
        const out = fn(w, r);
        for (const [i, v] of Object.entries(out.wallets ?? {})) {
          if (v === null) wallets.delete(i); else wallets.set(i, structuredClone(v));
        }
        for (const [i, v] of Object.entries(out.receipts ?? {})) receipts.set(i, v);
        return out.result;
      });
      lock = run.catch(() => {});
      return run;
    },
  };
}

export function firestoreStore(db) {
  const W = (i) => db.collection('wallets').doc(i);
  const R = (i) => db.collection('walletReceipts').doc(i);
  return {
    update: (ids, receiptIds, fn) => db.runTransaction(async (t) => {
      const refs = [...ids.map(W), ...receiptIds.map(R)];
      const snaps = refs.length ? await t.getAll(...refs) : [];
      const data = snaps.map((s) => (s.exists ? s.data() : null));
      const out = fn(data.slice(0, ids.length), data.slice(ids.length));
      for (const [i, v] of Object.entries(out.wallets ?? {})) {
        if (v === null) t.delete(W(i)); else t.set(W(i), v);
      }
      for (const [i, v] of Object.entries(out.receipts ?? {})) t.set(R(i), v);
      return out.result;
    }),
  };
}


const empty = () => ({
  free: 0, paid: 0, day: '', step: 0, tags: [], plusUntil: 0, filterDay: '',
});

const dayOf = (ms) => new Date(ms + 9 * 3_600_000).toISOString().slice(0, 10);

export function createWallets({ store, verifyJws = verifyAppleJws, now = Date.now }) {
  function owner(uid, appJws) {
    const mine = `u_${uid}`;
    if (!appJws) return { id: mine, from: null, env: null };
    const p = verifyJws(appJws);
    if (!p.appTransactionId) return { id: mine, from: null, env: null };
    const env = p.receiptType || p.environment;
    const id = `${env === 'Production' ? 'a' : 's'}_${p.appTransactionId}`;
    return { id, from: mine, env, appTransactionId: String(p.appTransactionId) };
  }

  const isPlus = (w) => w.plusUntil > now();

  const filterFree = (w) => isPlus(w) && w.filterDay !== dayOf(now());

  const deco = (w) => ({ tags: w.tags });

  function view(w) {
    const today = dayOf(now());
    return {
      points: w.free + w.paid,
      daily: { rewards: CATALOG.daily, done: w.day === today ? w.step : w.step % 7,
        claimed: w.day === today },
      plus: isPlus(w), plusUntil: w.plusUntil, filterFree: filterFree(w), deco: deco(w),
      catalog: { filter: CATALOG.filter, tips: CATALOG.tips, packs: CATALOG.packs, plus: CATALOG.plus },
    };
  }

  function spend(w, price) {
    if (w.free + w.paid < price) throw new WalletError('not_enough', 402);
    const f = Math.min(w.free, price);
    w.free -= f; w.paid -= price - f;
  }

  const ops = {
    get() {},
    claim(w) {
      const today = dayOf(now());
      if (w.day === today) throw new WalletError('already_claimed', 409);
      w.step = (w.step % 7) + 1;
      w.day = today;
      w.free += CATALOG.daily[w.step - 1];
    },
    equip(w, body) {
      const tags = [...new Set(Array.isArray(body.tags) ? body.tags : [])];
      if (tags.length > MAX_TAGS || tags.some((t) => !TAGS.includes(t))) throw new WalletError('bad_tags');
      w.tags = tags;
    },
    checkFilter(w) {
      if (!filterFree(w) && w.free + w.paid < CATALOG.filter) throw new WalletError('not_enough', 402);
    },
    filter(w) {
      if (filterFree(w)) w.filterDay = dayOf(now()); else spend(w, CATALOG.filter);
    },
    tip(w, { id }) {
      const price = Object.hasOwn(CATALOG.tips, id) ? CATALOG.tips[id] : null;
      if (!price) throw new WalletError('unknown_item');
      spend(w, price);
    },
    refundTip(w, { id }) { w.free += CATALOG.tips[id] ?? 0; },
  };

  function applyTransaction(w, tx, seen) {
    const pack = CATALOG.packs[tx.productId], monthly = CATALOG.plus[tx.productId];
    if (pack === undefined && monthly === undefined) throw new WalletError('unknown_product');
    const amount = (pack ?? monthly) * (pack ? Math.max(1, Number(tx.quantity) || 1) : 1);
    if (tx.revocationDate) {
      if (seen && !seen.revoked) {
        const fromPaid = Math.min(w.paid, amount);
        w.paid -= fromPaid;
        w.free = Math.max(0, w.free - (amount - fromPaid));
      }
      if (monthly !== undefined && Number(tx.expiresDate) >= w.plusUntil) w.plusUntil = 0;
      return true;
    }
    if (!seen) w.paid += amount;
    if (monthly !== undefined) w.plusUntil = Math.max(w.plusUntil, Number(tx.expiresDate) || 0);
    return false;
  }

  /** uid -> 本来の台帳の番号。Firestore を毎回引かないための控え。 */
  const links = new Map();

  async function resolve(uid, appJws) {
    const o = owner(uid, appJws);
    if (o.from) return o;
    if (!links.has(uid)) {
      links.set(uid, await store.update([o.id], [], ([w]) => ({ result: w?.link ?? null })));
    }
    const link = links.get(uid);
    return link ? { ...o, id: link, mine: o.id } : o;
  }

  async function run(uid, op, body = {}) {
    const o = await resolve(uid, body.app);
    let txs = [];
    if (op === 'redeem') {
      if (!o.env) throw new WalletError('no_app', 409);
      const list = Array.isArray(body.transactions) ? body.transactions.slice(0, 20) : [];
      txs = list.map((j) => verifyJws(j));
      for (const t of txs) {
        if (t.environment !== o.env) throw new WalletError('bad_environment');
        if (t.appTransactionId && String(t.appTransactionId) !== o.appTransactionId) {
          throw new WalletError('not_yours', 403);
        }
      }
    } else if (op !== 'delete' && !Object.hasOwn(ops, op)) throw new WalletError('unknown_op');

    const ids = o.from ? [o.id, o.from] : [o.id];
    if (op === 'delete') {
      if (o.mine) ids.push(o.mine);
      links.delete(uid);
      return store.update([], [], () => ({
        wallets: Object.fromEntries(ids.map((i) => [i, null])), result: { ids },
      }));
    }
    const receiptIds = txs.map((t) => `${o.env}_${String(t.transactionId).replace(/\W/g, '')}`);
    return store.update(ids, receiptIds, ([main, old], seen) => {
      const w = { ...empty(), ...(main ?? {}) };
      const wallets = {}, receipts = {};
      const linked = o.from && old?.link === o.id;
      if (o.from && !linked) {
        if (!main && old) Object.assign(w, { ...old });
        wallets[o.from] = { link: o.id };
      }
      if (op === 'redeem') {
        const local = {};
        txs.forEach((t, i) => {
          const key = receiptIds[i], before = local[key] ?? seen[i];
          if (before && before.wallet !== o.id) throw new WalletError('not_yours', 403);
          const revoked = applyTransaction(w, t, before);
          local[key] = receipts[key] = { wallet: o.id, productId: t.productId, at: now(), revoked };
        });
      } else ops[op](w, body);
      w.updatedAt = now();
      if (op !== 'get' || (old && !main && !linked)) wallets[o.id] = w;
      return { wallets, receipts, result: { ...view(w), walletId: o.id } };
    }).then((out) => {
      if (o.from) links.set(uid, o.id);
      return out;
    });
  }

  async function byId(id, op, body) {
    return store.update([id], [], ([main]) => {
      const w = { ...empty(), ...(main ?? {}) };
      ops[op](w, body);
      if (op === 'checkFilter') return { result: { ...view(w), walletId: id } };
      w.updatedAt = now();
      return { wallets: { [id]: w }, result: { ...view(w), walletId: id } };
    });
  }

  return { run, byId };
}


export const RANK_SIZE = 50;

export function boardKey(ms, walletId) {
  const day = new Date(ms + 9 * 3_600_000);
  day.setUTCDate(day.getUTCDate() - (day.getUTCDay() + 6) % 7);
  return `${String(walletId).startsWith('s_') ? 's' : 'w'}${day.toISOString().slice(0, 10)}`;
}

export function memoryBoards() {
  const all = new Map();
  const of = (k) => all.get(k) ?? all.set(k, new Map()).get(k);
  const sorted = (k) => [...of(k).values()].sort((a, b) => b.n - a.n);
  return {
    async add(k, id, n, who) { of(k).set(id, { ...who, n: (of(k).get(id)?.n ?? 0) + n }); },
    async top(k, size) { return sorted(k).slice(0, size); },
    async mine(k, id) { return of(k).get(id)?.n ?? 0; },
    async above(k, n) { return sorted(k).filter((r) => r.n > n).length; },
    async remove(k, id) { of(k).delete(id); },
    async purge(keep) { for (const k of all.keys()) if (!keep.includes(k)) all.delete(k); },
  };
}

export function firestoreBoards(db) {
  const C = (k) => db.collection('tipRanks').doc(k).collection('people');
  return {
    add: (k, id, n, who) => db.runTransaction(async (t) => {
      const ref = C(k).doc(id), now = await t.get(ref);
      t.set(ref, { ...who, n: (now.exists ? now.data().n : 0) + n });
    }),
    top: async (k, size) => (await C(k).orderBy('n', 'desc').limit(size).get()).docs.map((d) => d.data()),
    mine: async (k, id) => (await C(k).doc(id).get()).data()?.n ?? 0,
    above: async (k, n) => (await C(k).where('n', '>', n).count().get()).data().count,
    remove: (k, id) => C(k).doc(id).delete(),
    async purge(keep) {
      for (const d of await db.collection('tipRanks').listDocuments()) {
        if (!keep.includes(d.id)) await db.recursiveDelete(d);
      }
    },
  };
}

export function createRanks({ boards, now = Date.now, hidden = () => false }) {
  const WEEK = 7 * 86_400_000;
  const cache = new Map();
  return {
    add: (id, n, who) => boards.add(boardKey(now(), id), id, n, who),
    async view(id) {
      const k = boardKey(now(), id);
      let c = cache.get(k);
      if (!c || now() - c.at > 30_000) {
        c = { at: now(), rows: await boards.top(k, RANK_SIZE) };
        cache.clear(); cache.set(k, c);
      }
      const n = await boards.mine(k, id);
      const rows = c.rows.filter((r) => !hidden(r.uid));
      return {
        rows: rows.map((r) => ({ rank: rows.findIndex((x) => x.n === r.n) + 1, n: r.n,
          name: r.name, avatar: r.avatar })),
        me: n > 0 ? { rank: await boards.above(k, n) + 1, n } : null,
      };
    },
    async remove(ids) {
      cache.clear();
      for (const id of ids) for (const t of [now(), now() - WEEK]) await boards.remove(boardKey(t, id), id);
    },
    purge: () => boards.purge(['s_', 'a_'].flatMap((e) => [now(), now() - WEEK].map((t) => boardKey(t, e)))),
  };
}
