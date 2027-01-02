import { createServer } from 'node:http';
import { WebSocketServer } from 'ws';
import { createWallets, memoryStore, WalletError } from './wallet.js';
const spaces = new Map(), links = new Map();
const open = (jws) => { const p = JSON.parse(Buffer.from(jws.split('.')[1], 'base64url')); console.log('jws', p.bundleId, p.environment ?? p.receiptType, 'app id', p.appTransactionId, p.productId ?? '', p.expiresDate ?? ''); return p; };
const of = (uid) => { const k = uid.split('_')[0]; if (!spaces.has(k)) spaces.set(k, createWallets({ store: memoryStore(), verifyJws: open })); return spaces.get(k); };
const say = (res, c, o) => { res.writeHead(c, { 'Content-Type': 'application/json' }); res.end(JSON.stringify(o)); };
const seed = async (b) => { const w = createWallets({ store: memoryStore(), verifyJws: (j) => j.startsWith('{') ? JSON.parse(j) : open(j) }); spaces.set(b.uid.split('_')[0], w);
  const id = open(b.app); await w.run(b.uid, 'redeem', { app: b.app, transactions: [JSON.stringify({ transactionId: 'x', productId: 'com.artemis.utakata.points35', environment: id.receiptType ?? id.environment, quantity: 1 })] }); };
const http = createServer(async (req, res) => {
  if (req.url === '/health') return say(res, 200, { ok: true, ads: true, adsEvery: 10 });
  let s = ''; for await (const c of req) s += c; const b = JSON.parse(s || '{}');
  if (b.uid?.startsWith('old')) return say(res, 404, {});
  if (req.url === '/wait-notify') return say(res, 200, { on: b.on });
  if (req.url !== '/wallet') return say(res, 404, {});
  if (b.op === 'rank') return say(res, 200, b.uid.startsWith('rank') ? { rows: [['よふかし', 'moon.stars.fill', 214], ['みけ', 'pawprint.fill', 187], ['そら', 'headphones', 152], ['殺すぞ', 'cloud.fill', 96], ['しお', 'sailboat.fill', 81], ['とてもとても長い名前の人がここにいます', 'x.bad', 81], ['', '', 60]].map(([name, avatar, n], i) => ({ rank: i === 5 ? 5 : i + 1, name, avatar, n })), me: { rank: 128, n: 6 } } : { rows: [], me: null });
  if (b.uid.startsWith('refuse') && !links.has(b.uid)) for (let i = 0; i < 1; i++) await seed(b);
  try { const { walletId, ...o } = await of(b.uid).run(b.uid, b.op, b); links.set(b.uid, walletId); console.log(b.uid, b.op, o.points, o.plus); say(res, 200, o); }
  catch (e) { console.log(b.uid, b.op, e.message); say(res, e.status ?? 500, { error: e instanceof WalletError ? e.code : 'internal' }); }
});
new WebSocketServer({ server: http }).on('connection', (ws) => {
  let uid = '', filter; const send = (o) => ws.send(JSON.stringify(o));
  ws.on('message', async (raw) => { const m = JSON.parse(raw);
    if (m.t === 'hello') { uid = m.uid; send({ t: 'welcome', ads: true, adsEvery: 10 }); }
    if (m.t === 'queue') { console.log(uid, 'queue', JSON.stringify(m.filter ?? null)); filter = m.filter;
      if (filter && uid.startsWith('refuse')) return send({ t: 'queue_failed', reason: 'unavailable' });
      send({ t: 'waiting' }); setTimeout(() => send({ t: 'matched', peer: 'peer', resume: 'r', direct: false, needsConsent: true, ice: [], ageBand: '20代', gender: filter?.gender || 'male', displayName: 'ぽんちゃん', avatarSymbol: 'cloud.fill',
      ...(uid.startsWith('old') ? {} : { tips: true, deco: { tags: uid.startsWith('plain') ? ['games'] : ['sleepless', 'movies'] } }) }), filter ? 2500 : uid.startsWith('refuse') ? 5000 : 800); }
    if (m.t === 'accept_match') { send({ t: 'call_start' }); if (filter) { const o = await of(uid).byId(links.get(uid), 'filter'); send({ t: 'filter_used', points: o.points, filterFree: o.filterFree }); } setTimeout(() => send({ t: 'msg', id: '1', text: 'こんばんは', at: Date.now() }), 500); setTimeout(() => send({ t: 'msg', id: '2', text: '最近見た映画の話、しませんか', at: Date.now() }), 900); }
    if (m.t === 'msg') setTimeout(() => send({ t: 'tip', id: 'fun' }), 700);
    if (m.t === 'tip') { try { const o = await of(uid).byId(links.get(uid), 'tip', { id: m.id }); send({ t: 'tip_sent', id: m.id, points: o.points }); } catch (e) { send({ t: 'tip_failed', id: m.id, reason: e.code }); } }
  });
});
http.listen(8787, () => console.log('ready'));
